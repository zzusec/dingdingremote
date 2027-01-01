# v0.8.337 on Windows 7 SP1: failed

```
Microsoft Windows 7 Enterprise  Service Pack 1 6.1.7601 64-bit
ok    C runtime update
ok    internet is blocked
ok    installer
ok    rc-host starts
ok    rc-viewer starts
ok    rc-daemon starts
skip  hardware details: not in this version
same size 1280x768            -> 768
shrunk 1280x768 to 985x591    -> 768
enlarged 640x400 to 1280x800  -> 400
ok    rc-host keeps running
FAIL  remote control on this computer, 30 frames  (timeout) ll,"super_res":false,"target_bitrate":4000000,"video_presented_frames":0}
[2m2027-01-01T21:24:30.099609Z[0m [32m INFO[0m [2mrc_viewer::startup[0m[2m:[0m video_start id=1737755443 epoch=1 event=progress stage=Decoded ms=1196
[2m2027-01-01T21:24:31.857421Z[0m [33m WARN[0m [2mrc_viewer[0m[2m:[0m direct UDP P2P endpoint 172.30.0.2:51374 failed video verification; keeping relay/tunnel
[2m2027-01-01T21:24:31.857421Z[0m [32m INFO[0m [2mrc_viewer::startup[0m[2m:[0m video_start id=1737755443 epoch=1 event=superseded stage=Decoded ms=3080
[2m2027-01-01T21:24:31.857421Z[0m [32m INFO[0m [2mrc_viewer::startup[0m[2m:[0m video_start id=1737755443 epoch=0 event=path stage=Handshake ms=0
[2m2027-01-01T21:24:36.802734Z[0m [32m INFO[0m [2mrc_viewer[0m[2m:[0m UDP P2P sending offer with candidates=["172.30.0.2:59931"]
[2m2027-01-01T21:24:41.593750Z[0m [33m WARN[0m [2mrc_viewer[0m[2m:[0m UDP P2P timed out waiting for host UdpP2pAnswer
[2m2027-01-01T21:24:56.314453Z[0m [32m INFO[0m [2mrc_viewer[0m[2m:[0m UDP P2P sending offer with candidates=["172.30.0.2:57068"]
[2m2027-01-01T21:25:01.133789Z[0m [33m WARN[0m [2mrc_viewer[0m[2m:[0m UDP P2P timed out waiting for host UdpP2pAnswer
[2m2027-01-01T21:25:30.240234Z[0m [32m INFO[0m [2mrc_viewer[0m[2m:[0m UDP P2P sending offer with candidates=["172.30.0.2:57092"]
[2m2027-01-01T21:25:34.926757Z[0m [33m WARN[0m [2mrc_viewer[0m[2m:[0m UDP P2P timed out waiting for host UdpP2pAnswer
CE, 
uiSliceSizeConstrain
t = 120000 
,
uiMaxN
alsize = 120000,
 
will t
ak
e 
uiM
axN
alsize!

[OpenH264] this = 0x0000
0
0
00
0060d8a0, W
a
rning:Par
amVa
lidati
o
n()
ok    service: install
ok    service: runs
ok    service: remove
ok    main window opens
ok    main window stays open
note  gui-error-any.log: WGPU error: Failed to create wgpu adapter, no suitable adapter found.
note  gui-error-dx12.log: WGPU error: Failed to create surface for any enabled backend: {}
note  gui-error-gl-soft.log: egui_glow: OpenGL: egui_glow requires opengl 2.0+. 
note  gui-error-gl.log: egui_glow: OpenGL: egui_glow requires opengl 2.0+. 
ok    uninstaller
```

![at-10-min.jpg](at-10-min.jpg)

![at-12-min.jpg](at-12-min.jpg)

![at-8-min.jpg](at-8-min.jpg)

![end.jpg](end.jpg)

![screen.jpg](screen.jpg)

![window.png](window.png)

https://github.com/zzusec/dingdingremote/actions/runs/53143313783
