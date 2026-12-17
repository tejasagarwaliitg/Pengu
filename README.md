# Pengu

![Pengu](Pengu.png)

A macOS companion for competitive programming practice. Drag Pengu anywhere and click to restart the inhale and open the menu. Choose **WA**, **TLE** or **Stuck** for a three-step checklist that stays visible for 20 seconds.

## Run on Apple silicon

Download [Pengu.zip](Pengu.zip) for five seconds in and five seconds out, or [Pengu-Slim.zip](Pengu-Slim.zip) for six seconds in and seven seconds out. Unzip and open Pengu.app. Run one version at a time.

Press **Control + Option + Command + P** to hide Pengu or start a silent five-minute warm-up. Timed encouragement is off by default. Pengu works offline and does not monitor submissions or screen activity.

## Build from source

With Xcode Command Line Tools installed, run `sh build.sh` for the standard version or `sh build.sh Slim.swift` for the slower rhythm. Then run `open Pengu.app`.

The builds are locally signed. If macOS blocks a downloaded app, build it from source.

## Run on Windows 10 or 11

Download [Windows.exe](https://github.com/tejasagarwaliitg/Pengu/releases/download/windows-v1/Windows.exe) to install Pengu for your account. The installer is unsigned and requires .NET Framework 4.8. Press **Ctrl + Alt + Shift + P** to show or hide Pengu. Switch between standard and Slim breathing in the menu.

See the [Windows guide](Windows.md) for build and removal instructions.
