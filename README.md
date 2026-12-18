# Pengu

![Pengu](Pengu.png)

A lightweight offline companion for competitive programming practice. Start a Practice or Contest session to time each problem, record verdicts, and track attempts. Pengu does not monitor your screen, keyboard or Codeforces submissions.

## macOS (Apple silicon)

Download [Pengu.zip](Pengu.zip), unzip it and open Pengu.app. Both breathing rhythms now live in one app. Previous Pengu-Slim users can choose Slow from the Breathing Pattern submenu.

Press **Control + Option + Command + P** to hide Pengu or start a silent five-minute warm-up. Click or right-click Pengu to open the menu, or drag her to move her.

## Controls

The menu is divided into four groups:
- **Session actions:** Start Practice, Start Contest, End Session, Restart Timer, Stuck, Switch Problem, and verdict controls. The green play button starts a question. Practice supports pause/resume; in Contest, AC automatically starts the next problem.
- **Session Summary:** inspect elapsed times and attempts, or resume unfinished problems.
- **Breathing Pattern:** Standard (5 seconds in / 5 seconds out) or Slow (6 seconds in / 7 seconds out), with no holds.
- **Encouragement and settings:** timed encouragement is on by default during sessions. Use Focus to mute it, Select Time to choose an interval, and Timer Visibility for Always on, Appear on hover, or Hidden. Optional problem reminders appear at elapsed milestones. End Practice or End Contest removes the timer and verdict controls, but leaves Pengu visible. Hide and stop or the keyboard shortcut hides her separately.

WA, TLE and Stuck offer three-step checklists. Selecting a menu action restarts the inhale.

## Build from source

With Xcode Command Line Tools installed, run `sh build.sh`, then `open Pengu.app`.
The macOS builds are locally signed. If macOS blocks the downloaded app, build it from source.

## Windows 10 or 11

See [Windows.md](Windows.md) for building the current Windows source and installing it. The installer is unsigned and requires .NET Framework 4.8. Press **Ctrl + Alt + Shift + P** to toggle Pengu.

The [release page](https://github.com/tejasagarwaliitg/Pengu/releases) contains Windows installer downloads; older releases predate the unified menu.
