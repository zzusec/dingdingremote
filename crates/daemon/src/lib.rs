//! Baseline local IPC protocol between `rc-gui` and `rc-daemon` (hole-punching edition).

pub mod host_log;

use serde::{Deserialize, Serialize};

pub const SOCKET_PATH: &str = "/tmp/remotecraft-daemon.sock";
pub const IPC_PORT: u16 = 19527;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub enum DaemonCommand {
    Status,
    StartHost {
        #[serde(default)]
        width: u32,
        #[serde(default)]
        height: u32,
        #[serde(default)]
        fps: u32,
        #[serde(default)]
        bitrate: u64,
    },
    StopHost,
    IsRunning,
    Shutdown,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub enum DaemonResponse {
    Pong,
    Status {
        running: bool,
        host_pid: Option<u32>,
        uptime_secs: u64,
    },
    HostStarted { pid: u32 },
    HostStopped,
    HostRunning { pid: u32 },
    HostNotRunning,
    Error(String),
    Ok,
}

pub fn encode_msg<T: Serialize>(msg: &T) -> anyhow::Result<Vec<u8>> {
    let json = serde_json::to_vec(msg)?;
    let len = json.len() as u32;
    let mut frame = len.to_be_bytes().to_vec();
    frame.extend_from_slice(&json);
    Ok(frame)
}

pub async fn read_msg<T: for<'de> Deserialize<'de>>(
    reader: &mut (impl tokio::io::AsyncRead + Unpin),
) -> anyhow::Result<T> {
    use tokio::io::AsyncReadExt;
    let mut len_buf = [0u8; 4];
    reader.read_exact(&mut len_buf).await?;
    let len = u32::from_be_bytes(len_buf) as usize;
    if len == 0 || len > 1024 * 1024 {
        anyhow::bail!("IPC message size out of bounds: {len}");
    }
    let mut buf = vec![0u8; len];
    reader.read_exact(&mut buf).await?;
    Ok(serde_json::from_slice(&buf)?)
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::io::Cursor;

    #[tokio::test]
    async fn daemon_ipc_roundtrip() {
        let encoded = encode_msg(&DaemonCommand::StopHost).unwrap();
        let mut cur = Cursor::new(encoded);
        let decoded: DaemonCommand = read_msg(&mut cur).await.unwrap();
        assert!(matches!(decoded, DaemonCommand::StopHost));
    }
}
