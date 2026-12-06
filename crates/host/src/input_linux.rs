//! Linux input injection — `/dev/uinput` virtual HID device + macOS -> evdev keymap
//! + 24-byte `struct input_event` binary serializer.

#![cfg_attr(not(target_os = "linux"), allow(dead_code))]

/// Translate a macOS virtual keycode (`Carbon/HIToolbox/Events.h`, `kVK_*`) to a
/// Linux `<linux/input-event-codes.h>` `KEY_*` evdev code.
pub fn macos_keycode_to_linux_evdev(mac_keycode: u32) -> Option<u16> {
    match mac_keycode {
        // QWERTY / ASDF / ZXCV Letters (all 26)
        0x0C => Some(16), // KEY_Q
        0x0D => Some(17), // KEY_W
        0x0E => Some(18), // KEY_E
        0x0F => Some(19), // KEY_R
        0x11 => Some(20), // KEY_T
        0x10 => Some(21), // KEY_Y
        0x20 => Some(22), // KEY_U
        0x22 => Some(23), // KEY_I
        0x1F => Some(24), // KEY_O
        0x23 => Some(25), // KEY_P
        0x00 => Some(30), // KEY_A
        0x01 => Some(31), // KEY_S
        0x02 => Some(32), // KEY_D
        0x03 => Some(33), // KEY_F
        0x05 => Some(34), // KEY_G
        0x04 => Some(35), // KEY_H
        0x26 => Some(36), // KEY_J
        0x28 => Some(37), // KEY_K
        0x25 => Some(38), // KEY_L
        0x06 => Some(44), // KEY_Z
        0x07 => Some(45), // KEY_X
        0x08 => Some(46), // KEY_C
        0x09 => Some(47), // KEY_V
        0x0B => Some(48), // KEY_B
        0x2D => Some(49), // KEY_N
        0x2E => Some(50), // KEY_M

        // Number Row
        0x12 => Some(2),  // KEY_1
        0x13 => Some(3),  // KEY_2
        0x14 => Some(4),  // KEY_3
        0x15 => Some(5),  // KEY_4
        0x17 => Some(6),  // KEY_5
        0x16 => Some(7),  // KEY_6
        0x1A => Some(8),  // KEY_7
        0x1C => Some(9),  // KEY_8
        0x19 => Some(10), // KEY_9
        0x1D => Some(11), // KEY_0

        // Punctuation
        0x1B => Some(12), // KEY_MINUS
        0x18 => Some(13), // KEY_EQUAL
        0x21 => Some(26), // KEY_LEFTBRACE
        0x1E => Some(27), // KEY_RIGHTBRACE
        0x29 => Some(39), // KEY_SEMICOLON
        0x27 => Some(40), // KEY_APOSTROPHE
        0x32 => Some(41), // KEY_GRAVE
        0x2A => Some(43), // KEY_BACKSLASH
        0x2B => Some(51), // KEY_COMMA
        0x2F => Some(52), // KEY_DOT
        0x2C => Some(53), // KEY_SLASH

        // Special / Editing / Navigation
        0x35 => Some(1),   // KEY_ESC
        0x33 => Some(14),  // KEY_BACKSPACE
        0x30 => Some(15),  // KEY_TAB
        0x24 => Some(28),  // KEY_ENTER
        0x4C => Some(96),  // KEY_KPENTER
        0x31 => Some(57),  // KEY_SPACE
        0x39 => Some(58),  // KEY_CAPSLOCK
        0x73 => Some(102), // KEY_HOME
        0x74 => Some(104), // KEY_PAGEUP
        0x77 => Some(107), // KEY_END
        0x79 => Some(109), // KEY_PAGEDOWN
        0x72 => Some(110), // KEY_INSERT
        0x75 => Some(111), // KEY_DELETE

        // Modifiers
        0x3B => Some(29),  // KEY_LEFTCTRL
        0x3E => Some(97),  // KEY_RIGHTCTRL
        0x38 => Some(42),  // KEY_LEFTSHIFT
        0x3C => Some(54),  // KEY_RIGHTSHIFT
        0x3A => Some(56),  // KEY_LEFTALT
        0x3D => Some(100), // KEY_RIGHTALT
        0x37 => Some(125), // KEY_LEFTMETA
        0x36 => Some(126), // KEY_RIGHTMETA

        // Arrows
        0x7E => Some(103), // KEY_UP
        0x7B => Some(105), // KEY_LEFT
        0x7C => Some(106), // KEY_RIGHT
        0x7D => Some(108), // KEY_DOWN

        // Function Keys F1..=F12
        0x7A => Some(59), // KEY_F1
        0x78 => Some(60), // KEY_F2
        0x63 => Some(61), // KEY_F3
        0x76 => Some(62), // KEY_F4
        0x60 => Some(63), // KEY_F5
        0x61 => Some(64), // KEY_F6
        0x62 => Some(65), // KEY_F7
        0x64 => Some(66), // KEY_F8
        0x65 => Some(67), // KEY_F9
        0x6D => Some(68), // KEY_F10
        0x67 => Some(87), // KEY_F11
        0x6F => Some(88), // KEY_F12

        _ => None,
    }
}

/// Serialize a 64-bit Linux `struct input_event` (`timeval` + `type` + `code` + `value`)
/// into its exact 24-byte little-endian binary wire representation.
pub fn encode_evdev_event(
    tv_sec: i64,
    tv_usec: i64,
    type_: u16,
    code: u16,
    value: i32,
) -> [u8; 24] {
    let mut out = [0u8; 24];
    out[0..8].copy_from_slice(&tv_sec.to_le_bytes());
    out[8..16].copy_from_slice(&tv_usec.to_le_bytes());
    out[16..18].copy_from_slice(&type_.to_le_bytes());
    out[18..20].copy_from_slice(&code.to_le_bytes());
    out[20..24].copy_from_slice(&value.to_le_bytes());
    out
}

#[cfg(target_os = "linux")]
mod imp {
    use super::{encode_evdev_event, macos_keycode_to_linux_evdev};
    use crate::input::{GestureAction, GestureInjector, InputBackend, TouchpadGesture};
    use parking_lot::Mutex;
    use remotecraft_core::{InputEvent, InputKind};
    use std::collections::HashSet;
    use std::ffi::c_int;
    use std::sync::atomic::{AtomicBool, Ordering};

    // Linux <linux/uinput.h> ioctl numbers & constants
    const UI_SET_EVBIT: libc::Ioctl = 0x4004_5564;
    const UI_SET_KEYBIT: libc::Ioctl = 0x4004_5565;
    const UI_SET_RELBIT: libc::Ioctl = 0x4004_5566;
    const UI_SET_ABSBIT: libc::Ioctl = 0x4004_5567;
    const UI_DEV_SETUP: libc::Ioctl = 0x405c_5503;
    const UI_ABS_SETUP: libc::Ioctl = 0x401c_5504;
    const UI_DEV_CREATE: libc::Ioctl = 0x5501;
    const UI_DEV_DESTROY: libc::Ioctl = 0x5502;

    const BUS_USB: u16 = 0x03;

    const EV_SYN: u16 = 0x00;
    const EV_KEY: u16 = 0x01;
    const EV_REL: u16 = 0x02;
    const EV_ABS: u16 = 0x03;

    const SYN_REPORT: u16 = 0x00;
    const REL_X: u16 = 0x00;
    const REL_Y: u16 = 0x01;
    const REL_HWHEEL: u16 = 0x06;
    const REL_WHEEL: u16 = 0x08;
    const ABS_X: u16 = 0x00;
    const ABS_Y: u16 = 0x01;

    const BTN_LEFT: u16 = 0x110;
    const BTN_RIGHT: u16 = 0x111;
    const BTN_MIDDLE: u16 = 0x112;
    const KEY_LEFTCTRL: u16 = 29;

    #[repr(C)]
    struct InputId {
        bustype: u16,
        vendor: u16,
        product: u16,
        version: u16,
    }

    #[repr(C)]
    struct UinputSetup {
        id: InputId,
        name: [u8; 80],
        ff_effects_max: u32,
    }

    #[repr(C)]
    struct InputAbsinfo {
        value: i32,
        minimum: i32,
        maximum: i32,
        fuzz: i32,
        flat: i32,
        resolution: i32,
    }

    #[repr(C)]
    struct UinputAbsSetup {
        code: u16,
        absinfo: InputAbsinfo,
    }

    fn check_ioctl(ret: c_int, op: &str) -> Result<(), String> {
        if ret < 0 {
            Err(format!("uinput ioctl {op} failed: {}", std::io::Error::last_os_error()))
        } else {
            Ok(())
        }
    }

    pub struct UInputDevice {
        fd: c_int,
        created: bool,
    }

    impl UInputDevice {
        pub fn new() -> Result<Self, String> {
            unsafe {
                let fd = libc::open(
                    b"/dev/uinput\0".as_ptr().cast(),
                    libc::O_WRONLY | libc::O_NONBLOCK | libc::O_CLOEXEC,
                );
                if fd < 0 {
                    return Err(format!(
                        "open /dev/uinput failed: {}",
                        std::io::Error::last_os_error()
                    ));
                }

                let mut dev = Self { fd, created: false };

                for &ev in &[EV_SYN, EV_KEY, EV_REL, EV_ABS] {
                    check_ioctl(libc::ioctl(fd, UI_SET_EVBIT, c_int::from(ev)), "UI_SET_EVBIT")?;
                }
                for key in 1u16..=248 {
                    check_ioctl(
                        libc::ioctl(fd, UI_SET_KEYBIT, c_int::from(key)),
                        "UI_SET_KEYBIT",
                    )?;
                }
                for &btn in &[BTN_LEFT, BTN_RIGHT, BTN_MIDDLE] {
                    check_ioctl(
                        libc::ioctl(fd, UI_SET_KEYBIT, c_int::from(btn)),
                        "UI_SET_KEYBIT(BTN)",
                    )?;
                }
                for &rel in &[REL_X, REL_Y, REL_WHEEL, REL_HWHEEL] {
                    check_ioctl(
                        libc::ioctl(fd, UI_SET_RELBIT, c_int::from(rel)),
                        "UI_SET_RELBIT",
                    )?;
                }
                for &abs in &[ABS_X, ABS_Y] {
                    check_ioctl(
                        libc::ioctl(fd, UI_SET_ABSBIT, c_int::from(abs)),
                        "UI_SET_ABSBIT",
                    )?;
                    let abs_setup = UinputAbsSetup {
                        code: abs,
                        absinfo: InputAbsinfo {
                            value: 0,
                            minimum: 0,
                            maximum: 65_535,
                            fuzz: 0,
                            flat: 0,
                            resolution: 0,
                        },
                    };
                    check_ioctl(
                        libc::ioctl(fd, UI_ABS_SETUP, &abs_setup as *const UinputAbsSetup),
                        "UI_ABS_SETUP",
                    )?;
                }

                let mut name = [0u8; 80];
                let label = b"RemoteCraft Virtual Input";
                name[..label.len()].copy_from_slice(label);
                let setup = UinputSetup {
                    id: InputId {
                        bustype: BUS_USB,
                        vendor: 0x1d6b,
                        product: 0x0104,
                        version: 1,
                    },
                    name,
                    ff_effects_max: 0,
                };
                check_ioctl(
                    libc::ioctl(fd, UI_DEV_SETUP, &setup as *const UinputSetup),
                    "UI_DEV_SETUP",
                )?;
                check_ioctl(libc::ioctl(fd, UI_DEV_CREATE), "UI_DEV_CREATE")?;
                dev.created = true;
                Ok(dev)
            }
        }

        pub fn emit(&self, type_: u16, code: u16, value: i32) -> Result<(), String> {
            let bytes = encode_evdev_event(0, 0, type_, code, value);
            let written =
                unsafe { libc::write(self.fd, bytes.as_ptr().cast(), bytes.len()) };
            if written != bytes.len() as isize {
                return Err(format!(
                    "uinput write failed (wrote {written}/24): {}",
                    std::io::Error::last_os_error()
                ));
            }
            Ok(())
        }

        pub fn sync(&self) -> Result<(), String> {
            self.emit(EV_SYN, SYN_REPORT, 0)
        }

        pub fn send_abs_pointer(&self, abs_x: i32, abs_y: i32) -> Result<(), String> {
            self.emit(EV_ABS, ABS_X, abs_x.clamp(0, 65_535))?;
            self.emit(EV_ABS, ABS_Y, abs_y.clamp(0, 65_535))?;
            self.sync()
        }

        pub fn send_mouse_button(&self, button: u8, down: bool) -> Result<(), String> {
            let code = match button {
                1 => BTN_RIGHT,
                2 => BTN_MIDDLE,
                _ => BTN_LEFT,
            };
            self.emit(EV_KEY, code, i32::from(down))?;
            self.sync()
        }

        pub fn send_key(&self, evdev_code: u16, down: bool) -> Result<(), String> {
            self.emit(EV_KEY, evdev_code, i32::from(down))?;
            self.sync()
        }

        pub fn send_scroll(&self, dy: i32, dx: i32) -> Result<(), String> {
            if dy != 0 {
                self.emit(EV_REL, REL_WHEEL, dy)?;
            }
            if dx != 0 {
                self.emit(EV_REL, REL_HWHEEL, dx)?;
            }
            if dy != 0 || dx != 0 {
                self.sync()?;
            }
            Ok(())
        }
    }

    impl Drop for UInputDevice {
        fn drop(&mut self) {
            unsafe {
                if self.created {
                    let _ = libc::ioctl(self.fd, UI_DEV_DESTROY);
                }
                if self.fd >= 0 {
                    let _ = libc::close(self.fd);
                }
            }
        }
    }

    pub struct LinuxInputBackend {
        device: Mutex<Option<UInputDevice>>,
        warned: AtomicBool,
    }

    impl LinuxInputBackend {
        pub fn new() -> Self {
            Self {
                device: Mutex::new(None),
                warned: AtomicBool::new(false),
            }
        }

        fn with_device<F: FnOnce(&UInputDevice) -> Result<(), String>>(&self, f: F) {
            let mut guard = self.device.lock();
            if guard.is_none() {
                match UInputDevice::new() {
                    Ok(dev) => *guard = Some(dev),
                    Err(err) => {
                        if !self.warned.swap(true, Ordering::Relaxed) {
                            tracing::error!("Linux uinput initialization failed: {err}");
                        }
                        return;
                    }
                }
            }
            if let Some(ref dev) = *guard {
                if let Err(err) = f(dev) {
                    tracing::warn!("Linux uinput event write error: {err}");
                }
            }
        }

        fn scale_abs(x: f64, y: f64, width: u32, height: u32) -> Option<(i32, i32)> {
            if !x.is_finite() || !y.is_finite() || width == 0 || height == 0 {
                return None;
            }
            let nx = (x / f64::from(width)).clamp(0.0, 1.0);
            let ny = (y / f64::from(height)).clamp(0.0, 1.0);
            Some(((nx * 65_535.0).round() as i32, (ny * 65_535.0).round() as i32))
        }
    }

    impl InputBackend for LinuxInputBackend {
        fn inject_on_display(&self, ev: &InputEvent, width: u32, height: u32, _display_id: u32) {
            if !ev.x.is_finite() || !ev.y.is_finite() || !ev.scroll_delta_y.is_finite() {
                return;
            }
            match ev.kind {
                InputKind::MouseMove => {
                    if let Some((ax, ay)) = Self::scale_abs(ev.x, ev.y, width, height) {
                        self.with_device(|dev| dev.send_abs_pointer(ax, ay));
                    }
                }
                InputKind::MouseDown | InputKind::MouseUp => {
                    let down = ev.kind == InputKind::MouseDown;
                    if let Some((ax, ay)) = Self::scale_abs(ev.x, ev.y, width, height) {
                        self.with_device(|dev| {
                            dev.send_abs_pointer(ax, ay)?;
                            dev.send_mouse_button(ev.button, down)
                        });
                    }
                }
                InputKind::Scroll => {
                    let dy = ev.scroll_delta_y.round() as i32;
                    let dx = ev.x.round() as i32;
                    self.with_device(|dev| dev.send_scroll(dy, dx));
                }
                InputKind::KeyDown | InputKind::KeyUp => {
                    if let Some(code) = macos_keycode_to_linux_evdev(u32::from(ev.key_code)) {
                        let down = ev.kind == InputKind::KeyDown;
                        self.with_device(|dev| dev.send_key(code, down));
                    }
                }
            }
        }

        fn inject_gesture(&self, injector: &mut GestureInjector, gesture: &TouchpadGesture) {
            let actions = injector.translate(gesture);
            for action in actions {
                match action {
                    GestureAction::ContinuousScroll(fields) => {
                        let dy = (fields.point_delta_axis1 / 10.0).round() as i32;
                        let dx = (fields.point_delta_axis2 / 10.0).round() as i32;
                        self.with_device(|dev| dev.send_scroll(dy, dx));
                    }
                    GestureAction::Shortcut { key_code, .. } => {
                        if let Some(code) = macos_keycode_to_linux_evdev(u32::from(key_code)) {
                            self.with_device(|dev| {
                                dev.emit(EV_KEY, KEY_LEFTCTRL, 1)?;
                                dev.emit(EV_KEY, code, 1)?;
                                dev.sync()?;
                                dev.emit(EV_KEY, code, 0)?;
                                dev.emit(EV_KEY, KEY_LEFTCTRL, 0)?;
                                dev.sync()
                            });
                        }
                    }
                }
            }
        }

        fn release_participant(&self, held_keys: &HashSet<u16>, held_buttons: &[bool; 3]) {
            if held_keys.is_empty() && !held_buttons.iter().any(|&b| b) {
                return;
            }
            self.with_device(|dev| {
                for &key in held_keys {
                    if let Some(code) = macos_keycode_to_linux_evdev(u32::from(key)) {
                        dev.emit(EV_KEY, code, 0)?;
                    }
                }
                for (btn, &down) in held_buttons.iter().enumerate() {
                    if down {
                        let code = match btn {
                            1 => BTN_RIGHT,
                            2 => BTN_MIDDLE,
                            _ => BTN_LEFT,
                        };
                        dev.emit(EV_KEY, code, 0)?;
                    }
                }
                dev.sync()
            });
        }
    }
}

#[cfg(target_os = "linux")]
pub use imp::LinuxInputBackend;

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn maps_macos_keycodes_to_linux_evdev_codes() {
        assert_eq!(macos_keycode_to_linux_evdev(0), Some(30));   // KEY_A
        assert_eq!(macos_keycode_to_linux_evdev(1), Some(31));   // KEY_S
        assert_eq!(macos_keycode_to_linux_evdev(2), Some(32));   // KEY_D
        assert_eq!(macos_keycode_to_linux_evdev(13), Some(17));  // KEY_W

        // Digits & Return/Space/Backspace/Tab/Esc
        assert_eq!(macos_keycode_to_linux_evdev(18), Some(2));   // KEY_1
        assert_eq!(macos_keycode_to_linux_evdev(29), Some(11));  // KEY_0
        assert_eq!(macos_keycode_to_linux_evdev(36), Some(28));  // KEY_ENTER
        assert_eq!(macos_keycode_to_linux_evdev(49), Some(57));  // KEY_SPACE
        assert_eq!(macos_keycode_to_linux_evdev(51), Some(14));  // KEY_BACKSPACE
        assert_eq!(macos_keycode_to_linux_evdev(48), Some(15));  // KEY_TAB
        assert_eq!(macos_keycode_to_linux_evdev(53), Some(1));   // KEY_ESC

        // Modifiers, Arrows, F1..F12
        assert_eq!(macos_keycode_to_linux_evdev(55), Some(125)); // KEY_LEFTMETA
        assert_eq!(macos_keycode_to_linux_evdev(56), Some(42));  // KEY_LEFTSHIFT
        assert_eq!(macos_keycode_to_linux_evdev(58), Some(56));  // KEY_LEFTALT
        assert_eq!(macos_keycode_to_linux_evdev(59), Some(29));  // KEY_LEFTCTRL
        assert_eq!(macos_keycode_to_linux_evdev(123), Some(105)); // KEY_LEFT
        assert_eq!(macos_keycode_to_linux_evdev(124), Some(106)); // KEY_RIGHT
        assert_eq!(macos_keycode_to_linux_evdev(125), Some(108)); // KEY_DOWN
        assert_eq!(macos_keycode_to_linux_evdev(126), Some(103)); // KEY_UP
        assert_eq!(macos_keycode_to_linux_evdev(122), Some(59)); // KEY_F1
        assert_eq!(macos_keycode_to_linux_evdev(111), Some(88)); // KEY_F12
        assert_eq!(macos_keycode_to_linux_evdev(0xFFFE), None);
    }

    #[test]
    fn encodes_24_byte_linux_input_event_in_exact_binary_layout() {
        let ev = encode_evdev_event(1_700_000_000, 123_456, 0x02, 0x08, -3);
        assert_eq!(ev.len(), 24);
        assert_eq!(i64::from_le_bytes(ev[0..8].try_into().unwrap()), 1_700_000_000);
        assert_eq!(i64::from_le_bytes(ev[8..16].try_into().unwrap()), 123_456);
        assert_eq!(u16::from_le_bytes(ev[16..18].try_into().unwrap()), 0x02);
        assert_eq!(u16::from_le_bytes(ev[18..20].try_into().unwrap()), 0x08);
        assert_eq!(i32::from_le_bytes(ev[20..24].try_into().unwrap()), -3);
    }
}
