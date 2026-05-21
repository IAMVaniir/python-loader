import io
import asyncio
from configparser import ConfigParser
from pathlib import Path

import aiofiles
import aiofiles.os

CONFIG_PATH = Path("config.ini")

async def load_settings() -> ConfigParser:
    settings = ConfigParser()

    if await aiofiles.os.path.exists(str(CONFIG_PATH)):
        async with aiofiles.open(CONFIG_PATH, "r", encoding="utf-8") as ini_file:
            content = await ini_file.read()
        settings.read_string(content)
    else:
        settings["DEFAULT"] = {
            "server_urls_list": "http://localhost:8000,http://localhost:8001",
            "folder_to_download": "./example_folder",
            "client_name": "client_name_example",
        }

        buffer = io.StringIO()
        settings.write(buffer)

        async with aiofiles.open(CONFIG_PATH, "w", encoding="utf-8") as ini_file:
            await ini_file.write(buffer.getvalue())

    return settings

async def config_validator():
    settings = await load_settings()
    defaults = settings["DEFAULT"]

    # server_urls_list
    raw_urls = defaults.get("server_urls_list", "").strip()
    if not raw_urls:
        raise ValueError("server_urls_list не может быть пустым. Формат: 'url1, url2, ...'")

    urls = [u.strip() for u in raw_urls.split(",") if u.strip()]
    if not urls:
        raise ValueError("server_urls_list содержит некорректные значения")

    for u in urls:
        if not (u.startswith("http://") or u.startswith("https://")):
            raise ValueError(f"Недопустимый URL в server_urls_list: '{u}'")

    # folder_to_download
    raw_folder = defaults.get("folder_to_download", "").strip()
    if not raw_folder:
        raise ValueError("folder_to_download не может быть пустым")

    folder_path = Path(raw_folder)
    try:
        await asyncio.to_thread(folder_path.mkdir, exist_ok=True)
    except PermissionError:
        raise PermissionError(f"Невозможно создать папку для загрузки: '{folder_path}'")

    # client_name
    client_name = defaults.get("client_name", "").strip()
    if not client_name:
        raise ValueError("client_name не может быть пустым")

    for ch in client_name:
        if not (ch.isalnum() or ch in "_-"):
            raise ValueError("client_name содержит недопустимые символы. Разрешены буквы, цифры, '_' и '-'")

async def config_formatter() -> dict[str, object]:
    await config_validator()
    settings = await load_settings()
    defaults = settings["DEFAULT"]

    return {
        "server_urls_list": [u.strip() for u in defaults.get("server_urls_list", "").split(",") if u.strip()],
        "folder_to_download": Path(defaults.get("folder_to_download", "").strip()),
        "client_name": defaults.get("client_name", "").strip(),
    }
