import logging
from datetime import datetime

from .config import config_formatter

async def init_logger(module):
    config_data = await config_formatter()

    logger = logging.getLogger(module)
    logger.setLevel(logging.DEBUG)

    console_handler = logging.StreamHandler()
    log_filename = config_data['logs_dir'] / f"file-server-log-{datetime.now().strftime('%Y-%m-%d')}.log"
    file_handler = logging.FileHandler(log_filename, mode='a', encoding='utf-8')

    log_format = "%(asctime)s - %(levelname)s - %(name)s - %(message)s"
    formatter = logging.Formatter(log_format, datefmt="%Y-%m-%d %H:%M:%S")

    console_handler.setFormatter(formatter)
    file_handler.setFormatter(formatter)

    logger.addHandler(console_handler)
    logger.addHandler(file_handler)

    return logger
