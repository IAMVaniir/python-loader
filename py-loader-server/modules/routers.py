import aiofiles
import aiofiles.os
from fastapi import APIRouter, Depends, HTTPException
from fastapi.responses import StreamingResponse

from modules.config import config_formatter
from modules.schemas import ClientData, FilesToDownload


main_router = APIRouter(tags=['Main'])

async def authenticate_client(client_data: ClientData):
    config_data = await config_formatter()
    if config_data['white_list_mode'] is True:
        white_list = list(config_data['white_list_clients'])
        if client_data.client_name not in white_list:
            raise HTTPException(detail="Your client is not in white list!", status_code=401)

    return client_data


@main_router.post("/get-data")
async def get_files_data(client_data: ClientData = Depends(authenticate_client)):
    config_data = await config_formatter()
    folder_to_scan = config_data['folder_to_scan']

    list_of_server_files = await aiofiles.os.listdir(str(folder_to_scan))

    client_files = client_data.files
    files_to_download = [server_file for server_file in list_of_server_files if server_file not in client_files]

    return {"download_list": files_to_download, "files_amount": len(files_to_download)}

@main_router.post("/download-file")
async def download_files(client_data: FilesToDownload):
    config_data = await config_formatter()
    file_to_download = config_data["folder_to_scan"] / client_data.filename

    if await aiofiles.os.path.isfile(str(file_to_download)):
        async def file_stream():
            async with aiofiles.open(file_to_download, "rb") as file_stream_obj:
                chunk = await file_stream_obj.read(8192)
                while chunk:
                    yield chunk
                    chunk = await file_stream_obj.read(8192)

        return StreamingResponse(
            file_stream(),
            media_type="application/octet-stream",
            headers={"Content-Disposition": f'attachment; filename="{client_data.filename}"'},
        )

    raise HTTPException(status_code=404, detail=f"File '{client_data.filename}' not found!")
