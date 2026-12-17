# Pengu for Windows

Download **Windows.exe** from [the latest release](https://github.com/tejasagarwaliitg/Pengu/releases/latest) on Windows 10 or 11 with .NET Framework 4.8. The installer is unsigned. It asks before installing for the current user and adding a Start menu shortcut. No administrator account is needed.

Drag Pengu to move her. Click to restart breathing, switch between standard and Slim timing or show the WA, TLE and Stuck checklists. Ctrl + Alt + Shift + P toggles visibility. Use the tray icon to quit.

This version animates the PNG sprite and uses Windows menus and tooltips. To build locally, run `.\Build.ps1` in PowerShell from the repository root. It compiles both programs and tests extraction and app initialization in a temporary directory.

To remove Pengu, quit from the tray and delete `%LOCALAPPDATA%\Programs\Pengu` and `%APPDATA%\Microsoft\Windows\Start Menu\Programs\Pengu.lnk`.
