' launch-gpu1-hidden.vbs
' Invokes launch-gpu1.bat with no visible cmd window.
' See launch-gpu0-hidden.vbs header for the rationale.
Set fso = CreateObject("Scripting.FileSystemObject")
Set ws  = CreateObject("WScript.Shell")
Dim dir : dir = fso.GetParentFolderName(WScript.ScriptFullName)
ws.CurrentDirectory = dir
ws.Run """" & dir & "\launch-gpu1.bat""", 0, False
