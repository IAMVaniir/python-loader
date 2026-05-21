from contextlib import asynccontextmanager

from fastapi import FastAPI
import uvicorn

from modules.routers import main_router
from modules.config import config_validator, config_formatter
from modules.log_config import init_logger

from modules.cleaner import start_cleanup_task
import asyncio

@asynccontextmanager
async def lifespan(app: FastAPI):
    await config_validator()
    app.state._cleanup_task = start_cleanup_task(asyncio.get_running_loop())
    try:
        yield
    finally:
        task = getattr(app.state, "_cleanup_task", None)
        if task:
            task.cancel()
            try:
                await task
            except asyncio.CancelledError:
                pass

app = FastAPI(lifespan=lifespan)
app.include_router(main_router)

if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8000)