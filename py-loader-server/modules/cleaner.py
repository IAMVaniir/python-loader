import asyncio
from datetime import datetime, timedelta
from pathlib import Path

from .config import config_formatter
from .log_config import init_logger

logger = asyncio.run(init_logger(__name__))

async def _cleanup_loop():
    """Фоновая задача: раз в минуту удаляет файлы старше retention_days в конфиге."""
    while True:
        try:
            settings = await config_formatter()
            folder: Path = settings["folder_to_scan"]
            days: int = settings["retention_days"]

            cutoff = datetime.now() - timedelta(days=days)

            if not folder.exists():
                logger.warning("Папка для сканирования не найдена: %s", folder)
            else:
                for item in folder.iterdir():
                    try:
                        if item.is_file():
                            mtime = datetime.fromtimestamp(item.stat().st_mtime)
                            if mtime < cutoff:
                                await asyncio.to_thread(item.unlink)
                                logger.info("Удалён файл: %s", item)
                    except PermissionError:
                        logger.warning("Нет прав на удаление: %s", item)
                    except Exception as e:
                        logger.exception("Ошибка при обработке %s: %s", item, e)

        except Exception:
            logger.exception("Ошибка при запуске задачи очистки")

        try:
            await asyncio.sleep(60)
        except asyncio.CancelledError:
            break


def start_cleanup_task(loop: asyncio.AbstractEventLoop = None) -> asyncio.Task:
    """Запускает фоновую задачу очистки и возвращает Task."""
    logger.info("Фоновая задача по очистке старых файлов запущена!")
    if loop is None:
        loop = asyncio.get_event_loop()

    task = loop.create_task(_cleanup_loop())
    task.set_name("cleanup-loop")
    return task
