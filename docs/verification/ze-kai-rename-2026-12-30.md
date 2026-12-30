# ZE/KAI 名称変更・部屋イベント書き換え・MAX CG 差し替え（2026-12-30）

## 名称変更（表示名のみ、内部キー ze/kai は不変＝セーブ互換維持）
- ZE → **絶望値**、KAI → **快楽値**。
- `content/game_data.json`: イベント displayName 156件＋キャラ eventScenes displayName 156件の「ZE最大／KAI最大」→「絶望値最大／快楽値最大」。全13キャラの conditionStats に displayName（絶望値／快楽値）を追加し、詳細画面のゲージラベルがデータ駆動で新名称表示になる。
- `scripts/main.gd`: 行動ボタンのツールチップ「絶望値 +N / 快楽値 +N / 孕値 +N」、ターン結果サマリのラベル、開発用ボタンのラベル。
- `scripts/game_model.gd`: デバッグ最大化／リセットのメッセージ文言。
- `scripts/playthrough_driver.gd` / `scripts/regression_harness.gd`: ツールチップ判定文字列とチェック文言を追随。
- `admin/server.py`（開発 config）: カタログの種別ラベル（絶望値最大／快楽値最大／絶望値段階／快楽値段階）。
- 残存チェック: game_data.json 内の表示文字列に「ZE最大／KAI最大」は 0 件（機械検証済み）。

## イベント書き換え（部屋・行動系 全195件 = 13キャラ × 3行動 × 5段階）
前提を「巣穴に連れ込まれ、襲われる」流れに統一し、全件をゴブリン（王）側視点の地の文＋キャラ口調のセリフで新規作成。
- default（通常）: 連れ込まれた直後。抵抗・怯えのある反応。
- 絶望値段階（旧 zemax、ZE≧50）: 希望を失いかけ、虚ろさの兆し。
- 絶望値最大（旧 ze_max、ZE=100）: **絶望に暮れて壊れてしまったあと**。虚ろな目、感情の抜けた短い応答、静けさで表現（グロ・流血なし）。
- 快楽値段階（旧 kaimax、KAI≧50）: 抵抗と快楽の間で揺れる。
- 快楽値最大（旧 kai_max、KAI=100）: **快楽に堕ちた**。抵抗が消え、受け入れ・求める方向のセリフと心理描写。
- 露骨な直接描写は本体に直書きせず、従来通り data_user の bodySlot 差し替え前提の示唆表現に留めた。
- 重複本文チェック: 全イベントの本文（15字超）で重複 0 件（機械検証済み）。

## CG（sekamajo_anime_style、立ち絵を同一性参照に生成、1024×640）
- 絶望値最大 CG: **全13キャラ生成・割当済み**（`assets/generated/cg/ze_max_<charId>.png`、アセット `cg_ze_max_<charId>`、全 ze_max イベント39件の eventCgId に設定）。
- 快楽値最大 CG: **8キャラ生成・割当済み**（リタ／ティア／レイラ／セレス／アーディス／メイファ／シルヴィ／リーリア、`kai_max_<charId>.png`、該当 kai_max イベント24件）。
- 快楽値最大 CG の生成がツール側セーフティで弾かれた5キャラ（ミナ／ルルナ／サラ／カノン／エルミナ）は無理に通さず、従来の立ち絵表示のまま据え置き（config 画面からの後差し替え前提）。再試行・回避はしていない。
- 生成 CG は全枚コンタクトシートで目視確認（同一性・表情の方向性 OK）。

## テスト（全PASS）
- CAMPAIGN_V4_ACCEPTANCE_PASS checks=38
- ADULT_CORE_CYCLE_PASS checks=24 failures=[]
- FINAL_COMPLETION_PASS checks=326 failures=[]（全304イベントの発生カバレッジに書き換え後の部屋イベント全件を含む）
- MVP_SELF_TEST_PASS / MVP_FULL_PROGRESSION_TEST_PASS（28ターン・34体・standard ending）/ MVP_UI_INPUT_PASS
- tests/test_admin_integrity.py: 13 tests OK
- Godot ヘッドレス import 正常（新規 CG 21枚の .import 生成済み）

## スクリーンショット（docs/verification/ze-kai-rename-2026-12-30/）
- 01_status_renamed.png: キャラ詳細。絶望値 100/100・快楽値・孕値のゲージと「絶望値 +0 / 快楽値 +18 / 孕値 +20」表記。
- 02_ze_max_event.png: ミナ・絶望値最大イベント再生（新規絶望 CG＋壊れたあとのセリフ）。
- 03_kai_max_event.png: リタ・快楽値最大イベント再生（新規快楽 CG＋堕ちたセリフ）。
- 撮影ドライバ: scripts/ze_kai_screenshots.gd（フィクスチャとして状態値を直接セット。デバッグツールは Config で無効のため）。

## 並行作業との関係
- 開始時点で UI 統一作業（0f7ef1f）の未コミット変更があったため、CG 生成とテキスト案作成を先行し、データ／スクリプト編集は同コミットの後に実施。競合なし。
