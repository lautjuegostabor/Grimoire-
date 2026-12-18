import asyncio
import os
import socket
import secrets
import tempfile
from pathlib import Path
from urllib.parse import urlsplit
from aiohttp import ClientSession, BasicAuth, WSMsgType, web

BASE = Path(__file__).resolve().parent
FILE = "Gboard-2.3.19.ipa"

async def setup(app):
    with tempfile.TemporaryDirectory(prefix="gboard-") as area:
        app["file"] = Path(area) / FILE
        with socket.socket() as free:
            free.bind(("127.0.0.1",0))
            port = free.getsockname()[1]
        secret = secrets.token_urlsafe(32)
        app["upstream"] = f"http://127.0.0.1:{port}"
        proc = await asyncio.create_subprocess_exec(
            "ttyd","-i","127.0.0.1","-p",str(port),"-c","local:"+secret,"-b","/sesion","-W","-m","1","-d","0",
            "-t","fontSize=16","-t","disableReconnect=true","bash",
            str(BASE/"session.sh"), area)
        try:
            for _ in range(100):
                try:
                    _, writer = await asyncio.open_connection("127.0.0.1",port)
                    writer.close()
                    await writer.wait_closed()
                    break
                except OSError: pass
                if proc.returncode is not None: raise RuntimeError("Falló el inicio de ttyd")
                await asyncio.sleep(.05)
            else: raise RuntimeError("Falta el socket de inicio de sesión")
            async with ClientSession(auth=BasicAuth("local",secret)) as client:
                app["client"] = client
                yield
        finally:
            if proc.returncode is None: proc.terminate()
            await proc.wait()

async def stream(source, dest):
    async for msg in source:
        if msg.type == WSMsgType.BINARY: await dest.send_bytes(msg.data)
        elif msg.type == WSMsgType.TEXT: await dest.send_str(msg.data)
        else: break

async def proxy(req):
    client = req.app["client"]
    url = req.app["upstream"] + req.path
    if req.path == "/sesion/ws":
        origin = urlsplit(req.headers.get("Origin",""))
        hosts = {req.host.split(":")[0]}
        name = os.getenv("CODESPACE_NAME")
        if name: hosts.add(name+"-8931."+os.getenv("GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN","app.github.dev"))
        if origin.hostname not in hosts or req.query_string: raise web.HTTPForbidden()
        ws = web.WebSocketResponse(protocols=["tty"])
        async with client.ws_connect(url, protocols=["tty"]) as backend:
            await ws.prepare(req)
            tasks = [asyncio.create_task(stream(a,b)) for a,b in [(ws,backend),(backend,ws)]]
            try: await asyncio.wait(tasks,return_when=asyncio.FIRST_COMPLETED)
            finally:
                for task in tasks: task.cancel()
                await asyncio.gather(*tasks,return_exceptions=True)
        return ws
    async with client.get(url) as response:
        return web.Response(body=await response.read(),status=response.status,
                            headers={"Content-Type":response.headers.get("Content-Type","application/octet-stream"),
                                     "Cache-Control":"no-store"})

async def page(req): return web.FileResponse(BASE/"index.html")
async def status(req): return web.Response(status=200 if req.app["file"].is_file() else 204,headers={"Cache-Control":"no-store"})
async def download(req):
    if not req.app["file"].is_file(): raise web.HTTPNotFound()
    return web.FileResponse(req.app["file"],headers={"Content-Disposition":'attachment; filename="'+FILE+'"',"Cache-Control":"private, no-store"})
app=web.Application()
app.cleanup_ctx.append(setup)
app.add_routes([web.get("/",page),web.get("/estado",status),web.get("/"+FILE,download),web.get("/sesion/{tail:.*}",proxy)])
if __name__ == "__main__": web.run_app(app,host="127.0.0.1",port=8931,access_log=None)
