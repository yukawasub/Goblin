# Goblin Game

Godot 4で開発している、データ駆動型のターン制ゲームプロトタイプです。

v4では、指定の13キャラクターによるキャンペーンへ再編しました。巣穴のHARAイベントで部隊を増やし、特殊能力で地域を開き、戦術を選んで城を攻略します。CG中心の画面、戦闘演出、制作スタジオ、BGM・SEは引き続き利用できます。

**v4は「ゲーム開始」から開始してください。** 旧セーブを残したまま、専用の `save_campaign_v4.json` に保存します。旧キャンペーンからの進行引き継ぎは行いません。

現在の編成・調整数値・管理方法は [v4キャンペーン仕様と検証結果](docs/CAMPAIGN_DATA_SPEC_V4.md) を参照してください。

変更内容と制作手順は [v3更新ガイド](docs/MAJOR_UPDATE_V3.md) を参照してください。

ゲーム内コンテンツは `content/game_data.json` に集約され、キャラクター、イベント、ステージ、解放条件、バトル、Room行動を管理画面から編集できます。

## 起動

- ゲーム: `start_game.bat`
- 管理画面: `start_admin.bat`

Godot 4.xとPython 3が必要です。Godotは `tools/godot/` に配置するか、`GODOT_PATH`を設定してください。

## テスト

- 全体回帰テスト（v4進行と旧機能の互換確認）: `test_major_update.bat`
- 基本MVP回帰テスト: `test_mvp.bat`
- 全進行テスト: `test_mvp_full_progression.bat`
- 視覚的な全進行テスト: `visual_test_mvp_full_progression.bat`

詳しい仕様は `docs/GAME_SPEC.md` および `docs/CAMPAIGN_DATA_SPEC_V4.md` を参照してください。v2の編成は過去仕様です。
