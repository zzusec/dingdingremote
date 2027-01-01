@echo off
rem Starts the test after the restart and keeps what PowerShell itself has to say.
set log=\\host.lan\Data\steps.txt
for /l %%i in (1,1,60) do if not exist \\host.lan\Data\result.txt ping -n 3 127.0.0.1 >nul
>>%log% echo logon %date% %time% %username%
powershell.exe -NoProfile -ExecutionPolicy Bypass -File C:\OEM\test.ps1 >C:\OEM\console.txt 2>&1 <nul
>>%log% echo test ended %time% code %errorlevel%
type C:\OEM\console.txt >>%log%
