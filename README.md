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
ok    rc-host keeps running
FAIL  remote control on this computer, 30 frames  (timeout) ll,"super_res":false,"target_bitrate":4000000,"video_presented_frames":0}
[2m2027-01-01T21:07:51.900390Z[0m [32m INFO[0m [2mrc_viewer::startup[0m[2m:[0m video_start id=4244955889 epoch=1 event=progress stage=Decoded ms=1824
[2m2027-01-01T21:07:53.110351Z[0m [33m WARN[0m [2mrc_viewer[0m[2m:[0m direct UDP P2P endpoint 172.30.0.2:55694 failed video verification; keeping relay/tunnel
[2m2027-01-01T21:07:53.110351Z[0m [32m INFO[0m [2mrc_viewer::startup[0m[2m:[0m video_start id=4244955889 epoch=1 event=superseded stage=Decoded ms=3151
[2m2027-01-01T21:07:53.110351Z[0m [32m INFO[0m [2mrc_viewer::startup[0m[2m:[0m video_start id=4244955889 epoch=0 event=path stage=Handshake ms=0
[2m2027-01-01T21:07:58.257812Z[0m [32m INFO[0m [2mrc_viewer[0m[2m:[0m UDP P2P sending offer with candidates=["172.30.0.2:50130"]
[2m2027-01-01T21:08:03.216796Z[0m [33m WARN[0m [2mrc_viewer[0m[2m:[0m UDP P2P timed out waiting for host UdpP2pAnswer
[2m2027-01-01T21:08:18.453125Z[0m [32m INFO[0m [2mrc_viewer[0m[2m:[0m UDP P2P sending offer with candidates=["172.30.0.2:55589"]
[2m2027-01-01T21:08:23.415039Z[0m [33m WARN[0m [2mrc_viewer[0m[2m:[0m UDP P2P timed out waiting for host UdpP2pAnswer
[2m2027-01-01T21:08:53.449218Z[0m [32m INFO[0m [2mrc_viewer[0m[2m:[0m UDP P2P sending offer with candidates=["172.30.0.2:52440"]
[2m2027-01-01T21:08:58.241210Z[0m [33m WARN[0m [2mrc_viewer[0m[2m:[0m UDP P2P timed out waiting for host UdpP2pAnswer
[2m2027-01-01T21:07:50.305664Z[0m [32m INFO[0m [2mrc_host[0m[2m:[0m video_start id=4244955889 stage=sent ms=923 udp=false tunnel=true
[2m2027-01-01T21:07:50.307617Z[0m [32m INFO[0m [2mrc_host[0m[2m:[0m direct UDP P2P media & fast-input active â†’ 172.30.0.2:61347 (handoff=true)
[2m2027-01-01T21:07:50.356445Z[0m [32m INFO[0m [2mrc_host[0m[2m:[0m video_start id=4244955889 stage=sent ms=978 udp=true tunnel=true
[2m2027-01-01T21:07:51.804687Z[0m [32m INFO[0m [2mrc_host[0m[2m:[0m adaptive fps: target now 22 fps
[2m2027-01-01T21:07:58.618164Z[0m [32m INFO[0m [2mrc_host[0m[2m:[0m UDP P2P answer candidates=["172.30.0.2:62872"] peer_candidates=[172.30.0.2:50130]
[2m2027-01-01T21:08:18.819335Z[0m [32m INFO[0m [2mrc_host[0m[2m:[0m UDP P2P answer candidates=["172.30.0.2:64036"] peer_candidates=[172.30.0.2:55589]
[2m2027-01-01T21:08:53.814453Z[0m [32m INFO[0m [2mrc_host[0m[2m:[0m UDP P2P answer candidates=["172.30.0.2:63265"] peer_candidates=[172.30.0.2:52440]
[2m2027-01-01T21:09:49.444335Z[0m [33m WARN[0m [2mrc_host[0m[2m:[0m UDP P2P answer send failed; keeping relay/tunnel
[2m2027-01-01T21:09:49.445312Z[0m [33m WARN[0m [2mrc_host[0m[2m:[0m UDP P2P answer send failed; keeping relay/tunnel
[2m2027-01-01T21:09:49.446289Z[0m [33m WARN[0m [2mrc_host[0m[2m:[0m UDP P2P answer send failed; keeping relay/tunnel
[2m2027-01-01T21:09:49.444335Z[0m [33m WARN[0m [2mrc_host[0m[2m:[0m direct UDP P2P media disabled; falling back (relay_udp=false)
[2m2027-01-01T21:09:49.469726Z[0m [32m INFO[0m [2mrc_host[0m[2m:[0m picture: captured 37 changed 8 sent 36 udp=Ok(false) 1280x768 4000000bps
[OpenH264] this = 0x00000000005ef140, Warning:ParamValidationExt(), slice mode = SM_SIZELIMITED_SLICE, uiSliceSizeConstraint = 120000 ,uiMaxNalsize = 120000, will take uiMaxNalsize!
[OpenH264] this = 0x00000000005ef140, Warning:ParamValidation(), AdaptiveQuant(1) is not supported yet for screen content, auto turned off
[OpenH264] this = 0x00000000005ef140, Warning:ParamValidation(), BackgroundDetection(1) is not supported yet for screen content, auto turned off
[OpenH264] this = 0x000000000064cc20, Warning:ParamValidationExt(), slice mode = SM_SIZELIMITED_SLICE, uiSliceSizeConstraint = 120000 ,uiMaxNalsize = 120000, will take uiMaxNalsize!
[OpenH264] this = 0x000000000064cc20, Warning:ParamValidation(), AdaptiveQuant(1) is not supported yet for screen content, auto turned off
[OpenH264] this = 0x000000000064cc20, Warning:ParamValidation(), BackgroundDetection(1) is not supported yet for screen content, auto turned off
[OpenH264] this = 0x000000000064cd70, Warning:ParamValidationExt(), slice mode = SM_SIZELIMITED_SLICE, uiSliceSizeConstraint = 120000 ,uiMaxNalsize = 120000, will take uiMaxNalsize!
[OpenH264] this = 0x000000000064cd70, Warning:ParamValidation(), AdaptiveQuant(1) is not supported yet for screen content, auto turned off
[OpenH264] this = 0x000000000064cd70, Warning:ParamValidation(), BackgroundDetection(1) is not supported yet for screen content, auto turned off
[OpenH264] this = 0x00000000080c3510, Warning:ParamVal
idationExt(), slice mode = SM_SIZELIMITED_SLICE, uiSliceSizeConstraint = 120000 ,uiMaxNalsize = 120000, will take uiMaxNalsize!
[OpenH264] this = 0x00000000080c3510, Warning:ParamValidation(), AdaptiveQuant(1) is not supported yet for screen content, auto turned off
[OpenH264] this = 0x00000000080c3510, Warning:ParamValidation(), BackgroundDetection(1) is not supported yet for screen content, auto turned off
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

![at-8-min.jpg](at-8-min.jpg)

![end.jpg](end.jpg)

![screen.jpg](screen.jpg)

![window.png](window.png)

https://github.com/zzusec/dingdingremote/actions/runs/53141615939
