"""Neutral authoring regressions. These tests never write published content."""
from __future__ import annotations

import copy
import importlib.util
import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "admin"))

from server import normalize_character_schema, reconcile_event_edits  # noqa: E402
from validator import validate_data, validate_structure  # noqa: E402


class AuthoringIntegrityTests(unittest.TestCase):
    def test_campaign_balance_rejects_invalid_counts(self):
        for invalid in (0, -2, 1.5):
            data = copy.deepcopy(self.normalized)
            data["settings"]["battle"]["defeatLossCount"] = invalid
            data["battles"][0]["recommendedGoblins"] = invalid
            paths = {e["path"] for e in validate_data(data, ROOT)}
            self.assertIn("$.settings.battle.defeatLossCount", paths)
            self.assertIn("$.battles[0].recommendedGoblins", paths)

    def test_audio_settings_reject_missing_files_and_invalid_volume(self):
        for field, invalid in (("volume", -0.1), ("volume", 2), ("seVolume", 2), ("battlePath", "assets/../outside.wav"), ("explorationPath", "assets/audio/missing.wav"), ("hideoutPath", "assets/audio/missing.wav"), ("eventPath", "assets/audio/missing.wav"), ("endingPath", "assets/audio/missing.wav")):
            data = copy.deepcopy(self.normalized)
            data["settings"]["audio"][field] = invalid
            self.assertTrue(any(e["path"] == f"$.settings.audio.{field}" for e in validate_data(data, ROOT)))

    def test_enemy_rhythm_multipliers_have_safe_bounds(self):
        for field, invalid in (("enemyPressureMultiplier", 0.5), ("enemyPressureMultiplier", 4), ("enemyRecoveryMultiplier", -1), ("enemyRecoveryMultiplier", 2)):
            data = copy.deepcopy(self.normalized)
            data["settings"]["battle"][field] = invalid
            self.assertTrue(any(e["path"] == f"$.settings.battle.{field}" for e in validate_data(data, ROOT)))

    def test_menu_labels_are_not_mistaken_for_root_collections(self):
        data = copy.deepcopy(self.normalized)
        data["settings"]["presentation"] = {"title": "表示確認", "subtitle": "", "menuLabels": {"rooms": "キャラクター一覧", "map": "地域", "gallery": "回想"}}
        self.assertEqual(validate_data(data, ROOT), [])
        data["rooms"] = "not an array"
        self.assertTrue(any(e["path"] == "$.rooms" for e in validate_structure(data)))

    @classmethod
    def setUpClass(cls):
        cls.original = json.loads((ROOT / "content" / "game_data.json").read_text(encoding="utf-8"))
        cls.normalized = normalize_character_schema(copy.deepcopy(cls.original))

    def fixture(self):
        data = copy.deepcopy(self.normalized)
        character = next(c for c in data["characters"] if c.get("characterType") == "recruitable_character")
        event_id = character["characterActions"][0]["default"]["eventId"]
        scene = next(s for s in character["eventScenes"] if s["eventId"] == event_id)
        event = next(e for e in data["events"] if e["id"] == event_id)
        image_ids = [a["id"] for a in data["assets"]]
        return data, character, scene, event, image_ids

    def test_legacy_line_migration_preserves_authored_node_fields(self):
        data, character, scene, event, images = self.fixture()
        scene["eventImageId"] = images[0]
        authored = [
            {"id": "opening", "speaker": "案内", "text": "準備を確認します。", "eventCgId": images[0],
             "speakerImageId": images[1], "nextNodeId": "closing", "actions": [{"type": "set_flag", "id": "checked", "value": True}],
             "voiceCue": "opening_01", "editorNotes": {"reviewed": True}},
            {"id": "closing", "speaker": "案内", "text": "準備が完了しました。", "eventCgId": images[2]},
        ]
        event["nodes"] = copy.deepcopy(authored)
        event["effects"]["authorExtension"] = {"value": 7}
        scene["lines"] = [{"speaker": n["speaker"], "text": n["text"]} for n in authored]
        normalize_character_schema(data)
        self.assertEqual(event["nodes"], authored)
        self.assertEqual(event["effects"]["authorExtension"], {"value": 7})
        self.assertNotIn("eventCgId", scene["lines"][0])
        self.assertEqual(scene["lines"][1]["eventCgId"], images[2])
        self.assertEqual(normalize_character_schema(copy.deepcopy(data)), data)
        self.assertFalse(validate_data(data, ROOT))

    def test_default_cg_edits_keep_per_line_override_and_explicit_clear(self):
        data, _, scene, event, images = self.fixture()
        scene["eventImageId"] = images[0]
        scene["lines"] = [
            {"id": "inherited", "speaker": "案内", "text": "共通画像"},
            {"id": "override", "speaker": "案内", "text": "個別画像", "eventCgId": images[1]},
            {"id": "cleared", "speaker": "案内", "text": "画像なし", "eventCgId": ""},
        ]
        normalize_character_schema(data)
        scene["eventImageId"] = images[2]
        normalize_character_schema(data)
        self.assertEqual([n["eventCgId"] for n in event["nodes"]], [images[2], images[1], ""])
        self.assertEqual([n["id"] for n in event["nodes"]], ["inherited", "override", "cleared"])

    def test_direct_event_edit_survives_unchanged_owned_scene(self):
        data, _, scene, event, images = self.fixture()
        previous = copy.deepcopy(data)
        authored = [{"id": "revised", "speaker": "案内", "text": "更新後の文章", "eventCgId": images[1],
                     "speakerImageId": images[2], "authorExtension": "keep"}]
        event["nodes"] = copy.deepcopy(authored)
        event["displayName"] = "改訂シーン"
        reconcile_event_edits(data, previous)
        normalize_character_schema(data)
        self.assertEqual(event["nodes"], authored)
        self.assertEqual(scene["displayName"], "改訂シーン")

    def test_generic_character_scene_can_create_an_event(self):
        data, character, _, _, images = self.fixture()
        character["eventScenes"].append({"id": "scene_author_test", "eventId": "author_test", "displayName": "確認用シーン",
                                         "eventImageId": images[0], "lines": [{"id": "opening", "speaker": "案内", "text": "確認します。", "voiceCue": "sample"}]})
        normalize_character_schema(data)
        event = next(e for e in data["events"] if e["id"] == "author_test")
        self.assertEqual(event["nodes"][0]["voiceCue"], "sample")
        self.assertEqual(event["nodes"][0]["eventCgId"], images[0])
        self.assertFalse(validate_data(data, ROOT))

    def test_malformed_structures_are_diagnostics(self):
        for key, value in (("characters", {}), ("events", [None]), ("settings", []), ("meta", "invalid")):
            with self.subTest(key=key):
                data = copy.deepcopy(self.original)
                data[key] = value
                self.assertTrue(validate_structure(data))
                self.assertTrue(validate_data(data, ROOT))
        data, character, scene, _, _ = self.fixture()
        character["characterActions"] = []
        self.assertTrue(validate_structure(data))
        character["characterActions"] = copy.deepcopy(self.normalized["characters"][1].get("characterActions", []))
        scene["lines"] = [None]
        self.assertTrue(validate_structure(data))

    def test_node_reference_loop_and_unreachable_diagnostics(self):
        data, _, _, event, _ = self.fixture()
        event["nodes"] = [{"id": "first", "speaker": "案内", "text": "確認", "nextNodeId": "first"},
                          {"id": "unused", "speaker": "案内", "text": "確認"}]
        errors = validate_data(data, ROOT)
        self.assertTrue(any("循環" in e["message"] for e in errors))
        self.assertTrue(any("到達" in e["message"] for e in errors))
        event["nodes"][0]["nextNodeId"] = "missing"
        self.assertTrue(any("存在しない次ノード" in e["message"] for e in validate_data(data, ROOT)))

    def test_duplicate_scene_owner_is_rejected_before_synchronization(self):
        data, character, scene, _, _ = self.fixture()
        character["eventScenes"].append(copy.deepcopy(scene))
        self.assertTrue(any(e["path"].endswith(".eventId") for e in validate_structure(data)))

    def test_optional_presentation_and_tactics_bounds(self):
        data = copy.deepcopy(self.normalized)
        data["settings"]["presentation"] = {"title": "確認用タイトル", "subtitle": "確認用説明", "menuLabels": {"explore": "地域探索"}}
        data["settings"]["battle"].update({"guardDamageMultiplier": 0.55, "guardCounterMultiplier": 0.4, "focusCounterMultiplier": 0.6, "focusAttackMultiplier": 1.8})
        self.assertFalse(validate_data(data, ROOT))
        for field, value in (("guardDamageMultiplier", -0.1), ("guardCounterMultiplier", 1.1), ("focusCounterMultiplier", True), ("focusAttackMultiplier", 5.1)):
            candidate = copy.deepcopy(data)
            candidate["settings"]["battle"][field] = value
            self.assertTrue(any(e["path"] == f"$.settings.battle.{field}" for e in validate_data(candidate, ROOT)))

    @unittest.skipUnless(importlib.util.find_spec("jsonschema"), "Install tests/requirements.txt to check JSON Schema conformance")
    def test_json_schema_accepts_published_and_normalized_content(self):
        import jsonschema
        schema = json.loads((ROOT / "schemas" / "game_data.schema.json").read_text(encoding="utf-8"))
        jsonschema.Draft202012Validator.check_schema(schema)
        validator = jsonschema.Draft202012Validator(schema)
        self.assertEqual(list(validator.iter_errors(self.original)), [])
        self.assertEqual(list(validator.iter_errors(self.normalized)), [])


if __name__ == "__main__":
    unittest.main()
