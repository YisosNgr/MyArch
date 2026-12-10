#!/usr/bin/env python3
"""Native Caelestia client for the authenticated LifeOS Cloud API."""

from datetime import date
import hashlib
from http.client import HTTPException
from http.cookies import SimpleCookie
import json
import mimetypes
import os
from pathlib import Path
import re
import stat
import subprocess
import sys
import tempfile
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import HTTPRedirectHandler, Request, build_opener
from uuid import UUID

ORIGIN = os.environ.get("MYARCH_LIFEOS_CLOUD_ORIGIN", "").rstrip("/")
SECRET_ATTRIBUTES = ("application", "caelestia-lifeos-cloud", "origin", ORIGIN)
SESSION = re.compile(r"(?:__Host-lifeos|lifeos-dev)=[A-Za-z0-9_-]{43}")


class CloudError(Exception):
    def __init__(self, message, status=None):
        super().__init__(message)
        self.status = status


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


def emit(**event):
    print(json.dumps(event, ensure_ascii=False), flush=True)


def secret(command, value=None, timeout=15):
    args = ["/usr/bin/secret-tool", command]
    if command == "store":
        args += ["--label=Sesión de LifeOS Cloud en Caelestia"]
    try:
        return subprocess.run([*args, *SECRET_ATTRIBUTES], input=value or "", text=True,
                              capture_output=True, timeout=timeout)
    except (OSError, subprocess.SubprocessError) as error:
        raise CloudError("No se pudo acceder al llavero del escritorio.") from error


def dialog(*options):
    result = subprocess.run(["/usr/bin/zenity", *options], text=True, capture_output=True)
    if result.returncode == 1:
        return None
    if result.returncode:
        raise CloudError("No se pudo abrir el diálogo del escritorio.")
    return result.stdout.removesuffix("\n")


def downloads_dir():
    result = subprocess.run(["/usr/bin/xdg-user-dir", "DOWNLOAD"], text=True,
                            capture_output=True, check=True, timeout=5)
    path = Path(result.stdout.strip())
    if not path.is_absolute():
        raise CloudError("No se encontró la carpeta Descargas.")
    if path == Path.home():
        path = path / "Descargas"
    path.mkdir(parents=True, exist_ok=True)
    return path


def local_filename(name):
    if not name or name in (".", "..") or re.search(r"[/\\\x00-\x1f\x7f]", name):
        raise CloudError("El nombre del archivo no es válido.")
    if len(os.fsencode(name)) > 240:
        name = os.fsencode(name)[:240].decode("utf-8", errors="ignore")
    return name


class Client:
    def __init__(self):
        self.opener = build_opener(NoRedirect())
        self.session = ""
        self.csrf = ""

    def request(self, route, method="GET", payload=None, headers=None, timeout=25):
        request_headers = {"Accept": "application/json", **(headers or {})}
        if self.session:
            request_headers["Cookie"] = self.session
        if method != "GET":
            request_headers["Origin"] = ORIGIN
            if self.csrf:
                request_headers["X-CSRF-Token"] = self.csrf
        if isinstance(payload, dict):
            request_headers["Content-Type"] = "application/json"
            payload = json.dumps(payload).encode()
        request = Request(ORIGIN + route, data=payload, headers=request_headers, method=method)
        try:
            return self.opener.open(request, timeout=timeout)
        except HTTPError as error:
            with error:
                try:
                    detail = json.loads(error.read(65536)).get("error")
                except (ValueError, AttributeError):
                    detail = None
                raise CloudError(detail if isinstance(detail, str) else
                                 f"LifeOS Cloud devolvió HTTP {error.code}.", error.code) from error
        except (URLError, TimeoutError, HTTPException) as error:
            raise CloudError("No se pudo conectar con LifeOS Cloud.") from error

    def json(self, route, method="GET", payload=None, headers=None, timeout=25):
        with self.request(route, method, payload, headers, timeout) as response:
            return json.load(response)

    def use_saved_session(self):
        result = secret("lookup")
        self.session = result.stdout.strip()
        return result.returncode == 0 and bool(SESSION.fullmatch(self.session))

    def login(self, title="LifeOS Cloud"):
        fields = dialog(
            "--forms", f"--title={title}", "--text=Inicia sesión con tu cuenta de LifeOS",
            "--add-entry=Correo o usuario de LifeOS", "--add-password=Contraseña",
            "--separator=\t",
        )
        if fields is None:
            return False
        email, separator, password = fields.partition("\t")
        if not (email.strip() and separator and password):
            raise CloudError("Escribe tu correo o usuario y contraseña de LifeOS.")
        try:
            with self.request("/api/auth/login", "POST", {"email": email.strip(), "password": password}) as response:
                cookie = SimpleCookie()
                for header in response.headers.get_all("Set-Cookie", []):
                    cookie.load(header)
        except CloudError as error:
            if error.status == 401:
                raise CloudError(str(error), 403) from error
            raise
        self.session = ""
        for key in ("__Host-lifeos", "lifeos-dev"):
            if key in cookie:
                self.session = f"{key}={cookie[key].value}"
                break
        if not SESSION.fullmatch(self.session):
            raise CloudError("LifeOS no devolvió una sesión válida.")
        if secret("store", self.session, timeout=120).returncode:
            raise CloudError("No se pudo guardar la sesión en el llavero.")
        return True

    def list(self, folder, page):
        query = {"page": page}
        if folder:
            query["parentId"] = str(UUID(folder))
        response = self.json("/api/entries?" + urlencode(query))
        return {key: response[key] for key in ("entries", "breadcrumbs", "page", "pageSize", "total")}

    def logout(self):
        self.csrf = self.json("/api/auth/me")["csrf"]
        self.json("/api/auth/logout", "POST")
        secret("clear")

    def complete_task(self, task_id, version):
        route = "/api/planner/tasks/" + str(UUID(task_id))
        self.csrf = self.json("/api/auth/me")["csrf"]
        result = self.json(route, "PATCH", {"version": version, "status": "completed"})
        if result["status"] != "completed" or type(result["version"]) is not int:
            raise CloudError("Planner no confirmó que se completó la tarea.")
        return result["version"]

    def create_task(self, title, day):
        self.csrf = self.json("/api/auth/me")["csrf"]
        task = self.json("/api/planner/tasks", "POST", {
            "title": title, "status": "pending", "plannedDate": day,
        })
        return str(UUID(task["id"]))

    def delete_task(self, task_id):
        route = "/api/planner/tasks/" + str(UUID(task_id))
        self.csrf = self.json("/api/auth/me")["csrf"]
        if self.json(route, "DELETE").get("ok") is not True:
            raise CloudError("Planner no confirmó que se borró la tarea.")
        return task_id

    def restore_task(self, task_id):
        route = "/api/planner/tasks/" + str(UUID(task_id)) + "/restore"
        self.csrf = self.json("/api/auth/me")["csrf"]
        self.json(route, "POST")
        return task_id

    def upload(self, path, folder):
        self.csrf = self.json("/api/auth/me")["csrf"]
        limits = self.json("/api/storage/locations")["limits"]
        chunk_size = int(limits["chunkBytes"])
        if not 0 < chunk_size <= 16 * 1024 * 1024:
            raise CloudError("El servidor indicó un tamaño de fragmento incompatible.")
        with path.open("rb") as file:
            info = os.fstat(file.fileno())
            if not stat.S_ISREG(info.st_mode):
                raise CloudError("Selecciona un archivo normal.")
            size = info.st_size
            local_filename(path.name)
            parent = str(UUID(folder)) if folder else None
            if "maxBytes" in limits and size > int(limits["maxBytes"]):
                raise CloudError("El archivo supera el límite de LifeOS Cloud.")
            emit(progress="Preparando la subida…")
            fingerprint = hashlib.file_digest(file, "sha256").hexdigest()
            pending = self.json("/api/uploads")["uploads"]
            upload = next((item for item in pending if item["name"] == path.name and
                           item["size"] == str(size) and item["parentId"] == parent and
                           item.get("fingerprint") == fingerprint), None)
            if upload is None:
                upload = self.json("/api/uploads", "POST", {
                    "name": path.name, "size": str(size), "parentId": parent,
                    "mime": mimetypes.guess_type(path.name)[0] or "application/octet-stream",
                    "fingerprint": fingerprint, "checksum": fingerprint,
                })
            upload_route = "/api/uploads/" + str(UUID(upload["id"]))
            offset = int(upload["offset"])
            if not 0 <= offset <= size:
                raise CloudError("LifeOS devolvió un desplazamiento de subida no válido.")
            file.seek(offset)
            while offset < size:
                data = file.read(min(chunk_size, size - offset))
                if not data:
                    raise CloudError("El archivo cambió mientras se subía.")
                status = self.json(upload_route, "PATCH", data, {
                    "Content-Type": "application/octet-stream", "Upload-Offset": str(offset),
                    "Upload-Checksum": hashlib.sha256(data).hexdigest(),
                }, timeout=105)
                offset += len(data)
                if int(status["offset"]) != offset:
                    raise CloudError("La subida quedó incompleta. Selecciona de nuevo el mismo archivo para reanudarla.")
                emit(progress="Subiendo…", fraction=offset / size)
            after = os.fstat(file.fileno())
            if (info.st_mtime_ns, info.st_size) != (after.st_mtime_ns, after.st_size):
                raise CloudError("El archivo cambió mientras se subía.")
        emit(progress="Verificando el archivo…")
        self.json(upload_route + "/complete", "POST", timeout=140)

    def download(self, entry_id, name, size, checksum):
        destination = downloads_dir()
        name = local_filename(name)
        digest = hashlib.sha256()
        temporary = None
        try:
            with self.request("/api/entries/" + str(UUID(entry_id)) + "/content",
                              headers={"Accept": "*/*"}) as response, tempfile.NamedTemporaryFile(
                                  dir=destination, prefix=".lifeos-", delete=False
                              ) as output:
                temporary = Path(output.name)
                received = 0
                while data := response.read(1024 * 1024):
                    output.write(data)
                    digest.update(data)
                    received += len(data)
                    emit(progress="Descargando…", fraction=received / size if size else 0)
                if received != size or checksum and digest.hexdigest() != checksum:
                    raise CloudError("La descarga no coincide con el archivo de LifeOS.")
            stem, suffix = os.path.splitext(name)
            index = 0
            while True:
                result = destination / (name if index == 0 else f"{stem} ({index}){suffix}")
                try:
                    os.link(temporary, result)
                except FileExistsError:
                    index += 1
                    continue
                return result
        finally:
            if temporary is not None:
                temporary.unlink(missing_ok=True)


def planner_session(client, perform):
    if client.use_saved_session():
        try:
            return perform()
        except CloudError as error:
            if error.status != 401:
                raise
    if client.login(title="LifeOS Planner"):
        return perform()
    return None


def run_planner(client, action, options):
    if action == "complete-task":
        task_id, version = options
        updated_version = planner_session(client, lambda: client.complete_task(task_id, int(version)))
        if updated_version is not None:
            emit(taskCompleted=task_id, version=updated_version)
            return
    elif action == "create-task":
        day = date.fromisoformat(options[0])
        title = json.loads(sys.stdin.readline())
        if not isinstance(title, str) or not 0 < len(title.strip()) <= 240:
            raise CloudError("Escribe un nombre de entre 1 y 240 caracteres.")
        task_id = planner_session(client, lambda: client.create_task(title.strip(), day.isoformat()))
        if task_id is not None:
            emit(taskCreated=task_id)
            return
    elif action == "delete-task":
        task_id, title = options
        confirmed = dialog("--question", "--title=Borrar tarea de LifeOS", "--no-markup",
                           "--ok-label=Borrar", "--cancel-label=Cancelar",
                           f"--text=¿Borrar «{title}» de Planner?")
        if confirmed is not None:
            removed = planner_session(client, lambda: client.delete_task(task_id))
            if removed is not None:
                emit(taskDeleted=removed)
                return
    elif action == "restore-task":
        restored = planner_session(client, lambda: client.restore_task(options[0]))
        if restored is not None:
            emit(taskRestored=restored)
            return
    emit(cancelled=True)


def run(args):
    action, *options = args
    client = Client()
    if action in ("complete-task", "create-task", "delete-task", "restore-task"):
        run_planner(client, action, options)
        return
    if action == "login":
        if client.login():
            emit(listing=client.list("", 1))
        else:
            emit(cancelled=True)
        return
    if not client.use_saved_session():
        emit(signedOut=True)
        return
    if action == "list":
        folder, page = options
        emit(listing=client.list(folder, int(page)))
    elif action == "upload":
        folder, page = options
        path = dialog("--file-selection", "--title=Subir un archivo a LifeOS Cloud")
        if path is None:
            emit(cancelled=True)
            return
        client.upload(Path(path), folder)
        emit(message="Archivo subido a LifeOS Cloud.")
        emit(listing=client.list(folder, int(page)))
    elif action == "download":
        entry_id, name, size, checksum = options
        saved = client.download(entry_id, name, int(size), checksum)
        emit(message=f"Guardado en Descargas · {saved.name}")
    elif action == "logout":
        client.logout()
        emit(signedOut=True)


if __name__ == "__main__":
    try:
        if not ORIGIN.startswith("https://"):
            raise CloudError("Configura MYARCH_LIFEOS_CLOUD_ORIGIN con el origen HTTPS de tu servidor.")
        run(sys.argv[1:])
    except CloudError as error:
        emit(error=str(error), signedOut=error.status == 401, httpStatus=error.status)
    except (URLError, HTTPException, TimeoutError):
        emit(error="Se interrumpió la conexión con LifeOS Cloud.")
    except (OSError, subprocess.SubprocessError):
        emit(error="No se pudo acceder al archivo o al diálogo del escritorio.")
    except (ValueError, KeyError, TypeError):
        emit(error="LifeOS Cloud devolvió una respuesta inesperada.")
