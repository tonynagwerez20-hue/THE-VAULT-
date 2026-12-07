@echo off
setlocal
cd /d "C:\Users\USER\Desktop\ALGOMIND"
if exist ".venv\Scripts\python.exe" (
  ".venv\Scripts\python.exe" -B "Python\launch_external_services.py" %*
  goto finished
)
py -3 -B "Python\launch_external_services.py" %*
:finished
pause
