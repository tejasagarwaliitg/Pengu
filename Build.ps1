$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$csc = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
& $csc /nologo /target:winexe /resource:Pengu.png,Pengu.png /out:Pengu.exe Pengu.cs
if ($LASTEXITCODE) { throw 'Pengu compilation failed' }
& $csc /nologo /target:winexe /resource:Pengu.exe,Pengu.exe /out:Windows.exe Setup.cs
if ($LASTEXITCODE) { throw 'Installer compilation failed' }
$test = Start-Process .\Windows.exe -ArgumentList '--test' -Wait -PassThru
if ($test.ExitCode) { throw 'Installer smoke test failed' }
Get-FileHash Windows.exe
