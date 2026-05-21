@chcp 65001 >nul
@echo off
setlocal

:: 1. Автоматический запрос прав администратора
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [!] Запрос прав администратора...
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

:: 2. Пути и имя сервиса
set NSSM_PATH=%~dp0nssm-2.24\win64\nssm.exe
set SERVICE_NAME=PythonLoaderClient

:: 3. Проверка наличия NSSM
if not exist "%NSSM_PATH%" (
    echo [ОШИБКА] Файл nssm.exe не найден по пути: "%NSSM_PATH%"
    pause
    exit /b 1
)

:: 4. Проверка существования сервиса в системе
:: sc query возвращает код ошибки, если сервис не найден
sc query "%SERVICE_NAME%" >nul 2>&1
if %errorlevel% neq 0 (
    echo [ИНФО] Сервис "%SERVICE_NAME%" не найден в системе. Удаление не требуется.
    pause
    exit /b 0
)

:: 5. Попытка остановить сервис (если он запущен)
echo Остановка сервиса "%SERVICE_NAME%"...
net stop "%SERVICE_NAME%" >nul 2>&1
:: Игнорируем ошибку 1062 (сервис уже остановлен), так как это не мешает удалению
if %errorlevel% neq 0 (
    echo [ПРЕДУПРЕЖДЕНИЕ] Сервис уже остановлен или не отвечает. Продолжаем удаление...
)

:: 6. Удаление сервиса
echo Удаление сервиса "%SERVICE_NAME%"...
"%NSSM_PATH%" remove "%SERVICE_NAME%" confirm
if %errorlevel% neq 0 (
    echo [ОШИБКА] Не удалось удалить сервис через NSSM. Проверьте, не заблокирован ли он другим процессом.
    pause
    exit /b 1
)

echo.
echo [УСПЕХ] Сервис "%SERVICE_NAME%" успешно удален.
pause