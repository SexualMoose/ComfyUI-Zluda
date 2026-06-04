' launch-gpu3-hidden.vbs
' Invokes launch-gpu3.bat with no visible cmd window.
' Pre-staged for the WX 2100 slot; will no-op until launch-gpu3.bat exists.
Set fso = CreateObject("Scripting.FileSystemObject")
Set ws  = CreateObject("WScript.Shell")
Dim dir : dir = fso.GetParentFolderName(WScript.ScriptFullName)
ws.CurrentDirectory = dir
ws.Run """" & dir & "\launch-gpu3.bat""", 0, False
