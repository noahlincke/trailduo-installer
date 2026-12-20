$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$resources = Get-ChildItem TrailDuo -File | ForEach-Object { "/resource:$($_.FullName),$($_.Name)" }
& "$env:windir\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /target:winexe /out:TrailDuo-Setup.exe /r:System.IO.Compression.FileSystem.dll /resource:packages.txt @resources Setup.cs
if ($LASTEXITCODE) { throw 'Build failed' }
