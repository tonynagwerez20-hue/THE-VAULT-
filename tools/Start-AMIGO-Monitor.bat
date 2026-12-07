@echo off
set "MONITOR=C:\Users\USER\Desktop\ALGOMIND\tools\Monitor-AMIGO.ps1"
start "AMIGO Live Monitor" powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%MONITOR%"
