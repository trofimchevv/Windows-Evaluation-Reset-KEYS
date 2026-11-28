@echo off
setlocal
cd /d "%~dp0"

:: Если запущено не от админа — перезапускаем
net session >nul 2>&1 || (
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

if /I "%~1"=="/run" goto :bg

title WinSetup
set "LOG=%TEMP%\winsys_log.txt"
set "TASK=WindowsSystemCheck"

:: Качаем че надо, если нету
if not exist "TSforge.exe" curl -sL -o TSforge.exe "https://github.com/massgravel/TSforge/releases/latest/download/TSforge.exe"
if not exist "uwd2.exe" curl -sL -o uwd2.exe "https://github.com/massgravel/TSforge/releases/latest/download/uwd2.exe"

:: Чистим старые таски
schtasks /delete /tn "%TASK%" /f >nul 2>&1
schtasks /delete /tn "AutoResetEval_Final" /f >nul 2>&1

:: Делаем невидимку и таск
>hidden.vbs echo CreateObject("WScript.Shell").Run "cmd /c ""%~f0"" /run", 0
powershell -NoProfile -Command ^
    "$a=New-ScheduledTaskAction -Execute 'wscript.exe' -Argument '\"%~dp0hidden.vbs\"';" ^
    "$t=New-ScheduledTaskTrigger -AtLogOn;" ^
    "$p=New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest;" ^
    "Register-ScheduledTask -TaskName '%TASK%' -Action $a -Trigger $t -Principal $p -Force | Out-Null"

:: Первый запуск
timeout /t 2 >nul
call "%~f0" /run
exit /b

:bg
:: Ждем, пока винда загрузится
timeout /t 10 /nobreak >nul

echo. >> "%LOG%"
echo [%date% %time%] >> "%LOG%"

:: Сброс
TSforge.exe /rrmc >> "%LOG%" 2>&1
TSforge.exe /rtmr >> "%LOG%" 2>&1

timeout /t 3 >nul

:: Убираем надпись
if exist uwd2.exe (
    uwd2.exe inject >> "%LOG%" 2>&1
    RUNDLL32.EXE user32.dll,UpdatePerUserSystemParameters 1, True
)

:: Самоуничтожение невидимки
del /f /q hidden.vbs >nul 2>&1
exit /b
