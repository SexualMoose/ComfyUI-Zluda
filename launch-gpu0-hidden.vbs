' launch-gpu0-hidden.vbs
' Invokes launch-gpu0.bat with no visible cmd window.
' Use this from tray.py / monitor.py / Scheduled Tasks / a double-click
' instead of calling the .bat directly. ComfyUI's logs still land in
' D:\AI\ComfyUI\user\comfyui_8188.log via ComfyUI-Manager's stdout
' interceptor; only the visual cmd window disappears.
Set fso = CreateObject("Scripting.FileSystemObject")
Set ws  = CreateObject("WScript.Shell")
Dim dir : dir = fso.GetParentFolderName(WScript.ScriptFullName)
ws.CurrentDirectory = dir
ws.Run """" & dir & "\launch-gpu0.bat""", 0, False
' second arg: 0 = SW_HIDE  (the entire cmd+zluda+python tree starts hidden)
' third arg : False = do not wait for exit
