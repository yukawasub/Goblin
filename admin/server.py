from __future__ import annotations

import argparse
import copy
import hashlib
import io
import json
import mimetypes
import os
import re
import shutil
import tempfile
import threading
import time
import urllib.parse
import webbrowser
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Any

from PIL import Image

from validator import validate_data, validate_structure

ADMIN_DIR = Path(__file__).resolve().parent
PROJECT_ROOT = ADMIN_DIR.parent
STATIC_DIR = ADMIN_DIR / "static"
DATA_FILE = PROJECT_ROOT / "content" / "game_data.json"
BACKUP_DIR = PROJECT_ROOT / "content" / "backups"
UPLOAD_DIR = PROJECT_ROOT / "assets" / "uploads"
MAX_UPLOAD_BYTES = 15_000_000
ALLOWED_IMAGE_EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp", ".gif"}
DATA_LOCK = threading.RLock()


def scene_from_event(event: dict[str, Any]) -> dict[str, Any]:
    """Keep the complete node representation; only common CG uses scene inheritance."""
    nodes = copy.deepcopy(event.get("nodes", []))
    default_image = next((node.get("eventCgId", "") for node in nodes if node.get("eventCgId")), "")
    for node in nodes:
        if node.get("eventCgId") == default_image:
            node.pop("eventCgId", None)
    return {"id": f"scene_{event['id']}", "eventId": event["id"],
            "displayName": event.get("displayName", event["id"]),
            "eventImageId": default_image, "lines": nodes}


def scene_nodes(scene: dict[str, Any], existing: list[dict[str, Any]], speaker: str) -> list[dict[str, Any]]:
    """Migrate legacy text-only lines once, without renumbering authored node IDs."""
    existing_by_id = {node.get("id"): node for node in existing}
    used = {line.get("id") for line in scene.get("lines", []) if line.get("id")}
    lines, nodes = [], []
    for index, source_line in enumerate(scene.get("lines", [])):
        legacy = not source_line.get("id")
        prior = existing_by_id.get(source_line.get("id"), {})
        if legacy and index < len(existing):
            prior = existing[index]
        line = copy.deepcopy(prior) if legacy else {}
        line.update(copy.deepcopy(source_line))
        # Legacy editors stored a shared CG on every generated node. Preserve
        # differing per-line CGs, but keep shared CGs editable through the scene.
        if legacy and "eventCgId" not in source_line and line.get("eventCgId") == scene.get("eventImageId", ""):
            line.pop("eventCgId", None)
        if not line.get("id"):
            sequence = index + 1
            while f"node_{sequence:02d}" in used:
                sequence += 1
            line["id"] = f"node_{sequence:02d}"
        used.add(line["id"])
        line.setdefault("speaker", speaker)
        line.setdefault("text", "")
        lines.append(line)
        node = copy.deepcopy(line)
        node.setdefault("eventCgId", scene.get("eventImageId", ""))
        nodes.append(node)
    scene["lines"] = lines
    return nodes


def reconcile_event_edits(data: dict[str, Any], previous: dict[str, Any]) -> None:
    """Honor direct event edits when its character scene was left untouched."""
    old_events = {event["id"]: event for event in previous.get("events", [])}
    events = {event["id"]: event for event in data.get("events", [])}
    old_characters = {character["id"]: character for character in previous.get("characters", [])}
    for character in data.get("characters", []):
        old_scenes = {scene.get("eventId"): scene for scene in old_characters.get(character["id"], {}).get("eventScenes", [])}
        for scene in character.get("eventScenes", []):
            event_id = scene.get("eventId")
            event, old_event, old_scene = events.get(event_id), old_events.get(event_id), old_scenes.get(event_id)
            if event is None or old_event is None or old_scene is None:
                continue
            if event.get("nodes") != old_event.get("nodes") and scene.get("lines") == old_scene.get("lines") and scene.get("eventImageId") == old_scene.get("eventImageId"):
                adapted = scene_from_event(event)
                scene["lines"], scene["eventImageId"] = adapted["lines"], adapted["eventImageId"]
            if event.get("displayName") != old_event.get("displayName") and scene.get("displayName") == old_scene.get("displayName"):
                scene["displayName"] = event["displayName"]


def normalize_character_schema(data: dict[str, Any]) -> dict[str, Any]:
    """Publish the character-owned schema while retaining runtime compatibility fields."""
    events = {str(item.get("id", "")): item for item in data.get("events", [])}
    encounters = {str(item.get("characterId", "")): item for item in data.get("explorationEvents", []) if item.get("characterId")}
    default_actions = [
        {"id": "action_a", "displayName": "行動A", "default": {"eventId": "event_action_a_default", "conditionDeltas": {"ze": 30, "kai": 10, "hara": 10}}, "zeMax": {"eventId": "event_action_a_ze_max", "conditionDeltas": {"ze": 0, "kai": 20, "hara": 10}}, "kaiMax": {"eventId": "event_action_a_kai_max", "conditionDeltas": {"ze": 20, "kai": 0, "hara": 10}}},
        {"id": "action_b", "displayName": "行動B", "default": {"eventId": "event_action_b_default", "conditionDeltas": {"ze": 10, "kai": 30, "hara": 10}}, "zeMax": {"eventId": "event_action_b_ze_max", "conditionDeltas": {"ze": 0, "kai": 25, "hara": 12}}, "kaiMax": {"eventId": "event_action_b_kai_max", "conditionDeltas": {"ze": 25, "kai": 0, "hara": 12}}},
        {"id": "action_c", "displayName": "行動C", "default": {"eventId": "event_action_c_default", "conditionDeltas": {"ze": 10, "kai": 10, "hara": 35}}, "zeMax": {"eventId": "event_action_c_ze_max", "conditionDeltas": {"ze": 0, "kai": 15, "hara": 40}}, "kaiMax": {"eventId": "event_action_c_kai_max", "conditionDeltas": {"ze": 15, "kai": 0, "hara": 40}}},
    ]
    for character in data.get("characters", []):
        presentation = character.setdefault("presentation", {
            "standingImageId": character.get("imageId", "character_01"),
            "battleImageId": character.get("battleImageId", character.get("imageId", "character_01")),
            "halfHpImageId": character.get("damagedBattleImageId", ""),
            "cutinImageId": character.get("cutinImageId", "cutin_01"),
        })
        character["imageId"] = presentation.get("standingImageId", character.get("imageId", "character_01"))
        character["battleImageId"] = presentation.get("battleImageId", character["imageId"])
        character["damagedBattleImageId"] = presentation.get("halfHpImageId", "")
        character["cutinImageId"] = presentation.get("cutinImageId", "cutin_01")
        if not character.get("eventScenes"):
            owned_ids = list(dict.fromkeys([
                *character.get("eventIds", []),
                *[event_id for event_id, event in events.items() if event.get("characterId") == character.get("id")],
            ]))
            character["eventScenes"] = [scene_from_event(events[event_id]) for event_id in owned_ids if event_id in events]
        if "encounter" not in character:
            source = encounters.get(str(character.get("id", "")))
            character["encounter"] = ({
                "enabled": True,
                "stageId": source.get("stageId", ""),
                "condition": source.get("condition", {}),
                "eventId": source.get("eventId", ""),
                "battleId": source.get("battleId", ""),
            } if source else {"enabled": False, "stageId": "", "condition": {}, "eventId": "", "battleId": ""})
        if character.get("characterType") == "recruitable_character":
            actions = character.get("characterActions")
            if actions is None:
                actions = json.loads(json.dumps(default_actions, ensure_ascii=False))
                character["characterActions"] = actions
            for action_index, action in enumerate(actions):
                action_id = ("action_a", "action_b", "action_c")[action_index]
                action["id"] = action_id
                action.setdefault("displayName", f"行動{'ABC'[action_index]}")
                for variant, variant_label in (("default", "通常"), ("zeMax", "ZE最大"), ("kaiMax", "KAI最大")):
                    variant_data = action.setdefault(variant, {"eventId": "", "conditionDeltas": {"ze": 0, "kai": 0, "hara": 0}})
                    variant_data.setdefault("conditionDeltas", {"ze": 0, "kai": 0, "hara": 0})
                    previous_id = str(variant_data.get("eventId", ""))
                    variant_slug = {"default": "default", "zeMax": "ze_max", "kaiMax": "kai_max"}[variant]
                    owned_id = f"room_{character.get('id')}_{action_id}_{variant_slug}"
                    scene = next((item for item in character["eventScenes"] if item.get("eventId") == owned_id), None)
                    source_scene = next((item for item in character["eventScenes"] if item.get("eventId") == previous_id), None)
                    source_event = events.get(previous_id, {})
                    if scene is None:
                        scene = copy.deepcopy(source_scene) if source_scene else (scene_from_event(source_event) if source_event else {
                            "displayName": f"{character.get('displayName')} / {action.get('displayName')} / {variant_label}",
                            "eventImageId": "event_cg_01", "lines": [],
                        })
                        scene.update({"id": f"scene_{owned_id}", "eventId": owned_id})
                        if not scene.get("lines"):
                            scene["lines"] = [{"speaker": character.get("displayName"), "text": f"{action.get('displayName')}のイベント"}]
                        character["eventScenes"].append(scene)
                    variant_data["eventId"] = owned_id
                    owned_event = events.get(owned_id)
                    if owned_event is None:
                        owned_event = copy.deepcopy(source_event)
                        owned_event.update({
                            "id": owned_id, "displayName": scene.get("displayName", owned_id), "type": "character_event",
                            "characterId": character.get("id"),
                            "nodes": scene_nodes(scene, source_event.get("nodes", []), character.get("displayName", "")),
                        })
                        owned_event.setdefault("priority", 10)
                        owned_event.setdefault("condition", {"type": "flag", "id": "tutorial_completed", "value": True})
                        owned_event.setdefault("effects", {})["conditionDeltas"] = copy.deepcopy(variant_data.get("conditionDeltas", {}))
                        data.setdefault("events", []).append(owned_event)
                        events[owned_id] = owned_event
                    else:
                        owned_event["displayName"] = scene.get("displayName", owned_event.get("displayName", owned_id))
                        owned_event["type"] = "character_event"
                        owned_event["characterId"] = character.get("id")
                        if not owned_event.get("condition"):
                            owned_event["condition"] = {"type": "flag", "id": "tutorial_completed", "value": True}
                        owned_event.setdefault("effects", {})["conditionDeltas"] = variant_data.get("conditionDeltas", {})
                        owned_event["nodes"] = scene_nodes(scene, owned_event.get("nodes", []), character.get("displayName", ""))
        for scene in character.get("eventScenes", []):
            event_id = scene.get("eventId", "")
            if not event_id:
                continue  # Validation reports the precise authoring field.
            event = events.get(event_id)
            if event is None:
                event = {"id": event_id, "displayName": scene.get("displayName", event_id), "type": "external_event", "nodes": []}
                data.setdefault("events", []).append(event)
                events[event_id] = event
            event["displayName"] = scene.get("displayName", event.get("displayName", event_id))
            event["nodes"] = scene_nodes(scene, event.get("nodes", []), character.get("displayName", ""))
    return data


def load_data() -> dict[str, Any]:
    return normalize_character_schema(json.loads(DATA_FILE.read_text(encoding="utf-8")))


def load_snapshot() -> tuple[dict[str, Any], str]:
    raw = DATA_FILE.read_bytes()
    return normalize_character_schema(json.loads(raw)), hashlib.sha256(raw).hexdigest()


def json_bytes(payload: Any) -> bytes:
    return json.dumps(payload, ensure_ascii=False, indent=2).encode("utf-8")


def store_image_upload(body: bytes, extension: str, requested_id: str) -> tuple[str, Path]:
    # Reserve across all extensions, including uploads still in an unsaved draft.
    with DATA_LOCK:
        existing_ids = {str(item.get("id", "")) for item in load_data().get("assets", [])}
        if UPLOAD_DIR.exists():
            existing_ids.update(path.stem for path in UPLOAD_DIR.iterdir() if path.is_file())
        asset_id, suffix = requested_id, 2
        while asset_id in existing_ids:
            asset_id = f"{requested_id}_{suffix}"
            suffix += 1
        UPLOAD_DIR.mkdir(parents=True, exist_ok=True)
        destination = UPLOAD_DIR / f"{asset_id}{extension}"
        fd, temp_name = tempfile.mkstemp(prefix="upload.", suffix=".tmp", dir=str(UPLOAD_DIR))
        try:
            with os.fdopen(fd, "wb") as stream:
                stream.write(body)
                stream.flush()
                os.fsync(stream.fileno())
            os.replace(temp_name, destination)
        finally:
            if os.path.exists(temp_name):
                os.unlink(temp_name)
        return asset_id, destination


class Handler(BaseHTTPRequestHandler):
    server_version = "GoblinConfig/1.0"

    def log_message(self, fmt: str, *args: Any) -> None:
        print(f"[CONFIG] {self.address_string()} {fmt % args}", flush=True)

    def send_json(self, status: int, payload: Any) -> None:
        body = json_bytes(payload)
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def send_file(self, path: Path) -> None:
        if not path.is_file():
            self.send_error(404)
            return
        body = path.read_bytes()
        mime, _ = mimetypes.guess_type(path.name)
        self.send_response(200)
        self.send_header("Content-Type", mime or "application/octet-stream")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def read_json(self) -> Any:
        length = int(self.headers.get("Content-Length", "0"))
        if length > 5_000_000:
            raise ValueError("リクエストが大きすぎます")
        return json.loads(self.rfile.read(length).decode("utf-8"))

    def read_image_upload(self) -> tuple[bytes, str, str, int, int]:
        length = int(self.headers.get("Content-Length", "0"))
        if length <= 0 or length > MAX_UPLOAD_BYTES:
            raise ValueError("画像は1バイト以上15MB以下にしてください")
        original_name = urllib.parse.unquote(self.headers.get("X-Filename", "upload.png"))
        extension = Path(original_name).suffix.lower()
        if extension not in ALLOWED_IMAGE_EXTENSIONS:
            raise ValueError("PNG / JPG / WEBP / GIFのみ追加できます")
        body = self.rfile.read(length)
        with Image.open(io.BytesIO(body)) as image:
            image.verify()
        with Image.open(io.BytesIO(body)) as image:
            width, height = image.size
            extension = {"PNG": ".png", "JPEG": ".jpg", "WEBP": ".webp", "GIF": ".gif"}.get(image.format, "")
            if not extension:
                raise ValueError("PNG / JPG / WEBP / GIFの実画像だけを追加できます")
        base = re.sub(r"[^a-zA-Z0-9_-]+", "_", Path(original_name).stem).strip("_").lower() or "image"
        asset_id = re.sub(r"[^a-z0-9_]+", "_", self.headers.get("X-Asset-Id", base).lower()).strip("_")[:96] or "image"
        return body, extension, asset_id, width, height

    def do_GET(self) -> None:  # noqa: N802
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path == "/api/health":
            self.send_json(200, {"ok": True, "dataFile": str(DATA_FILE), "pid": os.getpid()})
            return
        if parsed.path == "/api/data":
            try:
                with DATA_LOCK:
                    data, revision = load_snapshot()
                self.send_json(200, {"ok": True, "data": data, "revision": revision})
            except Exception as exc:  # pragma: no cover - surfaced to UI
                self.send_json(500, {"ok": False, "error": str(exc)})
            return
        if parsed.path.startswith("/asset/"):
            relative = urllib.parse.unquote(parsed.path[len("/asset/"):])
            candidate = (PROJECT_ROOT / relative).resolve()
            try:
                candidate.relative_to(PROJECT_ROOT.resolve())
            except ValueError:
                self.send_error(403)
                return
            self.send_file(candidate)
            return
        static_name = "index.html" if parsed.path in ("", "/") else parsed.path.lstrip("/")
        candidate = (STATIC_DIR / static_name).resolve()
        try:
            candidate.relative_to(STATIC_DIR.resolve())
        except ValueError:
            self.send_error(403)
            return
        self.send_file(candidate)

    def do_POST(self) -> None:  # noqa: N802
        if self.path == "/api/assets/upload":
            try:
                body, extension, requested_id, width, height = self.read_image_upload()
                asset_id, destination = store_image_upload(body, extension, requested_id)
                asset_type = self.headers.get("X-Asset-Type", "character")
                if asset_type not in {"character", "map", "event_cg", "cutin", "ui_mockup"}:
                    asset_type = "character"
                self.send_json(201, {"ok": True, "asset": {
                    "id": asset_id,
                    "displayName": urllib.parse.unquote(self.headers.get("X-Display-Name", asset_id)),
                    "type": asset_type,
                    "path": destination.relative_to(PROJECT_ROOT).as_posix(),
                    "width": width,
                    "height": height,
                    "alt": asset_id,
                }})
            except Exception as exc:
                self.send_json(400, {"ok": False, "error": str(exc)})
            return
        if self.path == "/api/validate":
            try:
                payload = self.read_json()
                errors = validate_data(payload, PROJECT_ROOT)
                self.send_json(200, {"ok": not errors, "errors": errors})
            except Exception as exc:
                self.send_json(400, {"ok": False, "errors": [{"path": "$", "message": str(exc), "id": ""}]})
            return
        if self.path == "/api/shutdown":
            self.send_json(200, {"ok": True})
            threading.Thread(target=self.server.shutdown, daemon=True).start()
            return
        self.send_error(404)

    def do_PUT(self) -> None:  # noqa: N802
        if self.path != "/api/data":
            self.send_error(404)
            return
        try:
            payload = self.read_json()
            errors = validate_structure(payload)
            if errors:
                self.send_json(422, {"ok": False, "errors": errors})
                return
            expected_revision = self.headers.get("If-Match", "").strip('"')
            if not expected_revision:
                self.send_json(428, {"ok": False, "errors": [{"path": "$", "id": "", "message": "保存前にデータを読み込んでください。更新情報がありません。"}]})
                return
            with DATA_LOCK:
                previous, current_revision = load_snapshot()
                if expected_revision != current_revision:
                    self.send_json(409, {"ok": False, "revision": current_revision, "errors": [{"path": "$", "id": "", "message": "別の画面または外部ツールで更新されています。下書きを書き出してから最新版を読み込み、変更を確認してください。"}]})
                    return
                reconcile_event_edits(payload, previous)
                payload = normalize_character_schema(payload)
                errors = validate_data(payload, PROJECT_ROOT)
                if errors:
                    self.send_json(422, {"ok": False, "errors": errors})
                    return
                payload["meta"]["updatedAt"] = datetime.now(timezone.utc).astimezone().isoformat(timespec="seconds")
                encoded = json_bytes(payload) + b"\n"
                # Verify the exact bytes before publishing. A read failure must
                # never leave a failed validation as the published document.
                verified = json.loads(encoded)
                if validate_data(verified, PROJECT_ROOT):
                    raise RuntimeError("保存データの再検証に失敗しました")
                BACKUP_DIR.mkdir(parents=True, exist_ok=True)
                stamp = datetime.now().strftime("%Y%m%d-%H%M%S-%f")
                backup = BACKUP_DIR / f"game_data.{stamp}.json"
                shutil.copy2(DATA_FILE, backup)
                fd, temp_name = tempfile.mkstemp(prefix="game_data.", suffix=".tmp", dir=str(DATA_FILE.parent))
                try:
                    with os.fdopen(fd, "wb") as stream:
                        stream.write(encoded)
                        stream.flush()
                        os.fsync(stream.fileno())
                    os.replace(temp_name, DATA_FILE)
                finally:
                    if os.path.exists(temp_name):
                        os.unlink(temp_name)
                self.send_json(200, {"ok": True, "data": verified, "revision": hashlib.sha256(encoded).hexdigest(), "backup": str(backup.relative_to(PROJECT_ROOT))})
        except (ValueError, TypeError) as exc:
            self.send_json(400, {"ok": False, "errors": [{"path": "$", "message": str(exc), "id": ""}]})
        except Exception as exc:
            self.send_json(500, {"ok": False, "errors": [{"path": "$", "message": str(exc), "id": ""}]})


def main() -> int:
    parser = argparse.ArgumentParser(description="Gobiln Game Config management server")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=4173)
    parser.add_argument("--no-browser", action="store_true")
    args = parser.parse_args()
    server = ThreadingHTTPServer((args.host, args.port), Handler)
    url = f"http://{args.host}:{args.port}/"
    print(f"CONFIG_READY {url}", flush=True)
    if not args.no_browser:
        threading.Thread(target=lambda: (time.sleep(0.5), webbrowser.open(url)), daemon=True).start()
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()
    print("CONFIG_STOPPED", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
