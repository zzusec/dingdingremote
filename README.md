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
FAIL  the test itself: Parameter set cannot be resolved using the specified named parameters. 
At C:\OEM\test.ps1:69 char:24
+ $server = Start-Process <<<<  "$app\rc-host.exe" '--bind 127.0.0.1:9001 --h264' -PassThru -WindowStyle Hidden -RedirectStandardOutput C:\OEM\host.log -RedirectStandardError C:\OEM\host-error.log
FAIL  remote control on this computer, 30 frames  (1) [2m2027-01-01T20:56:00.118164Z[0m [32m INFO[0m [2mrc_viewer[0m[2m:[0m connecting to 127.0.0.1:9001
Error: No connection could be made because the target machine actively refused it. (os error 10061)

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

https://github.com/zzusec/dingdingremote/actions/runs/53140203106
