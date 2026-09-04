# Goblin Game

Godot 4で開発している、データ駆動型のターン制ゲームプロトタイプです。

ゲーム内コンテンツは `content/game_data.json` に集約され、キャラクター、イベント、ステージ、解放条件、バトル、Room行動を管理画面から編集できます。

## 起動

- ゲーム: `start_game.bat`
- 管理画面: `start_admin.bat`

Godot 4.xとPython 3が必要です。Godotは `tools/godot/` に配置するか、`GODOT_PATH`を設定してください。

## テスト

- 基本MVP回帰テスト: `test_mvp.bat`
- 全進行テスト: `test_mvp_full_progression.bat`
- 視覚的な全進行テスト: `visual_test_mvp_full_progression.bat`

詳しい仕様は `docs/GAME_SPEC.md` および `docs/CAMPAIGN_DATA_SPEC_V2.md` を参照してください。
