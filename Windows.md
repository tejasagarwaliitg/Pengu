# Pengu for Windows

Download **Windows.exe** from [the latest release](https://github.com/tejasagarwaliitg/Pengu/releases/latest) on Windows 10 or 11 with .NET Framework 4.8. The installer is unsigned. It asks before installing for the current user and adding a Start menu shortcut. No administrator account is needed.

Drag Pengu to move her. Click to restart breathing, choose Standard (5s in / 5s out) or Slow (6s in / 7s out) in Breathing Pattern or show the WA, TLE and Stuck checklists. Ctrl + Alt + Shift + P toggles visibility. Use the tray icon to quit.

Start Practice or Start Contest from the menu, then click the green play button to start a problem timer. Practice supports pause/resume; accepting a problem in Contest starts the next timer. Timed encouragement defaults to on during a session. Use Select Time to change the interval.

This version animates the PNG sprite and uses Windows menus and tooltips. To build locally, run `.\Build.ps1` in PowerShell from the repository root. It compiles both programs and tests extraction and app initialization in a temporary directory.

To remove Pengu, quit from the tray and delete `%LOCALAPPDATA%\Programs\Pengu` and `%APPDATA%\Microsoft\Windows\Start Menu\Programs\Pengu.lnk`.

End Practice or End Contest stops the session and removes timer/verdict controls without hiding Pengu. Use Hide and stop or the hotkey to hide her.
