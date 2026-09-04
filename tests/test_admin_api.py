from __future__ import annotations

import hashlib
import json
import subprocess
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ADMIN = ROOT / "admin"
DATA_FILE = ROOT / "content" / "game_data.json"
PORT = 4175
BASE = f"http://127.0.0.1:{PORT}"
sys.path.insert(0, str(ADMIN))

from validator import validate_data  # noqa: E402


def request(path: str, method: str = "GET", payload=None):
    body = None if payload is None else json.dumps(payload, ensure_ascii=False).encode("utf-8")
    req = urllib.request.Request(
        BASE + path,
        data=body,
        method=method,
        headers={"Content-Type": "application/json"} if body is not None else {},
    )
    try:
        with urllib.request.urlopen(req, timeout=5) as response:
            return response.status, json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as exc:
        return exc.code, json.loads(exc.read().decode("utf-8"))


def request_bytes(path: str, body: bytes, headers: dict[str, str]):
    req = urllib.request.Request(BASE + path, data=body, method="POST", headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=5) as response:
            return response.status, json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as exc:
        return exc.code, json.loads(exc.read().decode("utf-8"))


def digest() -> str:
    return hashlib.sha256(DATA_FILE.read_bytes()).hexdigest()


def main() -> int:
    original = json.loads(DATA_FILE.read_text(encoding="utf-8"))
    errors = validate_data(original, ROOT)
    assert not errors, errors
    assert original["settings"]["debugToolsEnabled"] is True
    asset_ids = {asset["id"] for asset in original["assets"]}
    assert original["settings"]["worldMapImageId"] in asset_ids
    assert original["settings"]["hideoutBackgroundImageId"] in asset_ids
    for stage in original["stages"]:
        assert len(stage.get("progressImageIds", [])) == 3
        assert len(set(stage["progressImageIds"])) == 3
        assert stage["mapImageId"] == stage["progressImageIds"][0]
        assert all(image_id in asset_ids for image_id in stage["progressImageIds"])
    rumor_events = [event for event in original["events"] if event["id"] in {"event_rumor_tavern", "event_info_noble_lady"}]
    assert len(rumor_events) == 2
    assert all(event["nodes"][0].get("eventCgId") == "npc_rumor_scene" for event in rumor_events)
    event_ids = {event["id"] for event in original["events"]}
    hara_characters = [character for character in original["characters"] if character.get("haraGeneration")]
    assert len(hara_characters) == 17
    assert all(character["haraGeneration"].get("maxEventId") in event_ids for character in hara_characters)

    invalid_debug_setting = json.loads(json.dumps(original))
    invalid_debug_setting["settings"]["debugToolsEnabled"] = "true"
    assert any(item["path"] == "$.settings.debugToolsEnabled" for item in validate_data(invalid_debug_setting, ROOT))
    invalid_speaker_image = json.loads(json.dumps(original))
    invalid_speaker_image["events"][0]["nodes"][0]["speakerImageId"] = "missing_speaker_asset"
    assert any(item["path"].endswith(".speakerImageId") for item in validate_data(invalid_speaker_image, ROOT))
    invalid_hara_event = json.loads(json.dumps(original))
    next(character for character in invalid_hara_event["characters"] if character.get("haraGeneration"))["haraGeneration"]["maxEventId"] = "missing_hara_event"
    assert any(item["path"].endswith(".haraGeneration.maxEventId") for item in validate_data(invalid_hara_event, ROOT))
    normal = original["goblinUnits"][0]
    assert original["settings"]["initialGoblins"] * normal["hpPerGoblin"] == 50
    assert ((21 + normal["hpPerGoblin"] - 1) // normal["hpPerGoblin"]) * normal["attackPerGoblin"] == 10

    process = subprocess.Popen(
        [sys.executable, str(ADMIN / "server.py"), "--no-browser", "--port", str(PORT)],
        cwd=ROOT,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        encoding="utf-8",
    )
    try:
        for _ in range(60):
            try:
                status, health = request("/api/health")
                if status == 200 and health.get("ok"):
                    break
            except OSError:
                time.sleep(0.1)
        else:
            raise AssertionError("Config server did not become ready")

        status, loaded = request("/api/data")
        assert status == 200 and loaded["data"]["meta"]["contentVersion"] == original["meta"]["contentVersion"]
        recruitables = [item for item in loaded["data"]["characters"] if item.get("characterType") == "recruitable_character"]
        owned_action_ids = []
        for character in recruitables:
            assert len(character.get("characterActions", [])) == 3
            ids = [action[variant]["eventId"] for action in character["characterActions"] for variant in ("default", "zeMax", "kaiMax")]
            assert all(event_id.startswith(f"room_{character['id']}_") for event_id in ids)
            assert len(ids) == len(set(ids)) == 9
            owned_action_ids.extend(ids)
        assert len(owned_action_ids) == len(set(owned_action_ids)), "Room action events must not be shared across characters"
        event_ids = {item["id"] for item in loaded["data"]["events"]}
        settings = loaded["data"]["settings"]
        assert settings["endingEventId"] in event_ids
        assert settings["allHaraMaxEndingEventId"] in event_ids
        assert settings["endingEventId"] != settings["allHaraMaxEndingEventId"]
        village = next(item for item in recruitables if item["id"] == "village_girl_01")
        viewer_scene_ids = {scene.get("eventId") for scene in village.get("eventScenes", []) if scene.get("eventImageId")}
        assert all(event_id in viewer_scene_ids for event_id in [action[variant]["eventId"] for action in village["characterActions"] for variant in ("default", "zeMax", "kaiMax")])

        invalid = json.loads(json.dumps(original))
        invalid["characters"][1].setdefault("presentation", {})["standingImageId"] = "missing_asset"
        before = digest()
        status, result = request("/api/data", "PUT", invalid)
        assert status == 422 and result["errors"]
        assert digest() == before, "Invalid save changed the published JSON"

        invalid_dispatch = json.loads(json.dumps(original))
        invalid_dispatch["dispatchCharacters"][0]["dispatchCount"] = 0
        dispatch_errors = validate_data(invalid_dispatch, ROOT)
        assert any(error.get("path", "").endswith("dispatchCount") for error in dispatch_errors)

        status, result = request("/api/data", "PUT", original)
        assert status == 200 and result["ok"] and result["backup"]
        assert (ROOT / result["backup"]).is_file()
        saved = json.loads(DATA_FILE.read_text(encoding="utf-8"))
        assert not validate_data(saved, ROOT)

        status, result = request("/api/validate", "POST", saved)
        assert status == 200 and result["ok"]
        source_image = next(ROOT / asset["path"] for asset in saved["assets"] if str(asset["path"]).lower().endswith(".png"))
        status, uploaded = request_bytes("/api/assets/upload", source_image.read_bytes(), {
            "Content-Type": "image/png", "X-Filename": "admin_upload_test.png",
            "X-Display-Name": "Admin Upload Test", "X-Asset-Type": "event_cg",
        })
        assert status == 201 and uploaded["ok"]
        uploaded_path = ROOT / uploaded["asset"]["path"]
        assert uploaded_path.is_file() and uploaded["asset"]["width"] > 0 and uploaded["asset"]["height"] > 0
        uploaded_path.unlink()
        print("ADMIN_API_TEST_PASS")
        print("INVALID_SAVE_PROTECTION_PASS")
        print("ATOMIC_BACKUP_SAVE_PASS")
        print("BATTLE_FORMULA_TEST_PASS")
        print("IMAGE_UPLOAD_TEST_PASS")
        print("CHARACTER_OWNED_ROOM_ACTION_TEST_PASS")
        print("CHARACTER_EVENT_IMAGE_VIEWER_DATA_TEST_PASS")
        print("DUAL_ENDING_CONFIG_TEST_PASS")
        return 0
    finally:
        try:
            request("/api/shutdown", "POST", {})
        except OSError:
            pass
        try:
            output, _ = process.communicate(timeout=5)
        except subprocess.TimeoutExpired:
            process.terminate()
            output, _ = process.communicate(timeout=5)
        if process.returncode not in (0, None):
            print(output)


if __name__ == "__main__":
    raise SystemExit(main())
