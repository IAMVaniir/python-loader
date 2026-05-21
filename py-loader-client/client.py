from pathlib import Path

import httpx
import asyncio
import aiofiles
import aiofiles.os

from config_client import config_formatter
from log_config import init_logger

logger = init_logger(__name__)

async def get_files_list(server_url: str, folder_to_download: Path, client_name: str) -> list[str]:
    logger.info(f"Запрашиваю список файлов у {server_url}")

    existing_files = await aiofiles.os.listdir(str(folder_to_download))
    response = httpx.request("POST", f"{server_url}/get-data", json={"client_name": client_name, "files": existing_files})

    if response.status_code == 401:
        raise httpx.RequestError(f"У данного клиента нет доступа к серверу {server_url}!")

    files_to_download = response.json()

    if files_to_download["download_list"] == []:
        logger.info(f"Сервер {server_url} нечего скачивать.")

    return files_to_download["download_list"]


async def download_file(client: httpx.AsyncClient, filename: str, semaphore: asyncio.Semaphore, client_name: str, folder_to_download: Path):
    async with semaphore:
        logger.info(f"Начинаю загрузку: {filename}")

        async with client.stream("POST", "/download-file", json={"client_name": client_name, "filename": filename}) as response:
            response.raise_for_status()
            async with aiofiles.open(str(folder_to_download / filename), "wb") as f:
                async for chunk in response.aiter_bytes(chunk_size=8192):
                    await f.write(chunk)
                    
        logger.info(f"Скачал: {filename}")


async def main():
    config = await config_formatter()
    server_urls_list = config["server_urls_list"]
    folder_to_download = config["folder_to_download"]
    client_name = config["client_name"]

    for server_url in server_urls_list:
        try:
            logger.info(f"Обращаюсь к {server_url}")
            files = await get_files_list(server_url, folder_to_download, client_name)

            await asyncio.to_thread(folder_to_download.mkdir, exist_ok=True)

            async with httpx.AsyncClient(base_url=server_url) as client:
                semaphore = asyncio.Semaphore(5)
                tasks = [download_file(client, f, semaphore, client_name, folder_to_download) for f in files]
                await asyncio.gather(*tasks)

            logger.info(" ")
        except httpx.ConnectError as e:
            logger.warning(f"Не удалось подключиться к серверу {server_url}, пропускаю.")
        except Exception as e:
            logger.error(f"Ошибка! {e}")
            logger.info(" ")
            

if __name__ == "__main__":
    asyncio.run(main())