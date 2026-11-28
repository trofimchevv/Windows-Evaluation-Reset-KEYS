@echo off
chcp 65001 >nul
cd /d "%~dp0"
title Проверка системы (Центр управления)

:: Авто-запрос прав администратора
>nul 2>&1 net session
if %errorlevel% neq 0 (
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

echo =======================================================
echo  СТАТУС ЛИЦЕНЗИИ WINDOWS
echo =======================================================
cscript //nologo %windir%\system32\slmgr.vbs /dlv | findstr /I "Timebased activation expiration:"
echo.

echo =======================================================
echo  АВТОЗАПУСК (ПЛАНИРОВЩИК)
echo =======================================================
schtasks /query /tn "AutoResetEval_Final" >nul 2>&1
if %errorLevel% equ 0 (
    echo [OK] Задача "AutoResetEval_Final" создана.
    powershell -NoProfile -Command "$t = (schtasks /query /tn 'AutoResetEval_Final' /v /fo csv | ConvertFrom-Csv); Write-Host 'Последний запуск по расписанию:' $t.'Last Run Time'"
) else (
    echo [ОШИБКА] Задача в Планировщике НЕ найдена! Запустите Setup_TSforge.bat
)

echo.
echo =======================================================
echo  РЕЗУЛЬТАТ РАБОТЫ СКРИПТА
echo =======================================================
if exist "TSforge_Log.txt" (
    powershell -NoProfile -Command "$log = Get-Content 'TSforge_Log.txt' -Encoding UTF8; $tail = $log | Select-Object -Last 20; $lastDate = $log | Select-String 'Запуск:' | Select-Object -Last 1; if($lastDate){Write-Host 'Время последней записи:' $lastDate.Line.Trim()}; if($tail -match 'Injected!' -and $tail -match 'Successfully reset'){ Write-Host 'ВЕРДИКТ: Всё работает отлично! (Сброс и удаление надписи прошли успешно)' -ForegroundColor Green } else { Write-Host 'ВЕРДИКТ: Есть ошибки или нет подтверждения успеха. Проверьте лог.' -ForegroundColor Red }"
) else (
    echo [ОШИБКА] Файл лога TSforge_Log.txt не найден!
)

echo.
echo =======================================================
echo Нажмите любую клавишу для выхода.
pause >nul