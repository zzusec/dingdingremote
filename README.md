# 叮叮远程（DingDing Remote）

[English](README.en.md) · [官网](https://remote.llkan.com) · [客户端下载（Releases）](https://github.com/zzusec/dingdingremote/releases)

开源的远程桌面客户端与可自建部署的打洞协调服务。只需一台具有公网 IP 的 Linux 服务器，运行一条安装命令即可部署自己的协调服务，实现不经过任何第三方的端到端加密点对点远控。预编译安装包可在 [GitHub Releases](https://github.com/zzusec/dingdingremote/releases) 或 [官网](https://remote.llkan.com) 免费下载。

## 界面预览

### 桌面客户端

<p align="center">
  <img src="docs/screenshots/desktop-connect-light.png" alt="叮叮远程桌面端 — 远程连接工作台" width="100%" />
</p>

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/screenshots/desktop-my-devices.png" alt="我的设备 — 跨平台设备管理与快捷远控" width="100%" />
      <br />
      <sub><b>我的设备与一键远控操作</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/screenshots/desktop-device-dark.png" alt="本机设备与连接码保护（深色主题）" width="100%" />
      <br />
      <sub><b>本机设备与动态连接码（深色外观）</b></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/screenshots/desktop-selfhost-settings.png" alt="自建服务器与界面配置" width="100%" />
      <br />
      <sub><b>自建服务器配置与界面定制</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/screenshots/desktop-connect-en.png" alt="多语言界面与连接码校验弹窗" width="100%" />
      <br />
      <sub><b>多语言界面与连接码校验弹窗</b></sub>
    </td>
  </tr>
</table>

### 移动客户端

<table>
  <tr>
    <td width="33%" align="center">
      <img src="docs/screenshots/mobile-devices.png" alt="移动端可控设备与快捷操作菜单" width="100%" />
      <br />
      <sub><b>可控设备与底部快捷菜单</b></sub>
    </td>
    <td width="33%" align="center">
      <img src="docs/screenshots/mobile-assist.png" alt="移动端远程协助与最近连接" width="100%" />
      <br />
      <sub><b>远程协助与最近连接</b></sub>
    </td>
    <td width="33%" align="center">
      <img src="docs/screenshots/mobile-session-panel.png" alt="移动端远控会话画质与触控面板" width="100%" />
      <br />
      <sub><b>远控会话画质与触控面板</b></sub>
    </td>
  </tr>
</table>

## 工作方式

```
      被控电脑                    你的服务器                    控制端
  ┌──────────────┐   ① 登记设备   ┌────────────────┐   ② 设备 ID + 连接码   ┌──────────────┐
  │   rc-host    │ ─────────────▶ │  ddr_server.py │ ◀──────────────────── │   rc-viewer  │
  │              │ ◀───────────── │   HTTPS + STUN │ ────────────────────▶ │   / rc-gui   │
  └──────────────┘ ③ 交换打洞地址  └────────────────┘    ③ 交换打洞地址      └──────────────┘
          ▲                                                                         ▲
          └──────────────── ④ UDP 打洞直连（QUIC + TLS 1.3，端到端加密） ─────────────┘
```

1. 被控电脑在你的服务器上登记，获得 9 位设备 ID；连接码只以随机盐 `scrypt` 哈希形式保存在服务器上。
2. 控制端提交设备 ID 与连接码，服务器校验通过后创建一次性配对会话。
3. 双方通过服务器的 STUN 端口获知各自公网映射地址，并经服务器交换候选地址与一次性打洞令牌。
4. 两端同时向对方发起 UDP 打洞，打通后直接建立 QUIC + TLS 1.3 加密流，被控端画面与控制端键鼠数据全程点对点直连，**不经过服务器转发**。

两端均处于严格对称型 NAT 后且无直连路径时，打洞直连可能无法建立连接。

## 部署服务器

需要一台具有公网 IP 的 Linux 服务器（Debian、Ubuntu、CentOS、Rocky、Alma、Fedora 均可），以 root 运行：

```bash
curl -fsSL https://raw.githubusercontent.com/zzusec/dingdingremote/main/server/install.sh | sudo bash
```

- 默认监听 `21118/tcp`（HTTPS）与 `3478/udp`（STUN），请在安全组/防火墙放行这两个端口。
- 有域名可加 `--host 你的域名`；自定义端口可加 `--port` 与 `--stun-port`。
- 安装完成后会在 `/etc/ddremote-server/client.json` 生成客户端配置并打印一行快捷配置串。

常用维护命令：

```bash
systemctl status ddremote-server        # 查看运行状态
journalctl -u ddremote-server -f        # 查看实时日志
cat /etc/ddremote-server/client.json    # 查看客户端配置
```

## 配置客户端

将服务器生成的 `/etc/ddremote-server/client.json` 保存到每台电脑的以下路径（或直接在客户端「系统设置」中粘贴配置串并保存）：

| 系统 | 配置文件路径 |
|---|---|
| macOS / Linux | `~/.remotecraft/cloud.json` |
| Windows | `%USERPROFILE%\.remotecraft\cloud.json` |

## 从源码编译

需要 Rust 1.75+、C/C++ 编译工具链与 Python 3.9+。

编译并测试客户端全部组件：

```bash
cargo build --release --workspace
cargo test --workspace
```

编译产物位于 `target/release/`：
- `rc-gui`：桌面图形主界面
- `rc-host`：被控端屏幕共享服务（`rc-host --cloud`）
- `rc-viewer`：控制端远程窗口
- `rc-daemon`：本地后台守护进程

本地运行与测试协调服务器：

```bash
cd server
python3 -m pip install "aiohttp>=3.9,<4"
DDR_ENROLLMENT_KEY=至少16位的密钥 DDR_BIND=127.0.0.1 python3 ddr_server.py
python3 -m unittest -v test_ddr_server.py
```

## 安全说明

- 连接码采用随机盐 `scrypt` 哈希存储；单台设备每 3 小时最多允许输错 20 次连接码。
- 控制端首次连接时绑定被控端证书指纹（TOFU），后续若证书发生变化将拦截连接并告警。
- 发现安全问题请通过 GitHub Security Advisories 私下报告，请勿公开提交 Issue。

## 许可证

[GNU Affero General Public License v3.0](LICENSE)

---

<p align="center">
  社区支持：<a href="https://linux.do">LINUX DO (linux.do)</a> · <a href="https://remote.llkan.com">叮叮远程官网</a>
</p>
