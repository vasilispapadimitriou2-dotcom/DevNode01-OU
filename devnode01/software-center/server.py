#!/usr/bin/env python3
"""DevNode01 local desktop gateway and source-build center.

The HTTP server is loopback-only. Athena requests are proxied to the local Go
bridge. Source code is fetched from GitHub, then compiled only inside bubblewrap
with a read-only system view, writable build directory and no network namespace.
Built applications are installed only into the volatile Live-session overlay.
"""
from __future__ import annotations

import hashlib
import http.client
import json
import os
import re
import shutil
import signal
import stat
import subprocess
import threading
import tempfile
import time
import urllib.parse
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

HOST = "127.0.0.1"
PORT = 8080
UI_DIR = Path("/usr/share/devnode01/ui")
WORK_ROOT = Path("/run/devnode01/software-center")
APPS_ROOT = Path("/run/devnode01/apps")
TOKEN_FILE = Path("/run/devnode01/software-center.token")
HOME = Path(os.environ.get("HOME", "/home/devnode"))
MAX_BODY = 64 * 1024
MAX_VOICE_AUDIO_BYTES = 8 * 1024 * 1024
MAX_VOICE_AUDIO_SECONDS = 20
VOICE_MODEL_DIR = Path("/usr/share/devnode01/voice/vosk-model-small-en-us-0.15")
MAX_SOURCE_BYTES = 512 * 1024 * 1024
MAX_OUTPUT_BYTES = 1024 * 1024 * 1024
MAX_BUILD_SECONDS = 1800
ALLOWED_SYSTEMS = ("cmake", "meson", "cargo", "go")
REPO_RE = re.compile(r"^https://github\.com/([A-Za-z0-9_.-]{1,100})/([A-Za-z0-9_.-]{1,100}?)(?:\.git)?/?$")
REF_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._/-]{0,127}$")
SLUG_RE = re.compile(r"[^a-z0-9]+")
ENTRY_RE = re.compile(r"^[A-Za-z0-9_./+-]{1,180}$")
projects: dict[str, dict] = {}
jobs: dict[str, dict] = {}
lock = threading.RLock()
token = ""

def ensure_runtime() -> None:
    WORK_ROOT.mkdir(parents=True, exist_ok=True, mode=0o700)
    APPS_ROOT.mkdir(parents=True, exist_ok=True, mode=0o755)
    os.chmod(WORK_ROOT, 0o700)
    os.chmod(APPS_ROOT, 0o755)

def get_token() -> str:
    global token
    if token:
        return token
    TOKEN_FILE.parent.mkdir(parents=True, exist_ok=True)
    try:
        token = TOKEN_FILE.read_text(encoding="ascii").strip()
    except OSError:
        token = ""
    if not re.fullmatch(r"[a-f0-9]{64}", token):
        token = os.urandom(32).hex()
        fd = os.open(TOKEN_FILE, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        with os.fdopen(fd, "w", encoding="ascii") as stream:
            stream.write(token + "\n")
    os.chmod(TOKEN_FILE, 0o600)
    return token


def command_output(argv: list[str], timeout: int = 2) -> str:
    try:
        return subprocess.check_output(argv, stderr=subprocess.DEVNULL, text=True, timeout=timeout).strip()
    except (OSError, subprocess.SubprocessError, ValueError):
        return ""

def get_sys_stats() -> dict:
    ram_pct = 0
    try:
        values = {}
        with open("/proc/meminfo", encoding="ascii") as stream:
            for line in stream:
                if ":" in line:
                    key, value = line.split(":", 1)
                    values[key] = int(value.split()[0])
        total = values.get("MemTotal", 0)
        available = values.get("MemAvailable", values.get("MemFree", 0))
        if total:
            ram_pct = max(0, min(100, int(100 * (total - available) / total)))
    except (OSError, ValueError, IndexError):
        pass
    try:
        cpu_pct = max(0, min(100, int(os.getloadavg()[0] * 100 / max(1, os.cpu_count() or 1))))
    except (OSError, AttributeError):
        cpu_pct = 0
    try:
        usage = shutil.disk_usage("/")
        disk_pct = int(usage.used * 100 / max(1, usage.total))
    except OSError:
        disk_pct = 0
    temp_c = 0
    for sensor in Path("/sys/class/thermal").glob("thermal_zone*/temp"):
        try:
            temp_c = int(sensor.read_text().strip()) // 1000
            if temp_c:
                break
        except (OSError, ValueError):
            continue
    volume = 0
    muted = True
    output = command_output(["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"])
    match = re.search(r"Volume:\s*([0-9.]+)", output)
    if match:
        volume = max(0, min(100, round(float(match.group(1)) * 100)))
        muted = "[MUTED]" in output
    else:
        output = command_output(["amixer", "sget", "Master"])
        match = re.search(r"\[(\d+)%\]", output)
        mute = re.search(r"\[(on|off)\]", output)
        if match:
            volume = int(match.group(1))
        if mute:
            muted = mute.group(1) == "off"
    wifi_ssid = "Offline"
    wifi_signal = 0
    output = command_output(["nmcli", "-t", "-f", "ACTIVE,SSID,SIGNAL", "dev", "wifi"], timeout=3)
    for line in output.splitlines():
        if line.startswith("yes:"):
            fields = re.split(r"(?<!\\):", line)
            if len(fields) >= 3:
                wifi_ssid = fields[1].replace(r"\:", ":") or "Connected"
                try:
                    wifi_signal = max(0, min(100, int(fields[2])))
                except ValueError:
                    pass
            break
    return {
        "ram": ram_pct, "cpu": cpu_pct, "disk": disk_pct, "temp": temp_c,
        "audio": {"vol": volume, "muted": muted},
        "wifi": {"ssid": wifi_ssid, "signal": wifi_signal},
    }

def installed_apps() -> list[dict]:
    applications = HOME / ".local" / "share" / "applications"
    entries = []
    try:
        files = sorted(applications.glob("devnode-*.desktop"))
    except OSError:
        return entries
    for desktop in files:
        try:
            dstat = desktop.lstat()
            if not stat.S_ISREG(dstat.st_mode) or dstat.st_uid != os.getuid() or dstat.st_mode & 0o022:
                continue
            lines = desktop.read_text(encoding="utf-8", errors="replace").splitlines()
        except OSError:
            continue
        fields = {}
        in_entry = False
        for line in lines:
            if line.strip() == "[Desktop Entry]":
                in_entry = True
                continue
            if line.startswith("[") and line.endswith("]"):
                in_entry = False
                continue
            if in_entry and "=" in line:
                key, value = line.split("=", 1)
                fields[key] = value
        slug = desktop.stem.removeprefix("devnode-")
        if not re.fullmatch(r"[a-z0-9-]{1,80}", slug) or fields.get("Type", "Application") != "Application":
            continue
        name = fields.get("Name", "").strip()[:100]
        command = fields.get("Exec", "").strip()
        if not name or not command or any(ord(char) < 32 for char in command):
            continue
        terminal = command.startswith("xterm -e ")
        binary_text = command[len("xterm -e "):] if terminal else command
        binary = Path(binary_text)
        if not binary.is_absolute() or binary.is_symlink():
            continue
        try:
            app_root = (APPS_ROOT / slug).resolve(strict=True)
            resolved = binary.resolve(strict=True)
            relative = resolved.relative_to(app_root)
            info = resolved.stat()
        except (OSError, ValueError):
            continue
        if (not stat.S_ISREG(info.st_mode) or info.st_uid != os.getuid()
                or info.st_mode & (stat.S_ISUID | stat.S_ISGID)
                or not os.access(resolved, os.X_OK)):
            continue
        entries.append({
            "slug": slug, "name": name, "entrypoint": relative.as_posix(),
            "launch_mode": "terminal" if terminal else "graphical",
        })
    return entries

def launch_installed_app(slug: object) -> dict:
    if not isinstance(slug, str) or not re.fullmatch(r"[a-z0-9-]{1,80}", slug):
        raise ValueError("Invalid installed application ID.")
    app = next((entry for entry in installed_apps() if entry["slug"] == slug), None)
    if not app:
        raise ValueError("Application is not installed in this Live session.")
    app_root = (APPS_ROOT / slug).resolve(strict=True)
    binary = APPS_ROOT / slug / app["entrypoint"]
    if binary.is_symlink() or not binary.is_file() or not os.access(binary, os.X_OK):
        raise ValueError("The installed executable is no longer available.")
    resolved = binary.resolve(strict=True)
    resolved.relative_to(app_root)
    if app["launch_mode"] == "terminal":
        terminal = shutil.which("xterm")
        if not terminal:
            raise RuntimeError("The terminal emulator is unavailable.")
        argv = [terminal, "-e", str(resolved)]
    else:
        argv = [str(resolved)]
    env = os.environ.copy()
    env.update({
        "HOME": str(HOME), "DISPLAY": ":0",
        "XDG_RUNTIME_DIR": "/run/user/1000",
        "DBUS_SESSION_BUS_ADDRESS": "unix:path=/run/user/1000/bus",
    })
    subprocess.Popen(
        argv, cwd=str(resolved.parent), env=env, stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
        close_fds=True, start_new_session=True,
    )
    return {"launched": True, "name": app["name"]}

def valid_repo_url(value: object) -> tuple[str, str] | None:
    if not isinstance(value, str) or len(value) > 300:
        return None
    match = REPO_RE.fullmatch(value.strip())
    if not match:
        return None
    owner, repo = match.groups()
    if repo.endswith(".git"):
        repo = repo[:-4]
    if repo in ("", ".", ".."):
        return None
    return owner, repo

def valid_ref(value: object) -> str:
    if value in (None, ""):
        return ""
    if not isinstance(value, str) or not REF_RE.fullmatch(value) or ".." in value or value.startswith("-"):
        raise ValueError("Invalid Git ref. Use a branch, tag or commit name without shell characters.")
    return value

def safe_relative_path(value: object) -> str:
    if not isinstance(value, str) or not ENTRY_RE.fullmatch(value):
        raise ValueError("Invalid relative path.")
    path = Path(value)
    if path.is_absolute() or any(part in ("", ".", "..") for part in path.parts):
        raise ValueError("Path must stay inside the build output.")
    return path.as_posix()

def detect_build_system(source: Path) -> list[str]:
    found = []
    if (source / "CMakeLists.txt").is_file():
        found.append("cmake")
    if (source / "meson.build").is_file():
        found.append("meson")
    if ((source / "Cargo.toml").is_file() and (source / "Cargo.lock").is_file()
            and (source / "vendor").is_dir()
            and ((source / ".cargo" / "config").is_file() or (source / ".cargo" / "config.toml").is_file())):
        found.append("cargo")
    if ((source / "go.mod").is_file() and (source / "go.sum").is_file()
            and (source / "vendor").is_dir()):
        found.append("go")
    return found

def run_process(argv: list[str], cwd: Path, timeout: int, env: dict[str, str] | None = None) -> tuple[int, str]:
    with tempfile.TemporaryFile(mode="w+b") as log:
        proc = subprocess.Popen(
            argv, cwd=str(cwd), env=env, stdin=subprocess.DEVNULL,
            stdout=log, stderr=subprocess.STDOUT, start_new_session=True,
        )
        try:
            proc.wait(timeout=timeout)
        except subprocess.TimeoutExpired:
            try:
                os.killpg(proc.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
            proc.wait()
            log.seek(max(0, log.tell() - 24000))
            output = log.read().decode("utf-8", errors="replace")
            raise TimeoutError("Command exceeded its time limit.\\n" + output[-24000:])
        log.seek(max(0, log.tell() - 32000))
        output = log.read().decode("utf-8", errors="replace")
        return proc.returncode, output[-32000:]

def source_size(path: Path) -> int:
    total = 0
    for root, dirs, files in os.walk(path, followlinks=False):
        dirs[:] = [d for d in dirs if not (Path(root) / d).is_symlink()]
        for name in files:
            item = Path(root) / name
            if item.is_symlink():
                continue
            try:
                total += item.stat().st_size
            except OSError:
                continue
            if total > MAX_SOURCE_BYTES:
                return total
    return total

def inspect_repo(payload: dict) -> dict:
    parsed = valid_repo_url(payload.get("repo_url"))
    if not parsed:
        raise ValueError("Only public HTTPS GitHub repository URLs are supported.")
    owner, repo = parsed
    ref = valid_ref(payload.get("ref"))
    project_id = uuid.uuid4().hex[:16]
    slug = SLUG_RE.sub("-", repo.lower()).strip("-")[:48] or "source-app"
    destination = WORK_ROOT / ("source-" + project_id)
    url = f"https://github.com/{owner}/{repo}.git"
    code, output = run_process(
        ["git", "clone", "--filter=blob:none", "--depth=1", "--no-tags", "--", url, str(destination)],
        WORK_ROOT, 300, {"PATH": "/usr/bin:/bin", "HOME": str(WORK_ROOT), "GIT_TERMINAL_PROMPT": "0"},
    )
    if code != 0:
        shutil.rmtree(destination, ignore_errors=True)
        raise RuntimeError("Git clone failed:\n" + output[-8000:])
    if ref:
        code, output = run_process(
            ["git", "fetch", "--depth=1", "origin", ref],
            destination, 300, {"PATH": "/usr/bin:/bin", "HOME": str(WORK_ROOT), "GIT_TERMINAL_PROMPT": "0"},
        )
        if code != 0:
            shutil.rmtree(destination, ignore_errors=True)
            raise RuntimeError("Could not fetch the selected Git ref:\n" + output[-8000:])
        code, output = run_process(
            ["git", "checkout", "--detach", "FETCH_HEAD"], destination, 60,
            {"PATH": "/usr/bin:/bin", "HOME": str(WORK_ROOT)},
        )
        if code != 0:
            shutil.rmtree(destination, ignore_errors=True)
            raise RuntimeError("Could not check out the selected Git ref:\n" + output[-8000:])
    size = source_size(destination)
    if size > MAX_SOURCE_BYTES:
        shutil.rmtree(destination, ignore_errors=True)
        raise ValueError("Source tree exceeds the 512 MiB safety limit.")
    commit_code, commit = run_process(
        ["git", "rev-parse", "HEAD"], destination, 15, {"PATH": "/usr/bin:/bin", "HOME": str(WORK_ROOT)}
    )
    if commit_code != 0 or not re.fullmatch(r"[0-9a-f]{40}\n?", commit):
        shutil.rmtree(destination, ignore_errors=True)
        raise RuntimeError("Could not resolve a pinned source commit.")
    systems = detect_build_system(destination)
    license_files = [p.name for p in destination.iterdir() if p.is_file() and re.fullmatch(r"(?i)(license|copying|notice)(\..*)?", p.name)]
    record = {
        "id": project_id, "name": repo, "owner": owner, "repo_url": url,
        "ref": ref or "default branch", "commit": commit.strip(),
        "source": str(destination), "slug": slug, "build_systems": systems,
        "license_files": sorted(license_files), "source_bytes": size,
        "status": "inspected", "created": int(time.time()),
    }
    with lock:
        projects[project_id] = record
    return {k: v for k, v in record.items() if k != "source"}

def sandbox_prefix(source: Path, build: Path) -> list[str]:
    if not shutil.which("bwrap"):
        raise RuntimeError("bubblewrap (bwrap) is required; refusing to run build commands outside the sandbox.")
    args = [
        "bwrap", "--die-with-parent", "--new-session", "--unshare-user", "--unshare-pid", "--unshare-net", "--unshare-ipc", "--unshare-uts",
        "--ro-bind", "/usr", "/usr",
        "--ro-bind", "/etc", "/etc",
        "--proc", "/proc", "--dev", "/dev",
        "--tmpfs", "/tmp",
        "--dir", "/home", "--dir", "/home/build",
        "--setenv", "HOME", "/home/build",
        "--setenv", "PATH", "/usr/bin:/bin",
        "--setenv", "LANG", "C.UTF-8",
        "--setenv", "LC_ALL", "C.UTF-8",
        "--setenv", "CARGO_NET_OFFLINE", "true",
        "--setenv", "GOPROXY", "off",
        "--ro-bind", str(source), "/src",
        "--bind", str(build), "/build",
        "--chdir", "/src",
    ]
    for system_path in ("/bin", "/lib", "/lib64"):
        if os.path.islink(system_path):
            args.extend(["--symlink", os.readlink(system_path), system_path])
        elif os.path.exists(system_path):
            args.extend(["--ro-bind", system_path, system_path])
    return args

def build_commands(system: str, slug: str) -> list[list[str]]:
    if system == "cmake":
        return [
            ["cmake", "-S", "/src", "-B", "/build/work", "-DCMAKE_BUILD_TYPE=Release", "-DCMAKE_INSTALL_PREFIX=/build/out"],
            ["cmake", "--build", "/build/work", "--parallel", "2"],
            ["cmake", "--install", "/build/work"],
        ]
    if system == "meson":
        return [
            ["meson", "setup", "/build/work", "/src", "--prefix=/build/out", "--buildtype=release"],
            ["meson", "compile", "-C", "/build/work"],
            ["meson", "install", "-C", "/build/work"],
        ]
    if system == "cargo":
        return [
            ["cargo", "build", "--manifest-path", "/src/Cargo.toml", "--release", "--locked", "--offline", "--target-dir", "/build/target"]
        ]
    if system == "go":
        return [
            ["go", "build", "-trimpath", "-mod=vendor", "-o", "/build/out/bin/" + slug, "."]
        ]
    raise ValueError("Unsupported build system.")

def is_elf_executable(path: Path) -> bool:
    try:
        if not path.is_file() or path.is_symlink() or not (path.stat().st_mode & 0o111):
            return False
        with path.open("rb") as stream:
            return stream.read(4) == b"\x7fELF"
    except OSError:
        return False

def inspect_output(output: Path) -> tuple[int, list[str]]:
    total = 0
    executables = []
    if not output.is_dir():
        raise RuntimeError("Build produced no install output.")
    for root, dirs, files in os.walk(output, followlinks=False):
        root_path = Path(root)
        for directory in list(dirs):
            path = root_path / directory
            if path.is_symlink():
                raise RuntimeError("Build output contains a symbolic link; it is not installable.")
        for name in files:
            path = root_path / name
            if path.is_symlink():
                raise RuntimeError("Build output contains a symbolic link; it is not installable.")
            info = path.stat()
            if info.st_mode & (stat.S_ISUID | stat.S_ISGID):
                raise RuntimeError("Build output contains a setuid/setgid file.")
            total += info.st_size
            if total > MAX_OUTPUT_BYTES:
                raise RuntimeError("Build output exceeds the 1 GiB safety limit.")
            if is_elf_executable(path):
                executables.append(path.relative_to(output).as_posix())
    return total, sorted(executables)

def execute_build(job_id: str, project: dict, system: str) -> None:
    job = jobs[job_id]
    source = Path(project["source"])
    build = WORK_ROOT / ("build-" + job_id)
    output = build / "out"
    build.mkdir(mode=0o700)
    output.mkdir()
    (output / "bin").mkdir()
    (build / "work").mkdir()
    try:
        prefix = sandbox_prefix(source, build)
        env = {"PATH": "/usr/bin:/bin", "HOME": "/home/build", "LANG": "C.UTF-8"}
        if system == "cargo":
            env["CARGO_NET_OFFLINE"] = "true"
        if system == "go":
            env["GOPROXY"] = "off"
        combined = []
        commands = build_commands(system, project["slug"])
        for command in commands:
            code, output_text = run_process(prefix + command, WORK_ROOT, MAX_BUILD_SECONDS, env)
            combined.append("$ " + " ".join(command) + "\n" + output_text)
            job["log"] = "\n".join(combined)[-32000:]
            if code != 0:
                raise RuntimeError("Build command failed with exit code " + str(code) + ".")
        if system == "cargo":
            target = build / "target" / "release"
            for item in target.iterdir() if target.exists() else []:
                if is_elf_executable(item):
                    destination = output / "bin" / item.name
                    destination.parent.mkdir(parents=True, exist_ok=True)
                    shutil.copy2(item, destination)
        size, executables = inspect_output(output)
        if not executables:
            raise RuntimeError("No executable ELF application was produced. Check that the selected repository is an application project.")
        manifest = {
            "name": project["name"], "repo_url": project["repo_url"],
            "commit": project["commit"], "build_system": system,
            "built_at": int(time.time()), "output_bytes": size,
            "executables": executables, "volatile": True,
        }
        (output / "devnode01-build.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
        with lock:
            job.update({"status": "built", "executables": executables, "output_bytes": size, "manifest": manifest})
            project["status"] = "built"
    except Exception as exc:
        with lock:
            job.update({"status": "failed", "error": str(exc), "log": (job.get("log", "") + "\n" + str(exc))[-32000:]})
    finally:
        job["finished"] = int(time.time())

def clean_job(job: dict) -> dict:
    fields = ("id", "project_id", "status", "build_system", "log", "error", "executables", "output_bytes", "finished")
    return {key: job[key] for key in fields if key in job}

def json_bytes(value: object) -> bytes:
    return json.dumps(value, ensure_ascii=False, separators=(",", ":")).encode("utf-8")


_voice_model = None
_voice_processing_lock = threading.Lock()


def transcribe_english_audio(audio: bytes) -> str:
    """Transcribe a short browser-recorded audio clip locally with Vosk."""
    global _voice_model
    if not audio or len(audio) > MAX_VOICE_AUDIO_BYTES:
        raise ValueError("Audio clip is empty or too large.")
    if not VOICE_MODEL_DIR.is_dir():
        raise RuntimeError("The offline English voice model is not installed.")
    if shutil.which("ffmpeg") is None:
        raise RuntimeError("The local audio decoder (ffmpeg) is unavailable.")

    # Serialize inference so simultaneous requests cannot exhaust the Live system's RAM.
    if not _voice_processing_lock.acquire(blocking=False):
        raise RuntimeError("Athena voice input is already processing another recording.")
    try:
        try:
            from vosk import KaldiRecognizer, Model, SetLogLevel
        except ImportError as exc:
            raise RuntimeError("The offline Vosk speech engine is not installed.") from exc

        if _voice_model is None:
            SetLogLevel(-1)
            _voice_model = Model(str(VOICE_MODEL_DIR))

        decoded = subprocess.run(
            [
                "ffmpeg", "-hide_banner", "-loglevel", "error",
                "-i", "pipe:0", "-t", str(MAX_VOICE_AUDIO_SECONDS),
                "-vn", "-ac", "1", "-ar", "16000", "-f", "s16le", "pipe:1",
            ],
            input=audio,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            timeout=25,
            check=False,
        )
        if decoded.returncode != 0 or not decoded.stdout:
            raise ValueError("Could not decode the microphone recording. Try again.")
        recognizer = KaldiRecognizer(_voice_model, 16000)
        pcm = decoded.stdout
        segments = []
        for offset in range(0, len(pcm), 8000):
            chunk = pcm[offset:offset + 8000]
            if recognizer.AcceptWaveform(chunk):
                result = json.loads(recognizer.Result())
                segment = str(result.get("text", "")).strip()
                if segment:
                    segments.append(segment)
        final_result = json.loads(recognizer.FinalResult())
        final_segment = str(final_result.get("text", "")).strip()
        if final_segment:
            segments.append(final_segment)
        text = re.sub(r"\s+", " ", " ".join(segments)).strip()
        if not text:
            raise ValueError("No English speech was detected. Speak clearly and try again.")
        return text
    except subprocess.TimeoutExpired as exc:
        raise RuntimeError("Voice transcription timed out. Use a shorter recording.") from exc
    finally:
        _voice_processing_lock.release()


class Handler(BaseHTTPRequestHandler):
    server_version = "DevNode01Desktop/0.1"

    def log_message(self, fmt: str, *args) -> None:
        return

    def send(self, status: int, body: bytes, content_type: str = "application/json; charset=utf-8") -> None:
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Referrer-Policy", "no-referrer")
        self.send_header("X-Frame-Options", "DENY")
        self.send_header("Content-Security-Policy", "default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; connect-src 'self'; img-src 'self' data:; object-src 'none'; base-uri 'none'; frame-ancestors 'none'")
        self.end_headers()
        self.wfile.write(body)

    def local(self) -> bool:
        return self.client_address[0] in ("127.0.0.1", "::1") and self.headers.get("Host") in ("127.0.0.1:8080", "localhost:8080")

    def authorized(self) -> bool:
        return (
            self.local()
            and self.headers.get("Origin") == "http://127.0.0.1:8080"
            and self.headers.get("Sec-Fetch-Site", "same-origin") == "same-origin"
            and __import__("hmac").compare_digest(self.headers.get("X-DevNode-Token", ""), get_token())
        )

    def read_json(self) -> dict:
        if self.headers.get_content_type() != "application/json" or self.headers.get("Transfer-Encoding"):
            raise ValueError("Content-Type must be application/json.")
        length = int(self.headers.get("Content-Length", "0"))
        if length < 2 or length > MAX_BODY:
            raise ValueError("Request body is empty or too large.")
        data = json.loads(self.rfile.read(length))
        if not isinstance(data, dict):
            raise ValueError("JSON request must be an object.")
        return data

    def proxy_athena(self, method: str, path: str) -> None:
        body = b""
        headers = {"Host": "127.0.0.1:3000"}
        if method == "POST":
            body = self.rfile.read(int(self.headers.get("Content-Length", "0")))
            headers.update({"Content-Type": "application/json", "Origin": "http://127.0.0.1:3000"})
        try:
            connection = http.client.HTTPConnection("127.0.0.1", 3000, timeout=190)
            connection.request(method, path, body=body, headers=headers)
            response = connection.getresponse()
            payload = response.read(2 * 1024 * 1024)
            self.send(response.status, payload, response.getheader("Content-Type", "application/json; charset=utf-8"))
            connection.close()
        except OSError:
            self.send(503, json_bytes({"error": "Athena local bridge is unavailable."}))

    def do_GET(self) -> None:
        if not self.local():
            self.send(403, b"Forbidden", "text/plain; charset=utf-8")
            return
        path = urllib.parse.urlsplit(self.path).path
        if path in ("/api/health", "/api/system"):
            self.proxy_athena("GET", path)
            return
        if path == "/api/voice/status":
            self.send(200, json_bytes({
                "available": VOICE_MODEL_DIR.is_dir() and shutil.which("ffmpeg") is not None,
                "language": "en-US",
                "engine": "Vosk offline",
                "maximum_seconds": MAX_VOICE_AUDIO_SECONDS,
                "network_required": False,
            }))
            return
        if path == "/api/stats":
            self.send(200, json_bytes(get_sys_stats()))
            return
        if path == "/api/apps":
            self.send(200, json_bytes(installed_apps()))
            return
        if path == "/api/software/catalog":
            self.send(200, json_bytes({
                "supported_build_systems": list(ALLOWED_SYSTEMS),
                "source_limit_mb": MAX_SOURCE_BYTES // (1024 * 1024),
                "output_limit_mb": MAX_OUTPUT_BYTES // (1024 * 1024),
                "network_during_build": False,
                "install_scope": "RAM only; removed at reboot",
                "featured": [],
            }))
            return
        if path == "/api/software/projects":
            with lock:
                self.send(200, json_bytes([{k:v for k,v in p.items() if k != "source"} for p in projects.values()]))
            return
        if path == "/api/software/jobs":
            with lock:
                self.send(200, json_bytes([clean_job(j) for j in jobs.values()]))
            return
        if path.startswith("/api/software/jobs/"):
            job_id = path.rsplit("/", 1)[-1]
            with lock:
                job = jobs.get(job_id)
                self.send(200 if job else 404, json_bytes(clean_job(job) if job else {"error":"Unknown job."}))
            return
        if path == "/":
            try:
                html = (UI_DIR / "athena-shell.html").read_text(encoding="utf-8")
                html = html.replace("__DEVNODE_SOFTWARE_TOKEN__", get_token())
                self.send(200, html.encode("utf-8"), "text/html; charset=utf-8")
            except OSError:
                self.send(503, b"Desktop UI is not installed.", "text/plain; charset=utf-8")
            return
        if path in ("/athena-shell.css", "/athena-shell.js"):
            target = UI_DIR / Path(path).name
            try:
                self.send(200, target.read_bytes(), "text/css; charset=utf-8" if path.endswith(".css") else "application/javascript; charset=utf-8")
            except OSError:
                self.send(404, b"Not found", "text/plain; charset=utf-8")
            return
        self.send(404, b"Not found", "text/plain; charset=utf-8")

    def do_POST(self) -> None:
        if not self.authorized():
            self.send(403, b"Forbidden", "text/plain; charset=utf-8")
            return
        path = urllib.parse.urlsplit(self.path).path
        if path == "/api/voice/transcribe":
            content_type = self.headers.get_content_type()
            if not content_type.startswith("audio/") or self.headers.get("Transfer-Encoding"):
                self.send(415, json_bytes({"error": "Send a browser-recorded audio clip."}))
                return
            try:
                length = int(self.headers.get("Content-Length", "0"))
            except ValueError:
                length = 0
            if length < 1 or length > MAX_VOICE_AUDIO_BYTES:
                self.send(413, json_bytes({"error": "Recording is empty or exceeds the 8 MiB limit."}))
                return
            audio = self.rfile.read(length)
            if len(audio) != length:
                self.send(400, json_bytes({"error": "Incomplete microphone recording."}))
                return
            try:
                transcript = transcribe_english_audio(audio)
                self.send(200, json_bytes({
                    "text": transcript,
                    "language": "en-US",
                    "engine": "Vosk offline",
                    "network_used": False,
                }))
            except ValueError as exc:
                self.send(422, json_bytes({"error": str(exc)}))
            except RuntimeError as exc:
                self.send(503, json_bytes({"error": str(exc)}))
            return
        if path == "/api/chat":
            if int(self.headers.get("Content-Length", "0")) > MAX_BODY:
                self.send(413, b"Request too large", "text/plain; charset=utf-8")
                return
            self.proxy_athena("POST", path)
            return
        try:
            payload = self.read_json()
            if path == "/api/software/inspect":
                result = inspect_repo(payload)
                self.send(200, json_bytes(result))
                return
            if path == "/api/software/build":
                project_id = payload.get("project_id")
                system = payload.get("build_system")
                if not isinstance(project_id, str) or system not in ALLOWED_SYSTEMS:
                    raise ValueError("Choose an inspected GitHub project and supported build system.")
                if payload.get("license_reviewed") is not True:
                    raise ValueError("Review the project license and explicitly confirm before compiling.")
                with lock:
                    project = projects.get(project_id)
                    if not project or system not in project["build_systems"]:
                        raise ValueError("The selected build system was not detected in this source tree.")
                    if any(j["status"] == "building" for j in jobs.values()):
                        raise ValueError("Only one source build can run at a time.")
                    job_id = uuid.uuid4().hex[:16]
                    job = {"id":job_id,"project_id":project_id,"status":"building","build_system":system,"log":"","started":int(time.time())}
                    jobs[job_id] = job
                threading.Thread(target=execute_build, args=(job_id, project, system), daemon=True).start()
                self.send(202, json_bytes(clean_job(job)))
                return
            if path == "/api/apps/launch":
                result = launch_installed_app(payload.get("slug"))
                self.send(200, json_bytes(result))
                return
            if path == "/api/software/install":
                job_id = payload.get("job_id")
                entrypoint = safe_relative_path(payload.get("entrypoint"))
                launch_mode = payload.get("launch_mode", "graphical")
                if launch_mode not in ("graphical", "terminal"):
                    raise ValueError("Choose a supported application launch mode.")
                with lock:
                    job = jobs.get(job_id) if isinstance(job_id, str) else None
                    project = projects.get(job.get("project_id")) if job else None
                    if not job or job.get("status") != "built" or not project:
                        raise ValueError("A successful build is required before installation.")
                    if entrypoint not in job.get("executables", []):
                        raise ValueError("Choose an executable reported by the build output.")
                    slug = project["slug"] + "-" + project["commit"][:8]
                    source_output = WORK_ROOT / ("build-" + job_id) / "out"
                    destination = APPS_ROOT / slug
                    if destination.exists():
                        shutil.rmtree(destination)
                    shutil.copytree(source_output, destination, symlinks=False)
                    binary = destination / entrypoint
                    if not binary.is_file() or not os.access(binary, os.X_OK):
                        shutil.rmtree(destination, ignore_errors=True)
                        raise ValueError("Selected executable is missing after staging.")
                    applications = HOME / ".local/share/applications"
                    applications.mkdir(parents=True, exist_ok=True)
                    desktop = applications / ("devnode-" + slug + ".desktop")
                    exec_value = ("xterm -e " if launch_mode == "terminal" else "") + str(binary)
                    desktop.write_text(
                        "[Desktop Entry]\nType=Application\nName=" + project["name"].replace("\n"," ")[:100] +
                        "\nExec=" + str(binary) + "\nTerminal=false\nCategories=Development;\n",
                        encoding="utf-8",
                    )
                    desktop.chmod(0o644)
                    self.send(200, json_bytes({"installed":True,"name":project["name"],"path":str(destination),"entrypoint":entrypoint,"launch_mode":launch_mode,"persistent":False,"message":"Installed into this RAM session only. It will be removed at reboot."}))
                return
            if path == "/api/software/remove":
                slug = payload.get("slug")
                if not isinstance(slug, str) or not re.fullmatch(r"[a-z0-9-]{1,80}", slug):
                    raise ValueError("Invalid installed application ID.")
                target = APPS_ROOT / slug
                if target.parent != APPS_ROOT or not target.exists():
                    raise ValueError("Application is not installed in the Live session.")
                shutil.rmtree(target)
                desktop = HOME / ".local/share/applications" / ("devnode-" + slug + ".desktop")
                desktop.unlink(missing_ok=True)
                self.send(200, json_bytes({"removed":True,"persistent":False}))
                return
            raise ValueError("Unknown Software Center action.")
        except (ValueError, json.JSONDecodeError) as exc:
            self.send(400, json_bytes({"error":str(exc)}))
        except (RuntimeError, TimeoutError) as exc:
            self.send(500, json_bytes({"error":str(exc)}))

def main() -> None:
    ensure_runtime()
    get_token()
    server = ThreadingHTTPServer((HOST, PORT), Handler)
    server.daemon_threads = True
    print("DevNode01 desktop server listening on http://127.0.0.1:8080", flush=True)
    server.serve_forever()

if __name__ == "__main__":
    main()
