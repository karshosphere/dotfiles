Option Explicit

' --- CONFIG ---
Dim ahkExe, ahkScript
ahkExe    = "C:\Users\karanjan\AppData\Local\Programs\AutoHotkey\UX\AutoHotkeyUX.exe"
ahkScript = "\\wsl.localhost\Debian\home\karsh\.config\dotfiles\AutoHotKey\remaps.ahk"

Dim shell: Set shell = CreateObject("WScript.Shell")

' --- Detect if remaps.ahk is running ---
Dim isRunning: isRunning = False
Dim svc: Set svc = GetObject("winmgmts:").ExecQuery( _
    "Select * from Win32_Process Where Name = 'AutoHotkeyUX.exe'")
Dim p

Function IsRemaps(proc)
    IsRemaps = False
    If Not IsNull(proc.CommandLine) Then
        IsRemaps = InStr(1, proc.CommandLine, "remaps.ahk", vbTextCompare) > 0
    End If
End Function

For Each p In svc
    If IsRemaps(p) Then
        isRunning = True
        Exit For
    End If
Next

' --- Toggle ---
If Not isRunning Then
    ' Turn ON
    shell.Run """" & ahkExe & """ """ & ahkScript & """", 0, False   ' 0 = hidden, no window
Else
    ' Turn OFF
    For Each p In svc
        If IsRemaps(p) Then
            On Error Resume Next
            p.Terminate()
            On Error GoTo 0
        End If
    Next
End If
