Option Explicit

' --- CONFIG ---
Dim shell: Set shell = CreateObject("WScript.Shell")
Dim fso: Set fso = CreateObject("Scripting.FileSystemObject")

' remaps.ahk sits beside this script, so run it from the dotfiles rather than a copy
Dim ahkExe, ahkScript
ahkExe    = shell.ExpandEnvironmentStrings("%LOCALAPPDATA%\Programs\AutoHotkey\UX\AutoHotkeyUX.exe")
ahkScript = fso.BuildPath(fso.GetParentFolderName(WScript.ScriptFullName), "remaps.ahk")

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
