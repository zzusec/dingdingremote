//! Linux screen capture — runtime `libX11.so.6` (`XGetImage`) + `xdg-desktop-portal`
//! `org.freedesktop.portal.ScreenCast` DBus handshake via `zbus`.

#![cfg_attr(not(target_os = "linux"), allow(dead_code))]

/// Pixel channel order of 32-bit X11 `ZPixmap` / PipeWire `SPA_VIDEO_FORMAT_*` buffers.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum LinuxPixelFormat {
    /// `B, G, R, X/A` byte order (little-endian X11 24/32-bit TrueColor & PipeWire `BGRx`/`BGRA`).
    Bgrx,
    /// `R, G, B, X/A` byte order (PipeWire `RGBx`/`RGBA` or red-first visual masks).
    Rgba,
}

/// Unpack a strided 32-bit X11 or PipeWire frame into tightly packed 24-bit `R, G, B`,
/// scaling proportionally when `(dst_w, dst_h)` differs from `(src_w, src_h)`.
pub fn unpack_x11_or_pipewire_stride_to_rgb(
    src: &[u8],
    stride: usize,
    src_w: u32,
    src_h: u32,
    dst_w: u32,
    dst_h: u32,
    format: LinuxPixelFormat,
) -> Result<Vec<u8>, String> {
    if src_w == 0 || src_h == 0 || dst_w == 0 || dst_h == 0 {
        return Err("capture dimensions must be non-zero".into());
    }
    if src_w > 16_384 || src_h > 16_384 || dst_w > 16_384 || dst_h > 16_384 {
        return Err("capture dimensions exceed 16384x16384 safety limit".into());
    }
    let min_row = (src_w as usize)
        .checked_mul(4)
        .ok_or_else(|| "source row byte length overflow".to_string())?;
    if stride < min_row {
        return Err(format!(
            "stride ({stride}) smaller than minimum 4-byte pixel row ({min_row})"
        ));
    }
    let required = (src_h as usize - 1)
        .checked_mul(stride)
        .and_then(|p| p.checked_add(min_row))
        .ok_or_else(|| "source buffer length overflow".to_string())?;
    if src.len() < required {
        return Err(format!(
            "frame buffer truncated: got {} bytes, need at least {required}",
            src.len()
        ));
    }

    let out_len = (dst_w as usize)
        .checked_mul(dst_h as usize)
        .and_then(|px| px.checked_mul(3))
        .ok_or_else(|| "destination RGB buffer overflow".to_string())?;
    let mut rgb = Vec::with_capacity(out_len);

    if src_w == dst_w && src_h == dst_h {
        for y in 0..src_h as usize {
            let row = &src[y * stride..y * stride + min_row];
            match format {
                LinuxPixelFormat::Bgrx => {
                    for px in row.chunks_exact(4) {
                        rgb.extend_from_slice(&[px[2], px[1], px[0]]);
                    }
                }
                LinuxPixelFormat::Rgba => {
                    for px in row.chunks_exact(4) {
                        rgb.extend_from_slice(&[px[0], px[1], px[2]]);
                    }
                }
            }
        }
    } else {
        for ty in 0..dst_h as usize {
            let sy = ((ty as u64 * src_h as u64) / dst_h as u64) as usize;
            let row_off = sy * stride;
            for tx in 0..dst_w as usize {
                let sx = ((tx as u64 * src_w as u64) / dst_w as u64) as usize;
                let off = row_off + sx * 4;
                match format {
                    LinuxPixelFormat::Bgrx => {
                        rgb.extend_from_slice(&[src[off + 2], src[off + 1], src[off]]);
                    }
                    LinuxPixelFormat::Rgba => {
                        rgb.extend_from_slice(&[src[off], src[off + 1], src[off + 2]]);
                    }
                }
            }
        }
    }

    Ok(rgb)
}

#[cfg(target_os = "linux")]
mod imp {
    use super::{unpack_x11_or_pipewire_stride_to_rgb, LinuxPixelFormat};
    use remotecraft_core::DisplayInfo;
    use std::collections::HashMap;
    use std::ffi::{c_char, c_int, c_uint, c_ulong, c_void};
    use std::future::poll_fn;
    use std::pin::Pin;
    use std::sync::atomic::{AtomicU64, Ordering};
    use zbus::export::futures_core::Stream;
    use zbus::zvariant::{ObjectPath, OwnedObjectPath, OwnedValue, Value};
    use zbus::{Connection, MatchRule, MessageStream};

    const PORTAL_DEST: &str = "org.freedesktop.portal.Desktop";
    const PORTAL_PATH: &str = "/org/freedesktop/portal/desktop";
    const SCREENCAST_IFACE: &str = "org.freedesktop.portal.ScreenCast";
    const REQUEST_IFACE: &str = "org.freedesktop.portal.Request";
    const Z_PIXMAP: c_int = 2;
    const ALL_PLANES: c_ulong = !0;

    static PORTAL_TOKEN_SEQ: AtomicU64 = AtomicU64::new(1);

    fn next_portal_token(prefix: &str) -> String {
        let seq = PORTAL_TOKEN_SEQ.fetch_add(1, Ordering::Relaxed);
        format!("rc_{prefix}_{}_{seq}", std::process::id())
    }

    fn sender_token(conn: &Connection) -> Result<String, String> {
        let unique = conn
            .unique_name()
            .ok_or_else(|| "DBus connection has no unique_name".to_string())?;
        Ok(unique.as_str().trim_start_matches(':').replace('.', "_"))
    }

    async fn wait_portal_response(
        stream: &mut MessageStream,
        step: &str,
    ) -> Result<HashMap<String, OwnedValue>, String> {
        let deadline = tokio::time::Duration::from_secs(30);
        tokio::time::timeout(deadline, async {
            loop {
                let Some(msg_res) = poll_fn(|cx| Pin::new(&mut *stream).poll_next(cx)).await else {
                    return Err(format!("portal {step}: DBus stream closed before Response"));
                };
                let msg = msg_res.map_err(|e| format!("portal {step} DBus signal error: {e}"))?;
                let body = msg.body();
                let (code, results): (u32, HashMap<String, OwnedValue>) = body
                    .deserialize()
                    .map_err(|e| format!("portal {step} Response decode failed: {e}"))?;
                return match code {
                    0 => Ok(results),
                    1 => Err(format!("portal {step} cancelled by desktop user")),
                    other => Err(format!("portal {step} rejected by desktop portal (code={other})")),
                };
            }
        })
        .await
        .map_err(|_| format!("portal {step} timed out waiting for user/compositor authorization"))?
    }

    /// Perform real `xdg-desktop-portal` `org.freedesktop.portal.ScreenCast` negotiation:
    /// `CreateSession` -> `SelectSources` -> `Start`, returning the PipeWire `node_id`.
    pub async fn portal_screencast_start() -> Result<u32, String> {
        let conn = Connection::session()
            .await
            .map_err(|e| format!("DBus session connection failed: {e}"))?;
        let sender = sender_token(&conn)?;

        // 1. CreateSession
        let create_token = next_portal_token("create");
        let session_token = next_portal_token("session");
        let create_req_path =
            format!("/org/freedesktop/portal/desktop/request/{sender}/{create_token}");
        let create_rule = MatchRule::builder()
            .msg_type(zbus::message::Type::Signal)
            .interface(REQUEST_IFACE)
            .map_err(|e| e.to_string())?
            .member("Response")
            .map_err(|e| e.to_string())?
            .path(create_req_path.as_str())
            .map_err(|e| e.to_string())?
            .build();
        let mut create_stream = MessageStream::for_match_rule(create_rule, &conn, Some(4))
            .await
            .map_err(|e| format!("portal CreateSession match rule: {e}"))?;

        let mut create_opts: HashMap<&str, Value<'_>> = HashMap::new();
        create_opts.insert("handle_token", Value::from(create_token.as_str()));
        create_opts.insert("session_handle_token", Value::from(session_token.as_str()));
        conn.call_method(
            Some(PORTAL_DEST),
            PORTAL_PATH,
            Some(SCREENCAST_IFACE),
            "CreateSession",
            &(create_opts,),
        )
        .await
        .map_err(|e| format!("portal CreateSession call failed: {e}"))?;

        let create_results = wait_portal_response(&mut create_stream, "CreateSession").await?;
        let session_handle_str: String = if let Some(val) = create_results.get("session_handle") {
            if let Ok(s) = <&str>::try_from(val) {
                s.to_owned()
            } else if let Ok(p) = <&ObjectPath<'_>>::try_from(val) {
                p.as_str().to_owned()
            } else {
                format!("/org/freedesktop/portal/desktop/session/{sender}/{session_token}")
            }
        } else {
            format!("/org/freedesktop/portal/desktop/session/{sender}/{session_token}")
        };
        let session_path = OwnedObjectPath::try_from(session_handle_str)
            .map_err(|e| format!("invalid portal session_handle path: {e}"))?;

        // 2. SelectSources (types=1 MONITOR, cursor_mode=2 EMBEDDED)
        let select_token = next_portal_token("select");
        let select_req_path =
            format!("/org/freedesktop/portal/desktop/request/{sender}/{select_token}");
        let select_rule = MatchRule::builder()
            .msg_type(zbus::message::Type::Signal)
            .interface(REQUEST_IFACE)
            .map_err(|e| e.to_string())?
            .member("Response")
            .map_err(|e| e.to_string())?
            .path(select_req_path.as_str())
            .map_err(|e| e.to_string())?
            .build();
        let mut select_stream = MessageStream::for_match_rule(select_rule, &conn, Some(4))
            .await
            .map_err(|e| format!("portal SelectSources match rule: {e}"))?;

        let mut select_opts: HashMap<&str, Value<'_>> = HashMap::new();
        select_opts.insert("handle_token", Value::from(select_token.as_str()));
        select_opts.insert("types", Value::from(1u32));
        select_opts.insert("multiple", Value::from(false));
        select_opts.insert("cursor_mode", Value::from(2u32));
        conn.call_method(
            Some(PORTAL_DEST),
            PORTAL_PATH,
            Some(SCREENCAST_IFACE),
            "SelectSources",
            &(&session_path, select_opts),
        )
        .await
        .map_err(|e| format!("portal SelectSources call failed: {e}"))?;
        let _ = wait_portal_response(&mut select_stream, "SelectSources").await?;

        // 3. Start -> extract PipeWire node_id from `streams` array `a(ua{sv})`
        let start_token = next_portal_token("start");
        let start_req_path =
            format!("/org/freedesktop/portal/desktop/request/{sender}/{start_token}");
        let start_rule = MatchRule::builder()
            .msg_type(zbus::message::Type::Signal)
            .interface(REQUEST_IFACE)
            .map_err(|e| e.to_string())?
            .member("Response")
            .map_err(|e| e.to_string())?
            .path(start_req_path.as_str())
            .map_err(|e| e.to_string())?
            .build();
        let mut start_stream = MessageStream::for_match_rule(start_rule, &conn, Some(4))
            .await
            .map_err(|e| format!("portal Start match rule: {e}"))?;

        let mut start_opts: HashMap<&str, Value<'_>> = HashMap::new();
        start_opts.insert("handle_token", Value::from(start_token.as_str()));
        conn.call_method(
            Some(PORTAL_DEST),
            PORTAL_PATH,
            Some(SCREENCAST_IFACE),
            "Start",
            &(&session_path, "", start_opts),
        )
        .await
        .map_err(|e| format!("portal Start call failed: {e}"))?;

        let mut start_results = wait_portal_response(&mut start_stream, "Start").await?;
        let streams_val = start_results
            .remove("streams")
            .ok_or_else(|| "portal Start response missing `streams`".to_string())?;
        let streams: Vec<(u32, HashMap<String, OwnedValue>)> = streams_val
            .try_into()
            .map_err(|e| format!("portal Start `streams` decode failed: {e}"))?;
        let (node_id, _) = streams
            .first()
            .ok_or_else(|| "portal Start returned zero PipeWire streams".to_string())?;
        Ok(*node_id)
    }

    fn negotiate_wayland_portal_blocking() -> Result<u32, String> {
        std::thread::spawn(|| {
            let rt = tokio::runtime::Builder::new_current_thread()
                .enable_all()
                .build()
                .map_err(|e| format!("tokio portal runtime: {e}"))?;
            rt.block_on(portal_screencast_start())
        })
        .join()
        .map_err(|_| "Wayland portal negotiation thread panicked".to_string())?
    }

    #[repr(C)]
    struct XImageFuncs {
        create_image: *const c_void,
        destroy_image: Option<unsafe extern "C" fn(*mut XImage) -> c_int>,
        get_pixel: *const c_void,
        put_pixel: *const c_void,
        sub_image: *const c_void,
        add_pixel: *const c_void,
    }

    #[repr(C)]
    struct XImage {
        width: c_int,
        height: c_int,
        xoffset: c_int,
        format: c_int,
        data: *mut c_char,
        byte_order: c_int,
        bitmap_unit: c_int,
        bitmap_bit_order: c_int,
        bitmap_pad: c_int,
        depth: c_int,
        bytes_per_line: c_int,
        bits_per_pixel: c_int,
        red_mask: c_ulong,
        green_mask: c_ulong,
        blue_mask: c_ulong,
        obdata: *mut c_char,
        f: XImageFuncs,
    }

    struct X11Session {
        lib_handle: *mut c_void,
        display: *mut c_void,
        root: c_ulong,
        src_width: u32,
        src_height: u32,
        fn_close_display: unsafe extern "C" fn(*mut c_void) -> c_int,
        fn_get_image: unsafe extern "C" fn(
            *mut c_void,
            c_ulong,
            c_int,
            c_int,
            c_uint,
            c_uint,
            c_ulong,
            c_int,
        ) -> *mut XImage,
        fn_destroy_image: Option<unsafe extern "C" fn(*mut XImage) -> c_int>,
    }

    unsafe impl Send for X11Session {}

    impl X11Session {
        fn open() -> Result<Self, String> {
            unsafe {
                let lib = libc::dlopen(
                    b"libX11.so.6\0".as_ptr().cast(),
                    libc::RTLD_LAZY | libc::RTLD_LOCAL,
                );
                if lib.is_null() {
                    return Err("libX11.so.6 unavailable via dlopen".into());
                }

                macro_rules! sym {
                    ($name:literal, $ty:ty) => {{
                        let ptr = libc::dlsym(lib, concat!($name, "\0").as_ptr().cast());
                        if ptr.is_null() {
                            libc::dlclose(lib);
                            return Err(concat!("missing X11 symbol: ", $name).into());
                        }
                        std::mem::transmute::<*mut c_void, $ty>(ptr)
                    }};
                }

                let fn_open_display =
                    sym!("XOpenDisplay", unsafe extern "C" fn(*const c_char) -> *mut c_void);
                let fn_close_display =
                    sym!("XCloseDisplay", unsafe extern "C" fn(*mut c_void) -> c_int);
                let fn_default_screen =
                    sym!("XDefaultScreen", unsafe extern "C" fn(*mut c_void) -> c_int);
                let fn_root_window = sym!(
                    "XRootWindow",
                    unsafe extern "C" fn(*mut c_void, c_int) -> c_ulong
                );
                let fn_display_width = sym!(
                    "XDisplayWidth",
                    unsafe extern "C" fn(*mut c_void, c_int) -> c_int
                );
                let fn_display_height = sym!(
                    "XDisplayHeight",
                    unsafe extern "C" fn(*mut c_void, c_int) -> c_int
                );
                let fn_get_image = sym!(
                    "XGetImage",
                    unsafe extern "C" fn(
                        *mut c_void,
                        c_ulong,
                        c_int,
                        c_int,
                        c_uint,
                        c_uint,
                        c_ulong,
                        c_int,
                    ) -> *mut XImage
                );
                let destroy_ptr = libc::dlsym(lib, b"XDestroyImage\0".as_ptr().cast());
                let fn_destroy_image = if destroy_ptr.is_null() {
                    None
                } else {
                    Some(std::mem::transmute::<
                        *mut c_void,
                        unsafe extern "C" fn(*mut XImage) -> c_int,
                    >(destroy_ptr))
                };

                let display = fn_open_display(std::ptr::null());
                if display.is_null() {
                    libc::dlclose(lib);
                    return Err("XOpenDisplay(NULL) failed — DISPLAY may not be set".into());
                }

                let screen = fn_default_screen(display);
                let w = fn_display_width(display, screen);
                let h = fn_display_height(display, screen);
                if w <= 0 || h <= 0 {
                    fn_close_display(display);
                    libc::dlclose(lib);
                    return Err(format!("X11 reported invalid root geometry: {w}x{h}"));
                }
                let root = fn_root_window(display, screen);

                Ok(Self {
                    lib_handle: lib,
                    display,
                    root,
                    src_width: w as u32,
                    src_height: h as u32,
                    fn_close_display,
                    fn_get_image,
                    fn_destroy_image,
                })
            }
        }

        fn capture_rgb(&self, dst_w: u32, dst_h: u32) -> Result<Vec<u8>, String> {
            unsafe {
                let img = (self.fn_get_image)(
                    self.display,
                    self.root,
                    0,
                    0,
                    self.src_width as c_uint,
                    self.src_height as c_uint,
                    ALL_PLANES,
                    Z_PIXMAP,
                );
                if img.is_null() {
                    return Err("XGetImage returned null".into());
                }

                let convert_res = (|| -> Result<Vec<u8>, String> {
                    let bpp = (*img).bits_per_pixel;
                    let stride = (*img).bytes_per_line;
                    let w = (*img).width;
                    let h = (*img).height;
                    if bpp != 32 || stride <= 0 || w <= 0 || h <= 0 || (*img).data.is_null() {
                        return Err(format!(
                            "unsupported XImage layout: {w}x{h} bpp={bpp} stride={stride}"
                        ));
                    }
                    let total = (h as usize - 1)
                        .saturating_mul(stride as usize)
                        .saturating_add(w as usize * 4);
                    let raw = std::slice::from_raw_parts((*img).data as *const u8, total);
                    let fmt = if (*img).red_mask == 0xff {
                        LinuxPixelFormat::Rgba
                    } else {
                        LinuxPixelFormat::Bgrx
                    };
                    unpack_x11_or_pipewire_stride_to_rgb(
                        raw,
                        stride as usize,
                        w as u32,
                        h as u32,
                        if dst_w > 0 { dst_w } else { w as u32 },
                        if dst_h > 0 { dst_h } else { h as u32 },
                        fmt,
                    )
                })();

                if let Some(destroy_fn) = self.fn_destroy_image {
                    destroy_fn(img);
                } else if let Some(destroy_fn) = (*img).f.destroy_image {
                    destroy_fn(img);
                }
                convert_res
            }
        }
    }

    impl Drop for X11Session {
        fn drop(&mut self) {
            unsafe {
                if !self.display.is_null() {
                    (self.fn_close_display)(self.display);
                }
                if !self.lib_handle.is_null() {
                    libc::dlclose(self.lib_handle);
                }
            }
        }
    }

    pub fn main_display_id() -> u32 {
        0
    }

    pub fn screen_size() -> (u32, u32) {
        if let Ok(x11) = X11Session::open() {
            return (x11.src_width, x11.src_height);
        }
        (1920, 1080)
    }

    pub fn enumerate_displays() -> Result<Vec<DisplayInfo>, String> {
        if let Ok(x11) = X11Session::open() {
            return Ok(vec![DisplayInfo {
                id: 0,
                name: "X11 Default Screen 0".into(),
                width: x11.src_width,
                height: x11.src_height,
                x: 0.0,
                y: 0.0,
                logical_width: f64::from(x11.src_width),
                logical_height: f64::from(x11.src_height),
                is_primary: true,
                is_builtin: true,
            }]);
        }
        if std::env::var_os("WAYLAND_DISPLAY").is_some() {
            return Ok(vec![DisplayInfo {
                id: 0,
                name: "Wayland Portal ScreenCast".into(),
                width: 1920,
                height: 1080,
                x: 0.0,
                y: 0.0,
                logical_width: 1920.0,
                logical_height: 1080.0,
                is_primary: true,
                is_builtin: true,
            }]);
        }
        // Headless / `--synthetic` session fallback when neither X11 nor Wayland socket is set.
        Ok(vec![DisplayInfo {
            id: 0,
            name: "Linux Virtual Display 0".into(),
            width: 1920,
            height: 1080,
            x: 0.0,
            y: 0.0,
            logical_width: 1920.0,
            logical_height: 1080.0,
            is_primary: true,
            is_builtin: false,
        }])
    }

    pub enum LinuxCapturer {
        X11 {
            session: X11Session,
            dst_w: u32,
            dst_h: u32,
        },
        WaylandPortal {
            node_id: Result<u32, String>,
        },
    }

    impl LinuxCapturer {
        pub fn new(dst_w: u32, dst_h: u32) -> Result<Self, String> {
            match X11Session::open() {
                Ok(session) => Ok(Self::X11 {
                    session,
                    dst_w,
                    dst_h,
                }),
                Err(x11_err) => {
                    if std::env::var_os("WAYLAND_DISPLAY").is_some() {
                        let node_id = negotiate_wayland_portal_blocking();
                        Ok(Self::WaylandPortal { node_id })
                    } else {
                        Err(format!(
                            "Linux screen capture unavailable (X11: {x11_err}; WAYLAND_DISPLAY not set)"
                        ))
                    }
                }
            }
        }

        pub fn capture_rgb(&mut self) -> Result<Vec<u8>, String> {
            match self {
                Self::X11 {
                    session,
                    dst_w,
                    dst_h,
                } => session.capture_rgb(*dst_w, *dst_h),
                Self::WaylandPortal { node_id } => match node_id {
                    Ok(id) => Err(format!(
                        "Wayland ScreenCast portal negotiated PipeWire node_id={id}; libpipewire stream consumer not linked in this build"
                    )),
                    Err(err) => Err(format!("Wayland ScreenCast portal negotiation failed: {err}")),
                },
            }
        }
    }
}

#[cfg(target_os = "linux")]
pub use imp::{enumerate_displays, main_display_id, screen_size, LinuxCapturer};

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn unpacks_x11_bgrx_and_pipewire_rgba_with_stride_padding_and_scaling() {
        // 2x2 BGRx with stride=12 (4 bytes row padding)
        let bgrx = [
            11u8, 22, 33, 0,   44, 55, 66, 0,   0xFF, 0xFF, 0xFF, 0xFF,
            77, 88, 99, 255,   10, 20, 30, 255, 0xAA, 0xAA, 0xAA, 0xAA,
        ];
        let rgb_from_bgrx = unpack_x11_or_pipewire_stride_to_rgb(
            &bgrx,
            12,
            2,
            2,
            2,
            2,
            LinuxPixelFormat::Bgrx,
        )
        .unwrap();
        assert_eq!(
            rgb_from_bgrx,
            vec![33, 22, 11, 66, 55, 44, 99, 88, 77, 30, 20, 10]
        );

        // Same bytes interpreted as RGBA
        let rgb_from_rgba = unpack_x11_or_pipewire_stride_to_rgb(
            &bgrx,
            12,
            2,
            2,
            2,
            2,
            LinuxPixelFormat::Rgba,
        )
        .unwrap();
        assert_eq!(
            rgb_from_rgba,
            vec![11, 22, 33, 44, 55, 66, 77, 88, 99, 10, 20, 30]
        );

        // Scaled 2x2 -> 1x1 picks top-left pixel
        let scaled = unpack_x11_or_pipewire_stride_to_rgb(
            &bgrx,
            12,
            2,
            2,
            1,
            1,
            LinuxPixelFormat::Bgrx,
        )
        .unwrap();
        assert_eq!(scaled, vec![33, 22, 11]);

        // Reject invalid stride, zero dims, or truncated slice
        assert!(unpack_x11_or_pipewire_stride_to_rgb(&bgrx, 4, 2, 2, 2, 2, LinuxPixelFormat::Bgrx).is_err());
        assert!(unpack_x11_or_pipewire_stride_to_rgb(&bgrx, 12, 0, 2, 2, 2, LinuxPixelFormat::Bgrx).is_err());
        assert!(unpack_x11_or_pipewire_stride_to_rgb(&bgrx[..19], 12, 2, 2, 2, 2, LinuxPixelFormat::Bgrx).is_err());
    }
}
