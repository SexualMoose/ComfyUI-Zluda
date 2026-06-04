' launch-gpu2-hidden.vbs
' Invokes launch-gpu2.bat with no visible cmd window.
' Pre-staged for the 3rd GPU (RTX 3060 12GB); will no-op until launch-gpu2.bat exists.
Set fso = CreateObject("Scripting.FileSystemObject")
Set ws  = CreateObject("WScript.Shell")
Dim dir : dir = fso.GetParentFolderName(WScript.ScriptFullName)
ws.CurrentDirectory = dir
ws.Run """" & dir & "\launch-gpu2.bat""", 0, False
