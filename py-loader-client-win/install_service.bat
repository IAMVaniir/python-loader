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

:: 2. Определяем пути
:: %~dp0 уже содержит слеш в конце, поэтому дополнительный \ не нужен
set NSSM_PATH=%~dp0nssm-2.24\win64\nssm.exe
set APP_PATH=%~dp0py-loader-client.exe
set SERVICE_NAME=PythonLoaderClient
set RESTART_DELAY=30000

:: 3. Проверка существования файлов
if not exist "%NSSM_PATH%" (
    echo [ОШИБКА] Файл nssm.exe не найден по пути: "%NSSM_PATH%"
    pause
    exit /b 1
)
if not exist "%APP_PATH%" (
    echo [ОШИБКА] Файл py-loader-client.exe не найден по пути: "%APP_PATH%"
    pause
    exit /b 1
)

:: 4. Установка сервиса
echo Установка сервиса "%SERVICE_NAME%"...
"%NSSM_PATH%" install "%SERVICE_NAME%" "%APP_PATH%"
if %errorlevel% neq 0 (
    echo [ОШИБКА] Не удалось установить сервис. Проверьте, не существует ли сервис с таким именем.
    pause
    exit /b 1
)

:: 5. Настройка автозапуска
echo Настройка типа запуска: Автоматически...
"%NSSM_PATH%" set "%SERVICE_NAME%" Start SERVICE_AUTO_START
if %errorlevel% neq 0 (
    echo [ОШИБКА] Не удалось настроить тип запуска.
    pause
    exit /b 1
)

:: 6. Настройка перезапуска при сбое
echo Настройка действия при сбое: Перезапуск...
"%NSSM_PATH%" set "%SERVICE_NAME%" AppExit Default Restart
if %errorlevel% neq 0 (
    echo [ОШИБКА] Не удалось настроить действие при сбое.
    pause
    exit /b 1
)

echo Настройка задержки перед перезапуском: %RESTART_DELAY% мс...
"%NSSM_PATH%" set "%SERVICE_NAME%" AppRestartDelay %RESTART_DELAY%
if %errorlevel% neq 0 (
    echo [ОШИБКА] Не удалось настроить задержку перезапуска.
    pause
    exit /b 1
)

:: 7. Запуск сервиса
echo Запуск сервиса...
net start "%SERVICE_NAME%"
if %errorlevel% neq 0 (
    echo [ОШИБКА] Не удалось запустить сервис. Проверьте логи приложения или Windows Event Viewer.
    pause
    exit /b 1
)

echo.
echo [УСПЕХ] Сервис "%SERVICE_NAME%" успешно установлен и запущен.
pause
