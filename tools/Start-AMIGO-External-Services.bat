@echo off
setlocal
title AMIGO External Services
set "ALGOMIND_ROOT=C:\Users\USER\Desktop\ALGOMIND\"
set "PYTHON=C:\Users\USER\AppData\Local\Programs\Python\Python312\python.exe"
set "MT5_FILES=C:\Users\USER\AppData\Roaming\MetaQuotes\Terminal\D0E8209F77C8CF37AD8BF550E51FF075\MQL5\Files"
if not exist "%PYTHON%" echo Python 3.12 was not found.& exit /b 1
if not exist "%MT5_FILES%" echo MT5 Files folder was not found.& exit /b 1
"%PYTHON%" -B "%ALGOMIND_ROOT%Python\launch_external_services.py" --files "%MT5_FILES%"
pause
