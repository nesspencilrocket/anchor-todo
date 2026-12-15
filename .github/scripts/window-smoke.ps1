$ErrorActionPreference = 'Stop'
$exe = (Resolve-Path 'target/x86_64-pc-windows-msvc/release/AnchorTodo.exe').Path

Add-Type @'
using System;
using System.Runtime.InteropServices;

public static class AnchorWindowApi
{
    [StructLayout(LayoutKind.Sequential)]
    public struct Rect { public int Left, Top, Right, Bottom; }

    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool GetWindowRect(IntPtr window, out Rect bounds);

    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool SystemParametersInfoW(uint action, uint parameter, out Rect area, uint flags);

    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool SetWindowPos(IntPtr window, IntPtr insertAfter, int x, int y, int width, int height, uint flags);

    [DllImport("user32.dll", SetLastError = true)]
    public static extern IntPtr SendMessageTimeoutW(
        IntPtr window, uint message, IntPtr wparam, IntPtr lparam,
        uint flags, uint timeout, out UIntPtr result);
}
'@

function Wait-WindowAnchor([IntPtr] $Window) {
    $clock = [Diagnostics.Stopwatch]::StartNew()
    do {
        $area = [AnchorWindowApi+Rect]::new()
        $bounds = [AnchorWindowApi+Rect]::new()
        if (![AnchorWindowApi]::SystemParametersInfoW(0x30, 0, [ref] $area, 0)) {
            throw 'Could not read the primary work area.'
        }
        if (![AnchorWindowApi]::GetWindowRect($Window, [ref] $bounds)) {
            throw 'Could not read the app window bounds.'
        }
        $expectedX = [math]::Max($area.Left, $area.Right - ($bounds.Right - $bounds.Left) - 16)
        $expectedY = [math]::Max($area.Top, $area.Bottom - ($bounds.Bottom - $bounds.Top) - 16)
        if ($bounds.Left -eq $expectedX -and $bounds.Top -eq $expectedY) { return }
        Start-Sleep -Milliseconds 20
    } until ($clock.Elapsed.TotalSeconds -ge 5)
    throw "Wrong anchor. Expected ($expectedX, $expectedY), got ($($bounds.Left), $($bounds.Top))."
}

foreach ($cycle in 1..2) {
    $process = [Diagnostics.Process]::Start($exe)
    try {
        $clock = [Diagnostics.Stopwatch]::StartNew()
        do {
            $process.Refresh()
            if ($process.HasExited) { throw 'The app exited before opening its window.' }
            $ready = $process.MainWindowHandle -ne [IntPtr]::Zero
            if (!$ready) { Start-Sleep -Milliseconds 20 }
        } until ($ready -or $clock.Elapsed.TotalSeconds -ge 10)
        if (!$ready) { throw 'The app did not open a window.' }
        if ($process.MainWindowTitle -ne 'AnchorTodo') { throw 'Unexpected window title.' }

        $window = $process.MainWindowHandle
        Wait-WindowAnchor $window
        Write-Output "Initial bottom-right anchor cycle $cycle passed."
        # Move only this test window, then notify it to re-read the unchanged work area.
        foreach ($message in @(0x1A, 0x7E, 0x232)) {
            if (![AnchorWindowApi]::SetWindowPos($window, [IntPtr]::Zero, 0, 0, 0, 0, 0x15)) {
                throw 'Could not move the test window.'
            }
            $reply = [UIntPtr]::Zero
            $sent = [AnchorWindowApi]::SendMessageTimeoutW(
                $window, $message, [IntPtr]::Zero, [IntPtr]::Zero, 2, 2000, [ref] $reply
            )
            if ($sent -eq [IntPtr]::Zero) {
                throw 'Could not notify the test window.'
            }
            Wait-WindowAnchor $window
            Write-Output "Re-anchor message $message cycle $cycle passed."
        }
        $process.Refresh()
        if (!$process.Responding) { throw 'The window is not responding.' }
        if (!$process.CloseMainWindow()) { throw 'The close request failed.' }
        if (!$process.WaitForExit(5000)) { throw 'The app did not exit after closing its window.' }
        if ($process.ExitCode -ne 0) { throw "Unexpected exit code $($process.ExitCode)." }
        Write-Output "Startup and shutdown cycle $cycle passed."
    } finally {
        if (!$process.HasExited) {
            $process.Kill()
            $process.WaitForExit()
        }
        $process.Dispose()
    }
}
