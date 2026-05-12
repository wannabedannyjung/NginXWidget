param(
    [int]$TargetPid,
    [string]$OutPath
)

Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms

$signature = @"
[StructLayout(LayoutKind.Sequential)]
public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }

[DllImport("user32.dll")]
public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);

[DllImport("user32.dll")]
public static extern bool SetForegroundWindow(IntPtr hWnd);

[DllImport("user32.dll")]
public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
"@

$Win32 = Add-Type -MemberDefinition $signature -Name "Win32Capture" -Namespace "NginxWidgetCap" -PassThru

$proc = Get-Process -Id $TargetPid
$hwnd = $proc.MainWindowHandle
[NginxWidgetCap.Win32Capture]::ShowWindow($hwnd, 5) | Out-Null
[NginxWidgetCap.Win32Capture]::SetForegroundWindow($hwnd) | Out-Null
Start-Sleep -Milliseconds 700

$rect = New-Object NginxWidgetCap.Win32Capture+RECT
[NginxWidgetCap.Win32Capture]::GetWindowRect($hwnd, [ref]$rect) | Out-Null

$width  = $rect.Right - $rect.Left
$height = $rect.Bottom - $rect.Top
Write-Output "Window rect: L=$($rect.Left) T=$($rect.Top) W=$width H=$height"

$bmp = New-Object System.Drawing.Bitmap $width, $height
$gfx = [System.Drawing.Graphics]::FromImage($bmp)
$gfx.CopyFromScreen($rect.Left, $rect.Top, 0, 0, (New-Object System.Drawing.Size $width, $height))
$bmp.Save($OutPath, [System.Drawing.Imaging.ImageFormat]::Png)
$gfx.Dispose()
$bmp.Dispose()
Write-Output "Saved: $OutPath"
