# Runs inside Windows 7. PowerShell 2.0.
# Started at the first logon already, it is ended here by the restart. See install.bat.
Start-Sleep 30
if (Test-Path C:\OEM\started.txt) { exit }
Set-Content C:\OEM\started.txt 'started'
trap { Say "FAIL  the test itself: $_ $($_.InvocationInfo.PositionMessage)"; continue }
$share = '\\host.lan\Data'
$log = 'C:\OEM\result.txt'
$app = Join-Path $env:LOCALAPPDATA 'Programs\DDRemote'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing

function Say($text) {
  Add-Content $log $text -Encoding UTF8
  Copy-Item $log "$share\result.txt" -Force -ErrorAction SilentlyContinue
}
function Check($name, $ok, $detail) {
  if ($ok) { Say "ok    $name" } else { Say "FAIL  $name  $detail" }
}
# Exit code and output of a program. It is ended after the given time.
function Run($exe, $arguments, $seconds) {
  $out = [IO.Path]::GetTempFileName()
  $info = New-Object Diagnostics.ProcessStartInfo "$env:SystemRoot\System32\cmd.exe", "/d /s /c `"`"$exe`" $arguments > `"$out`" 2>&1`""
  $info.UseShellExecute = $false
  $info.CreateNoWindow = $true
  $process = [Diagnostics.Process]::Start($info)
  $code = 'timeout'
  if ($process.WaitForExit($seconds * 1000)) { $code = $process.ExitCode } else { taskkill /F /T /PID $process.Id | Out-Null }
  @{ Code = $code; Text = [IO.File]::ReadAllText($out) }
}
function Tail($result) {
  $text = $result.Text.Trim()
  if ($text.Length -gt 1500) { $text = $text.Substring($text.Length - 1500) }
  "($($result.Code)) $text"
}
function Shot($name) {
  $area = [Windows.Forms.Screen]::PrimaryScreen.Bounds
  $picture = New-Object Drawing.Bitmap $area.Width, $area.Height
  [Drawing.Graphics]::FromImage($picture).CopyFromScreen($area.Location, [Drawing.Point]::Empty, $area.Size)
  $picture.Save("C:\OEM\$name.png", [Drawing.Imaging.ImageFormat]::Png)
  Copy-Item "C:\OEM\$name.png" $share -Force
}

for ($i = 0; $i -lt 60 -and -not (Test-Path $share); $i++) { Start-Sleep 2 }
$os = Get-WmiObject Win32_OperatingSystem
Say "$($os.Caption) $($os.CSDVersion) $($os.Version) $($os.OSArchitecture)"
Check 'C runtime update' (Test-Path "$env:SystemRoot\System32\ucrtbase.dll")

# wait.sh cuts the connection: the app must not register test devices with the real service.
$reached = $false
try { (New-Object Net.Sockets.TcpClient).Connect('1.1.1.1', 443); $reached = $true } catch {}
Check 'internet is blocked' (-not $reached)
if ($reached) { Set-Content "$share\done.txt" 'done'; exit }

$setup = Run 'C:\OEM\setup.exe' '/S' 300
Check 'installer' ($setup.Code -eq 0 -and (Test-Path "$app\DDRemote.exe")) (Tail $setup)
Get-Process DDRemote, rc-host, rc-viewer, rc-daemon -ErrorAction SilentlyContinue | Stop-Process -Force

foreach ($name in 'rc-host', 'rc-viewer', 'rc-daemon') {
  $help = Run "$app\$name.exe" '--help' 60
  Check "$name starts" ($help.Code -eq 0) (Tail $help)
}
$hardware = Run "$app\rc-host.exe" '--show-hardware' 60
if ($hardware.Text -match 'unexpected argument') { Say 'skip  hardware details: not in this version' } else {
  Check 'hardware details' ($hardware.Code -eq 0 -and $hardware.Text -match '"system"' -and $hardware.Text -match '"cpu"') (Tail $hardware)
  Say $hardware.Text.Trim()
}

$code = @"
using System; using System.Runtime.InteropServices;
public class G {
 [DllImport("gdi32.dll")] public static extern IntPtr CreateCompatibleDC(IntPtr h);
 [DllImport("gdi32.dll")] public static extern IntPtr CreateBitmap(int w,int h,uint p,uint b,IntPtr d);
 [DllImport("gdi32.dll")] public static extern IntPtr SelectObject(IntPtr h,IntPtr o);
 [DllImport("gdi32.dll")] public static extern bool DeleteDC(IntPtr h);
 [DllImport("gdi32.dll")] public static extern bool DeleteObject(IntPtr h);
 [DllImport("gdi32.dll")] public static extern int SetStretchBltMode(IntPtr h,int m);
 [DllImport("gdi32.dll")] public static extern int StretchDIBits(IntPtr h,int x,int y,int w,int hh,int sx,int sy,int sw,int sh,byte[] b,int[] i,uint u,uint r);
 public static int T(int sw,int sh,int dw,int dh){
  IntPtr dc=CreateCompatibleDC(IntPtr.Zero); IntPtr bm=CreateBitmap(1400,1000,1,32,IntPtr.Zero); SelectObject(dc,bm); SetStretchBltMode(dc,3);
  int[] bi={40,sw,-sh,1|(32<<16),0,sw*sh*4,0,0,0,0,0};
  int r=StretchDIBits(dc,0,0,dw,dh,0,0,sw,sh,new byte[sw*sh*4],bi,0,0x00CC0020); DeleteDC(dc); DeleteObject(bm); return r; }
}
"@
Add-Type -TypeDefinition $code
Say ("same size 1280x768            -> " + [G]::T(1280,768,1280,768))
Say ("shrunk 1280x768 to 985x591    -> " + [G]::T(1280,768,985,591))
Say ("enlarged 640x400 to 1280x800  -> " + [G]::T(640,400,1280,800))

# The real screen, captured, encoded, sent and shown on this computer.
$server = Start-Process "$app\rc-host.exe" '--bind 127.0.0.1:9001 --h264' -PassThru -NoNewWindow -RedirectStandardOutput C:\OEM\host.log -RedirectStandardError C:\OEM\host-error.log
Start-Sleep 5
Check 'rc-host keeps running' ($server -and -not $server.HasExited)
# Something has to move, or there are no new pictures to count.
$moving = Start-Process "$env:SystemRoot\System32\cmd.exe" '/c for /l %i in (1,1,100000) do @(echo %i %random% %random% & ping -n 1 127.0.0.1 >nul)' -PassThru
$viewer = Run "$app\rc-viewer.exe" '127.0.0.1:9001 --max-frames 30 --timeout 60 --input false --clipboard false --files false' 120
Check 'remote control on this computer, 30 frames' ($viewer.Code -eq 0) (Tail $viewer)
if ($viewer.Code -ne 0) { Say ((Get-Content C:\OEM\host.log, C:\OEM\host-error.log -ErrorAction SilentlyContinue | Select-Object -Last 25) -join "`r`n") }
$server | Stop-Process -Force -ErrorAction SilentlyContinue
if ($moving) { taskkill /F /T /PID $moving.Id 2>&1 | Out-Null }
Set-Content "$share\viewer.txt" $viewer.Text

$state = "$env:USERPROFILE\.remotecraft"
$null = New-Item $state -ItemType Directory -Force
foreach ($step in @('service: install', "--install-service `"$state`""), @('service: runs', '--check-service'), @('service: remove', '--uninstall-service')) {
  $result = Run "$app\rc-host.exe" $step[1] 120
  Check $step[0] ($result.Code -eq 0) (Tail $result)
}

$null = Start-Process "$app\DDRemote.exe" -WorkingDirectory $app
$window = $null
for ($i = 0; $i -lt 45 -and -not $window; $i++) {
  Start-Sleep 2
  $window = Get-Process DDRemote -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
}
Check 'main window opens' ([bool]$window)
Start-Sleep 15
Check 'main window stays open' ([bool](Get-Process DDRemote -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }))
Shot 'window'
Get-ChildItem $state -Filter 'gui-error*' -ErrorAction SilentlyContinue | ForEach-Object {
  Say "note  $($_.Name): $((Get-Content $_.FullName | Select-Object -Last 3) -join ' ')"
}
Get-Process DDRemote, rc-host, rc-viewer, rc-daemon -ErrorAction SilentlyContinue | Stop-Process -Force

$remove = Get-ChildItem $app -Filter '*ninst*.exe' | Select-Object -First 1
$null = Run $remove.FullName '/S' 120
for ($i = 0; $i -lt 30 -and (Test-Path "$app\DDRemote.exe"); $i++) { Start-Sleep 1 }
Check 'uninstaller' (-not (Test-Path "$app\DDRemote.exe"))
Set-Content "$share\done.txt" 'done'
