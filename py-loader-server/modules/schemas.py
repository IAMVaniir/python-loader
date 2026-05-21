from pydantic import BaseModel

class ClientData(BaseModel):
    client_name: str
    files: list[str]

class FilesToDownload(BaseModel):
    client_name: str
    filename: str