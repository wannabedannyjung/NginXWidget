param(
    [int]$TargetPid
)

$signature = @"
[StructLayout(LayoutKind.Sequential)]
public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }

[DllImport("user32.dll")]
public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);

[DllImport("user32.dll")]
public static extern bool SetForegroundWindow(IntPtr hWnd);

[DllImport("user32.dll")]
public static extern bool SetCursorPos(int X, int Y);

[DllImport("user32.dll")]
public static extern void mouse_event(uint dwFlags, uint dx, uint dy, uint dwData, IntPtr dwExtraInfo);
"@

$Win32 = Add-Type -MemberDefinition $signature -Name "Win32Click" -Namespace "NginxWidgetTog" -PassThru

$MOUSEEVENTF_LEFTDOWN = 0x0002
$MOUSEEVENTF_LEFTUP   = 0x0004

$proc = Get-Process -Id $TargetPid
$hwnd = $proc.MainWindowHandle
[NginxWidgetTog.Win32Click]::SetForegroundWindow($hwnd) | Out-Null
Start-Sleep -Milliseconds 300

$rect = New-Object NginxWidgetTog.Win32Click+RECT
[NginxWidgetTog.Win32Click]::GetWindowRect($hwnd, [ref]$rect) | Out-Null

# Caption area: roughly upper-left portion of header (avoid close button on right)
$clickX = $rect.Left + 80
$clickY = $rect.Top + 22

[NginxWidgetTog.Win32Click]::SetCursorPos($clickX, $clickY) | Out-Null
Start-Sleep -Milliseconds 100

# First click
[NginxWidgetTog.Win32Click]::mouse_event($MOUSEEVENTF_LEFTDOWN, 0, 0, 0, [IntPtr]::Zero)
[NginxWidgetTog.Win32Click]::mouse_event($MOUSEEVENTF_LEFTUP,   0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 80
# Second click (within system double-click time ~500ms)
[NginxWidgetTog.Win32Click]::mouse_event($MOUSEEVENTF_LEFTDOWN, 0, 0, 0, [IntPtr]::Zero)
[NginxWidgetTog.Win32Click]::mouse_event($MOUSEEVENTF_LEFTUP,   0, 0, 0, [IntPtr]::Zero)

Write-Output "Double-clicked at ($clickX, $clickY)"
