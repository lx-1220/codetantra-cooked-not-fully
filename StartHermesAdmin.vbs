' Start the Hermes companion stack elevated (one UAC prompt).
Set sh = CreateObject("WScript.Shell")
sh.Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -File ""D:\hermes\workspace\test2\hermes_stack_admin.ps1""", 0, False
