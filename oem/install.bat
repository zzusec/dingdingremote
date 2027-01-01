@echo off
rem Runs at the end of the Windows installation. The test follows after a restart.
echo Windows is installed>\\host.lan\Data\result.txt
rem A missing function or a crash ends the program instead of waiting for a click.
reg add "HKLM\SYSTEM\CurrentControlSet\Control\Windows" /v ErrorMode /t REG_DWORD /d 2 /f
reg add "HKCU\Software\Microsoft\Windows\Windows Error Reporting" /v DontShowUI /t REG_DWORD /d 1 /f
reg add "HKLM\SOFTWARE\Microsoft\Windows\Windows Error Reporting" /v DontShowUI /t REG_DWORD /d 1 /f
net start wuauserv
start /wait wusa.exe C:\OEM\runtime.msu /quiet /norestart
rem The redirection goes first: "0>>" at the end would redirect handle 0.
>>\\host.lan\Data\result.txt echo runtime update: %errorlevel%
rem Not RunOnce: this first logon may already take that entry, and the restart would end the test.
reg add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" /v DDRemoteTest /t REG_SZ /d "powershell.exe -NoProfile -ExecutionPolicy Bypass -File C:\OEM\test.ps1" /f
shutdown /r /t 5
