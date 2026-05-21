import asyncio
import io
from configparser import ConfigParser
from pathlib import Path

import aiofiles
import aiofiles.os

CONFIG_PATH = Path("config.ini")

async def load_settings() -> ConfigParser:
    """Загружает настройки из конфигурационного файла, создавая его с дефолтными значениями при отсутствии, и возвращает объект ConfigParser с этими настройками."""
    settings = ConfigParser()

    if await aiofiles.os.path.exists(str(CONFIG_PATH)):
        async with aiofiles.open(CONFIG_PATH, "r", encoding="utf-8") as ini_file:
            content = await ini_file.read()
        settings.read_string(content)
    else:
        settings["DEFAULT"] = {
            "folder_to_scan": "./example_folder",
            "logs_dir": "./logs",
            "white_list_mode": "disable",
            "white_list_clients": "",
            "retention_days": "30",
        }

        buffer = io.StringIO()
        settings.write(buffer)

        async with aiofiles.open(CONFIG_PATH, "w", encoding="utf-8") as ini_file:
            await ini_file.write(buffer.getvalue())

    return settings

async def config_validator():
    """Проверяет корректность значений в конфигурационном файле и выбрасывает исключения при обнаружении ошибок."""
    settings = await load_settings()

    for key, raw_value in settings["DEFAULT"].items():
        # Валидация режима белого списка
        if key == "white_list_mode":
            if raw_value.lower() not in ("enable", "disable"):
                raise ValueError("Неверное значение для white_list_mode! Допустимые значения: 'enable' или 'disable' (регистр не важен)")

        # Валидация списка клиентов в белом списке
        elif key == "white_list_clients":
            if settings["DEFAULT"]["white_list_mode"].lower() == "enable":
                if not raw_value.strip():
                    raise ValueError("white_list_clients не может быть пустым, если white_list_mode включен! Формат: 'клиент1, клиент2, ...'")

                clients = [c.strip() for c in raw_value.split(",") if c.strip()]

                if not clients:
                    raise ValueError("Список white_list_clients оказался пустым после разбора строки! Формат: 'клиент1, клиент2, ...'")
                
                for client in clients:
                    if not client.isalnum() and "_" not in client and "-" not in client:
                        raise ValueError(f"Недопустимое имя клиента '{client}'. Разрешены только буквы, цифры, '_' и '-'")
            continue

        # Валидация папки для сканирования и логов
        elif key == "folder_to_scan":
            if not raw_value.strip():
                raise ValueError("folder_to_scan не может быть пустым! Формат: 'путь/к/папке'")

            folder_path = Path(raw_value.strip())
            try:
                await asyncio.to_thread(folder_path.mkdir, exist_ok=True)
            except PermissionError:
                raise PermissionError(f"Невозможно создать папку для сканирования по пути '{folder_path}'! Недостаточно прав.")

        # Валидация папки для логов
        elif key == "logs_dir":
            if not raw_value.strip():
                raise ValueError("logs_dir не может быть пустым! Формат: 'путь/к/папке'")

            logs_path = Path(raw_value.strip())
            try:
                await asyncio.to_thread(logs_path.mkdir, exist_ok=True)
            except PermissionError:
                raise PermissionError(f"Невозможно создать папку логов по пути '{logs_path}'! Недостаточно прав.")

        # Валидация срока хранения файлов (в днях)
        elif key == "retention_days":
            if not raw_value.strip():
                raise ValueError("retention_days не может быть пустым! Укажите целое число дней")

            try:
                days = int(raw_value.strip())
            except ValueError:
                raise ValueError("retention_days должно быть целым числом")

            if days < 1:
                raise ValueError("retention_days должно быть не меньше 1 дня")


async def config_formatter() -> dict[str, list[str] | Path | bool]:
    """Преобразует строковые значения из конфигурационного файла в нужные типы данных и возвращает словарь с отформатированными настройками."""
    await config_validator()
    settings_config = await load_settings()
    settings_dict: dict = dict()

    settings_dict["folder_to_scan"] = Path(settings_config["DEFAULT"]["folder_to_scan"].strip())
    settings_dict["logs_dir"] = Path(settings_config["DEFAULT"]["logs_dir"].strip())
    settings_dict["white_list_mode"] = settings_config["DEFAULT"]["white_list_mode"].strip().lower() == "enable"
    settings_dict["white_list_clients"] = [c.strip() for c in settings_config["DEFAULT"]["white_list_clients"].split(",") if c.strip()]
    settings_dict["retention_days"] = int(settings_config["DEFAULT"]["retention_days"].strip())

    return settings_dict


