@echo off
chcp 65001 >nul
cd /d "%~dp0"
title Настройка системы

:: Если скрипт запущен в фоне
if /I "%~1"=="/run" goto :BACKGROUND_WORK

:: ==========================================
:: РЕЖИМ УСТАНОВКИ (Запускаем ОДИН раз от админа)
:: ==========================================
net session >nul 2>&1
if %errorLevel% neq 0 (
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b 1
)

echo =======================================================
echo  ПОДГОТОВКА ФАЙЛОВ
echo =======================================================
:: Скачиваем файлы, если их нет (через PowerShell, скрыто)
if not exist "%~dp0TSforge.exe" (
    echo Скачивание TSforge.exe...
    powershell -NoProfile -Command "Invoke-WebRequest -Uri 'https://github.com/massgravel/TSforge/releases/latest/download/TSforge.exe' -OutFile '%~dp0TSforge.exe'"
)
if not exist "%~dp0uwd2.exe" (
    echo Скачивание uwd2.exe...
    powershell -NoProfile -Command "Invoke-WebRequest -Uri 'https://github.com/massgravel/TSforge/releases/latest/download/uwd2.exe' -OutFile '%~dp0uwd2.exe'"
)
:: Если из-за блокировок GitHub файлы не скачались, выводим ошибку
if not exist "%~dp0TSforge.exe" (
    echo [ОШИБКА] Не удалось скачать TSforge.exe. Проверьте интернет или VPN.
    pause
    exit /b 1
)

echo Очистка старых задач из Планировщика...
schtasks /delete /tn "AutoResetEval" /f >nul 2>&1
schtasks /delete /tn "AutoResetEval_All" /f >nul 2>&1
schtasks /delete /tn "WinEvalAutoReset" /f >nul 2>&1
schtasks /delete /tn "AutoResetEval_Final" /f >nul 2>&1
schtasks /delete /tn "WindowsSystemCheck" /f >nul 2>&1

echo Создание скрипта-невидимки...
> "%~dp0hidden.vbs" echo Set WshShell = CreateObject("WScript.Shell")
>> "%~dp0hidden.vbs" echo WshShell.Run "cmd /c """"%~dp0%~nx0"""" /run", 0, False

echo Создание задачи в Планировщике...
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "$Action = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument '\"%~dp0hidden.vbs\"' -WorkingDirectory '%~dp0';" ^
    "$Trigger = New-ScheduledTaskTrigger -AtLogOn;" ^
    "$Principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest;" ^
    "Register-ScheduledTask -TaskName 'WindowsSystemCheck' -Action $Action -Trigger $Trigger -Principal $Principal -Force | Out-Null"

echo Выполнение первого сброса...
timeout /t 2 >nul
call "%~dp0%~nx0" /run

echo.
echo ГОТОВО. Окно закроется само.
timeout /t 2 >nul
exit /b 0

:: ==========================================
:: ФОНОВЫЙ РЕЖИМ
:: ==========================================
:BACKGROUND_WORK
cd /d "%~dp0"

:: Ждем 10 секунд после входа в систему
timeout /t 10 /nobreak >nul

:: Логи пишем в скрытую папку %TEMP%
set "LOG_FILE=%TEMP%\winsys_log.txt"

echo ======================================== >> "%LOG_FILE%"
echo Запуск: %date% %time% >> "%LOG_FILE%"

:: Сброс таймера
if exist "%~dp0TSforge.exe" (
    "%~dp0TSforge.exe" /rrmc >> "%LOG_FILE%" 2>&1
    "%~dp0TSforge.exe" /rtmr >> "%LOG_FILE%" 2>&1
)

:: Пауза перед инжектом
timeout /t 3 /nobreak >nul

:: Удаление надписи
if exist "%~dp0uwd2.exe" (
    echo [3] Удаление надписи: >> "%LOG_FILE%"
    "%~dp0uwd2.exe" inject >> "%LOG_FILE%" 2>&1
    RUNDLL32.EXE user32.dll,UpdatePerUserSystemParameters 1, True
)

exit /b 0