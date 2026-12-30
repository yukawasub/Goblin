# 参照スタイル（モック確定デザイン）実装 検証記録（2026-12-30）

ブランチ: `feature/adult-core-rewrite`
範囲: ユーザーがモックで確定した新デザインを **メニュー（タイトル）・巣穴・マップの3画面** に実装。他画面は現行テーマのまま。骨の装飾は一切なし。

モック: `docs/verification/ui-mock-2026-12-30/ref_mock_1_menu.png` / `ref_mock_2_nest.png` / `ref_mock_3_map.png`（生成スクリプト `~/workspace/game-dev/goblin/ref_mocks.py` / `nest_v7.py`）

## 素材（再生成可能スクリプトをリポジトリに保持）

- `tools/gen_refstyle_assets.py`:
  - `assets/ui/cell_interior.png` — 絵素材の牢内装（石壁・床・石の寝台・松明、奥行きあり）。元素材は `~/workspace/game-dev/goblin/cell-art/` の webp。
  - `assets/ui/cell_bars.png` — **縦棒だけ**の鉄格子（横帯・横線なし）。白背景素材から輝度でアルファ化。
  - `assets/ui/plate_red.png` / `plate_stone_dark.png` / `plate_stone.png` / `plate_stone_dim.png` / `plate_brown.png` — モックと同じ手法（フラクタルノイズ＋縁の荒れた多角形＋暗い輪郭線）で生成したプレート類。装飾モチーフなし。
- `tools/gen_cutouts.py`: 13人分の捕獲時（怯え）立ち絵から透過版 `assets/generated/characters/*_frightened_cutout.png` を生成し、`content/game_data.json` にアセット `<capturedImageId>_cutout` を登録。方式はモックと同じ境界 flood fill（scipy の連結成分で border 接触成分のみ除去）＋1pxフェザー＋デスピル。白い服・白髪が欠けないよう閾値をキャラ別に調整（セレス 246／リーリア 244／エルミナ 242、他 238）。**全13人を暗背景合成のコンタクトシートで目視確認済み（欠けなし）**。

## 画面別の実装

### メニュー（タイトル） `scripts/main.gd _show_title`
- パネルを荒れた縁の暗石プレート（`GAME_UI.title_panel_refstyle()`）に変更。
- 「ゲーム開始」= 暗赤プレート、「セーブデータから再開」「イベントCG回想」= 暗石プレート（`GAME_UI.restyle_button_as_plate`）。ロゴは単色太字の骨色のまま。
- タイトルには経過ターン等のカウンター表示が元々無いため、カウンタープレートの追加はなし（モック条件「あれば寄せる」に該当なし）。

### 巣穴（キャラクター選択＝牢セル画面） `_show_character_event_selection` ほか
- 各キャラを牢セルで表示：絵素材の牢内装 → 透過の全身立ち絵（牢内に頭から靴まで余白を持って収納、見切りなし）→ 縦格子の順に重ねる。
- 格子のフェードは `scripts/ui/cell_bars.gdshader` で実装：キャラ矩形（セル内 0.335–0.665 × 0.045–0.955）の中だけ格子アルファを 0.38 に落とし、縁は feather で滑らかに（モック `nest_v7.py` の bars_layer と同仕様）。
- 牢の頭上に名前＋状態の暗赤プレート（状態は既存語彙：妊娠中／回復中（あとNターン）／出産 N回／孕値 n / 100／捕獲済み）。
- 右上に経過ターンと行動力のカウンタープレート（行動力 = そのターンの残り行動回数。`can_take_action` のゲート条件＝探索回数 2 回まで、に合わせた表示）。
- 下部に選択中キャラのステータスプレートを固定表示（暗赤「選択中」チップ＋名前＋孕値バー＋状態詳細＋暗赤プレートの「イベントを開く」）。セルはクリックで選択、選択中セルの再クリックで詳細画面へ（従来の導線も維持）。選択セルには赤枠。
- 画面は没入レイアウト化し、グリッドだけをスクロール（ステータスプレートは常時表示）。

### マップ `_show_map` ほか
- 全体マップは常時表示（従来通り）。ノードマーカーをプレート化：解放済み = 石プレート、現在の標的（解放済みかつ未クリアの先頭地域）= 暗赤プレート、未解放 = 暗いプレート＋地名は「？？？」＋選択不可（ツールチップに解放条件）。
- 画面上部に「次の解放条件：〜」のプレート帯を常時表示（最初の未解放地域の `stage_guidance` から生成。解放ロジック自体は既存のまま）。
- 右の地域リストもプレート化（標的=暗赤、解放済み=茶、未解放=暗＋？？？＋条件文）。
- **モックの下段「部隊カード列」は見送り**：既存マップ画面には右側に地域リスト（選択UIそのもの）があり、カード列を追加すると選択導線が二重になるため、リスト側へ茶プレートのスタイルだけ寄せた（タスク側の優先順位指定に沿った判断）。

## データ修正（ついでに発見した既存不整合）
- `content/game_data.json` の各キャラ `presentation` に `capturedImageId`（怯え絵）が無く、`DataStore` の正規化で捕獲時画像が立ち絵に潰れていた（ミナ以外）。presentation に怯え絵IDを補い、本来の「捕獲後は怯え絵」仕様を復旧。牢セル以外の捕獲時ポートレート表示（巣穴ヒーロー、キャラ詳細、ターン結果等）も怯え絵に戻る。

## テスト（全PASS）
- CAMPAIGN_V4_ACCEPTANCE_PASS checks=38
- ADULT_CORE_CYCLE_PASS checks=24 failures=[]
- FINAL_COMPLETION_PASS checks=326 failures=[]
- MVP_SELF_TEST_PASS
- MVP_UI_INPUT_PASS
- MVP_FULL_PROGRESSION_TEST_PASS（28ターン・ゴブリン34体・standard ending）
- tests/test_admin_integrity.py: 13 tests OK
- Godotヘッドレスimport正常完了
- ※ tests/test_admin_api.py は変更前のツリーでも同一箇所（rumor events 件数の assert）で失敗する既存問題であり、本変更とは無関係（stash で切り分け済み）。

## スクリーンショット（`docs/verification/ui-refstyle-2026-12-30/`）
- 01_title.png — 暗石プレートのパネル＋暗赤プレートの開始ボタン
- 02_nest.png — 牢セル一覧（透過全身・縦格子フェード・暗赤名札・カウンター・下部ステータスプレート）
- 03_map.png — 全体マップ＋解放条件帯＋標的は暗赤／未解放は？？？
- 撮影: `scripts/ui_refstyle_screenshots.gd`（xvfb-run）

## モックとの差異
- 巣穴のカウンタープレートはモックでは左上だが、実装では見出し右側に配置（左上はシェルのバーと重なるため）。右上の音量ボタンと行動力プレートが僅かに近接する。
- マップの未解放マーカーは、暗プレート＋無効時 modulate でモックよりやや黒く沈む（「暗く沈ませる」範囲内）。
- マップ下段の部隊カード列は上記の理由で見送り（地域リストへスタイルのみ適用）。
