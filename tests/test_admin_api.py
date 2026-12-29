from __future__ import annotations

import hashlib
import copy
import json
import sys
import tempfile
import threading
import time
import urllib.error
import urllib.request
from http.server import ThreadingHTTPServer
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ADMIN = ROOT / "admin"
DATA_FILE = ROOT / "content" / "game_data.json"
PORT = 4175
BASE = f"http://127.0.0.1:{PORT}"
REVISION = ""
sys.path.insert(0, str(ADMIN))

from validator import validate_data  # noqa: E402
import server as admin_server  # noqa: E402


def request(path: str, method: str = "GET", payload=None, revision=None):
    body = None if payload is None else json.dumps(payload, ensure_ascii=False).encode("utf-8")
    req = urllib.request.Request(
        BASE + path,
        data=body,
        method=method,
        headers={"Content-Type": "application/json", **({"If-Match": REVISION if revision is None else revision} if method == "PUT" else {})} if body is not None else {},
    )
    try:
        # This is an integrity test, not a five-second storage performance SLA.
        with urllib.request.urlopen(req, timeout=30) as response:
            return response.status, json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as exc:
        return exc.code, json.loads(exc.read().decode("utf-8"))


def request_bytes(path: str, body: bytes, headers: dict[str, str]):
    req = urllib.request.Request(BASE + path, data=body, method="POST", headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=30) as response:
            return response.status, json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as exc:
        return exc.code, json.loads(exc.read().decode("utf-8"))


def digest() -> str:
    return hashlib.sha256(DATA_FILE.read_bytes()).hexdigest()


def main() -> int:
    global DATA_FILE, BASE, REVISION
    canonical_file = DATA_FILE
    canonical_digest = digest()
    original = json.loads(DATA_FILE.read_text(encoding="utf-8"))
    errors = validate_data(original, ROOT)
    assert not errors, errors
    assert original["settings"]["debugToolsEnabled"] is (original["settings"].get("campaign", {}).get("version", 0) < 4)
    asset_ids = {asset["id"] for asset in original["assets"]}
    assert original["settings"]["worldMapImageId"] in asset_ids
    assert original["settings"]["hideoutBackgroundImageId"] in asset_ids
    for stage in original["stages"]:
        assert len(stage.get("progressImageIds", [])) == 3
        assert len(set(stage["progressImageIds"])) == 3
        assert stage["mapImageId"] == stage["progressImageIds"][0]
        assert all(image_id in asset_ids for image_id in stage["progressImageIds"])
    rumor_events = [event for event in original["events"] if event["id"] in {"event_rumor_tavern", "event_info_noble_lady"}]
    assert len(rumor_events) == (1 if original["settings"].get("campaign", {}).get("version", 0) >= 4 else 2)
    assert all(event["nodes"][0].get("eventCgId") == "npc_rumor_scene" for event in rumor_events)
    event_ids = {event["id"] for event in original["events"]}
    hara_characters = [character for character in original["characters"] if character.get("haraGeneration")]
    assert len(hara_characters) == (13 if original["settings"].get("campaign", {}).get("version", 0) >= 4 else 17)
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
    assert original["settings"]["initialGoblins"] * normal["hpPerGoblin"] == (15 if original["settings"].get("campaign", {}).get("version", 0) >= 4 else 50)
    assert ((21 + normal["hpPerGoblin"] - 1) // normal["hpPerGoblin"]) * normal["attackPerGoblin"] == 10

    # All writes, backups, and uploads are isolated; real content and existing
    # editor sessions remain untouched, even if an assertion fails.
    (ROOT / "work").mkdir(exist_ok=True)
    temporary = tempfile.TemporaryDirectory(prefix="admin_api_", dir=ROOT / "work")
    test_root = Path(temporary.name)
    DATA_FILE = test_root / "game_data.json"
    DATA_FILE.write_bytes(canonical_file.read_bytes())
    admin_server.DATA_FILE = DATA_FILE
    admin_server.BACKUP_DIR = test_root / "backups"
    admin_server.UPLOAD_DIR = test_root / "uploads"
    http_server = ThreadingHTTPServer(("127.0.0.1", 0), admin_server.Handler)
    BASE = f"http://127.0.0.1:{http_server.server_address[1]}"
    thread = threading.Thread(target=http_server.serve_forever, daemon=True)
    thread.start()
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
        REVISION = loaded["revision"]
        assert REVISION == digest()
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
        assert hashlib.sha256((ROOT / result["backup"]).read_bytes()).hexdigest() == canonical_digest
        stale_revision = REVISION
        REVISION = result["revision"]
        saved = json.loads(DATA_FILE.read_text(encoding="utf-8"))
        assert not validate_data(saved, ROOT)
        before = digest()
        status, rejected = request("/api/data", "PUT", saved, revision=stale_revision)
        assert status == 409 and rejected["errors"]
        assert digest() == before, "A stale editor overwrote published content"
        status, rejected = request("/api/data", "PUT", saved, revision="")
        assert status == 428 and digest() == before

        # Two tabs saving different drafts from the same revision cannot both win.
        first, second = copy.deepcopy(saved), copy.deepcopy(saved)
        first["meta"]["contentVersion"] += ".author_a"
        second["meta"]["contentVersion"] += ".author_b"
        with ThreadPoolExecutor(max_workers=2) as pool:
            futures = [pool.submit(request, "/api/data", "PUT", candidate, REVISION) for candidate in (first, second)]
            outcomes = [future.result() for future in futures]
        assert sorted(status for status, _ in outcomes) == [200, 409]
        _, loaded = request("/api/data")
        saved, REVISION = loaded["data"], loaded["revision"]

        # A scene round trip retains stable IDs, individual CG, and extension data.
        character = next(item for item in saved["characters"] if item.get("characterType") == "recruitable_character")
        scene_id = character["characterActions"][0]["default"]["eventId"]
        scene = next(item for item in character["eventScenes"] if item["eventId"] == scene_id)
        scene["lines"] = [{"id": "authored_opening", "speaker": "案内", "text": "保存を確認します。",
                           "eventCgId": saved["assets"][0]["id"], "speakerImageId": saved["assets"][1]["id"],
                           "voiceCue": "review_01", "actions": [{"type": "set_flag", "id": "author_test", "value": True}]}]
        expected_nodes = copy.deepcopy(scene["lines"])
        status, result = request("/api/data", "PUT", saved)
        assert status == 200, result
        saved, REVISION = result["data"], result["revision"]
        actual_event = next(item for item in saved["events"] if item["id"] == scene_id)
        assert actual_event["nodes"] == expected_nodes
        actual_event["nodes"][0]["text"] = "イベント一覧からの更新を確認します。"
        status, result = request("/api/data", "PUT", saved)
        assert status == 200, result
        saved, REVISION = result["data"], result["revision"]
        assert next(item for item in saved["events"] if item["id"] == scene_id)["nodes"][0]["text"] == actual_event["nodes"][0]["text"]

        malformed = copy.deepcopy(saved)
        malformed["characters"][0]["characterActions"] = []
        before = digest()
        status, rejected = request("/api/data", "PUT", malformed)
        assert status == 422 and digest() == before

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
        with ThreadPoolExecutor(max_workers=2) as pool:
            futures = [pool.submit(request_bytes, "/api/assets/upload", source_image.read_bytes(), {
                "Content-Type": "image/png", "X-Filename": filename,
                "X-Asset-Id": "Studio-CG", "X-Asset-Type": "event_cg",
            }) for filename in ("studio-a.png", "studio-b.jpg")]
            uploads = [future.result() for future in futures]
        assert all(status == 201 for status, _ in uploads)
        uploaded_assets = [result["asset"] for _, result in uploads]
        assert {asset["id"] for asset in uploaded_assets} == {"studio_cg", "studio_cg_2"}
        assert all(asset["path"].endswith(".png") for asset in uploaded_assets)
        candidate = copy.deepcopy(saved)
        candidate["assets"].extend(uploaded_assets)
        assert not validate_data(candidate, ROOT), "Upload IDs must be valid before the draft can be saved"
        print("ADMIN_API_TEST_PASS")
        print("INVALID_SAVE_PROTECTION_PASS")
        print("ATOMIC_BACKUP_SAVE_PASS")
        print("BATTLE_FORMULA_TEST_PASS")
        print("IMAGE_UPLOAD_TEST_PASS")
        print("CHARACTER_OWNED_ROOM_ACTION_TEST_PASS")
        print("CHARACTER_EVENT_IMAGE_VIEWER_DATA_TEST_PASS")
        print("DUAL_ENDING_CONFIG_TEST_PASS")
        print("CONCURRENT_SAVE_PROTECTION_PASS")
        print("ISOLATED_CANONICAL_CONTENT_TEST_PASS")
        print("LOSSLESS_SCENE_AND_DIRECT_EVENT_ROUNDTRIP_PASS")
        print("CONCURRENT_UPLOAD_ID_RESERVATION_PASS")
        return 0
    finally:
        http_server.shutdown()
        http_server.server_close()
        thread.join(timeout=5)
        temporary.cleanup()
        DATA_FILE = canonical_file
        admin_server.DATA_FILE = canonical_file
        admin_server.BACKUP_DIR = ROOT / "content" / "backups"
        admin_server.UPLOAD_DIR = ROOT / "assets" / "uploads"
        assert digest() == canonical_digest, "API tests changed canonical game content"


if __name__ == "__main__":
    raise SystemExit(main())
