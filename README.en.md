# DingDing Remote (叮叮远程)

[中文](README.md) · [Website](https://remote.llkan.com) · [Client Downloads (Releases)](https://github.com/zzusec/dingdingremote/releases)

Open-source remote desktop client and self-hosted UDP hole-punching rendezvous server. Deploy the server on any Linux machine with a public IP in one command, and connect your computers peer-to-peer over end-to-end encrypted QUIC + TLS 1.3 with no third party in between. Prebuilt packages are available on [GitHub Releases](https://github.com/zzusec/dingdingremote/releases) and [remote.llkan.com](https://remote.llkan.com).

## Screenshots

### Desktop Client

<p align="center">
  <img src="docs/screenshots/desktop-connect-en.png" alt="DingDing Remote Desktop — Remote Connect & Access Code Modal" width="100%" />
</p>

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/screenshots/desktop-my-devices.png" alt="My Devices — Cross-Platform Roster & Quick Actions" width="100%" />
      <br />
      <sub><b>My Devices & Quick Remote Actions</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/screenshots/desktop-device-dark.png" alt="This Device & Access Code Protection (Dark Mode)" width="100%" />
      <br />
      <sub><b>This Device & Dynamic Access Code (Dark Theme)</b></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/screenshots/desktop-selfhost-settings.png" alt="Self-Hosted Server & Appearance Settings" width="100%" />
      <br />
      <sub><b>Self-Hosted Server & Appearance Settings</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/screenshots/desktop-connect-light.png" alt="Remote Connect Workbench (Light Theme)" width="100%" />
      <br />
      <sub><b>Remote Connect Workbench (Light Theme)</b></sub>
    </td>
  </tr>
</table>

### Mobile Client

<table>
  <tr>
    <td width="33%" align="center">
      <img src="docs/screenshots/mobile-devices.png" alt="Mobile Device Roster & Action Sheet" width="100%" />
      <br />
      <sub><b>Device Roster & Quick Actions</b></sub>
    </td>
    <td width="33%" align="center">
      <img src="docs/screenshots/mobile-assist.png" alt="Mobile Remote Assist & Recent Connections" width="100%" />
      <br />
      <sub><b>Remote Assist & Recent Hosts</b></sub>
    </td>
    <td width="33%" align="center">
      <img src="docs/screenshots/mobile-session-panel.png" alt="Mobile In-Session Control Sheet" width="100%" />
      <br />
      <sub><b>In-Session Pointer & Quality Controls</b></sub>
    </td>
  </tr>
</table>

## How It Works

```
    Controlled computer             Your server                      Controller
  ┌──────────────┐  ① register   ┌────────────────┐  ② device ID + code  ┌──────────────┐
  │   rc-host    │ ────────────▶ │  ddr_server.py │ ◀──────────────────── │   rc-viewer  │
  │              │ ◀──────────── │  HTTPS + STUN  │ ────────────────────▶ │   / rc-gui   │
  └──────────────┘ ③ candidates  └────────────────┘      ③ candidates     └──────────────┘
          ▲                                                                         ▲
          └──────────── ④ UDP hole punching, then QUIC + TLS 1.3 end to end ────────┘
```

1. The controlled computer registers with your server and receives a nine-digit device ID. Only a salted `scrypt` hash of its access code is stored.
2. The controller submits the device ID and access code; once verified, the server opens a pairing session.
3. Both peers discover their public reflexive addresses via STUN and exchange candidate addresses and one-time punch tokens through the server.
4. Both peers punch UDP simultaneously and establish a direct QUIC + TLS 1.3 stream pinned to the host's certificate. **No video or input data passes through the server.**

Connections may fail when both peers sit behind symmetric NATs without a direct UDP path.

## Deploy the Server

On a Linux server with a public IP (Debian, Ubuntu, CentOS, Rocky, Alma, or Fedora), run as root:

```bash
curl -fsSL https://raw.githubusercontent.com/zzusec/dingdingremote/main/server/install.sh | sudo bash
```

- Listens on `21118/tcp` (HTTPS) and `3478/udp` (STUN); allow both ports in your firewall / security group.
- Pass `--host your.domain` for a domain name, or `--port` and `--stun-port` for custom ports.
- Writes client credentials to `/etc/ddremote-server/client.json` and prints a one-line config string.

Useful commands:

```bash
systemctl status ddremote-server        # service status
journalctl -u ddremote-server -f        # live logs
cat /etc/ddremote-server/client.json    # client configuration
```

## Configure Clients

Copy `/etc/ddremote-server/client.json` to each computer (or paste the one-line config string into **System Settings** in `rc-gui`):

| OS | Path |
|---|---|
| macOS / Linux | `~/.remotecraft/cloud.json` |
| Windows | `%USERPROFILE%\.remotecraft\cloud.json` |

## Build from Source

Requires Rust 1.75+, a C/C++ toolchain, and Python 3.9+.

Build and test the client workspace:

```bash
cargo build --release --workspace
cargo test --workspace
```

Binaries are produced in `target/release/`:
- `rc-gui` — desktop client UI
- `rc-host` — screen-sharing host (`rc-host --cloud`)
- `rc-viewer` — remote viewer window
- `rc-daemon` — local background host supervisor

Run and test the rendezvous server locally:

```bash
cd server
python3 -m pip install "aiohttp>=3.9,<4"
DDR_ENROLLMENT_KEY=at-least-16-characters DDR_BIND=127.0.0.1 python3 ddr_server.py
python3 -m unittest -v test_ddr_server.py
```

## Security

- Access codes are stored as salted `scrypt` hashes; each device accepts at most twenty wrong attempts per three-hour window.
- Controllers pin each computer's certificate on first contact (TOFU) and block connections if the certificate changes.
- Report security vulnerabilities privately via GitHub Security Advisories rather than public issues.

## License

[GNU Affero General Public License v3.0](LICENSE)

---

<p align="center">
  Community: <a href="https://linux.do">LINUX DO (linux.do)</a> · <a href="https://remote.llkan.com">Official Website</a>
</p>
