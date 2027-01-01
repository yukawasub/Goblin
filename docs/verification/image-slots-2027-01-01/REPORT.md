# 画像スロット整備 検証レポート（2027-01-01）

ユーザー指定のキャラ別画像セット（通常／カットイン／巣穴怯え／犯され導入・中盤・フィニッシュ／孕ませ導入・中盤・フィニッシュ／出産）を確定し、config（開発用カタログ）へ登録、不足分は仮絵で追加、部屋・捕獲イベントへ配線した。

## キャラあたりの最終スロット構成（13キャラ共通・全13スロット）

| スロット | アセットID | 実絵/仮絵 |
|---|---|---|
| 通常絵 | presentation.standingImageId | 既存 |
| カットインピンチ絵 | presentation.cutinImageId | 既存 |
| 巣穴怯え絵 | presentation.capturedImageId | 既存 |
| 犯され導入（じっくり） | `cg_assault_intro_<char>` | 仮絵（新規） |
| 犯され中盤（じっくり） | `cg_assault_<char>` | 既存・襲撃CGを流用 |
| 犯されフィニッシュ（じっくり） | `cg_assault_finish_<char>` | 仮絵（新規）。リタのみ既存 `cg_assault_direct_village_girl_02` を流用 |
| 孕ませ導入（全力種付け） | `cg_seed_intro_<char>` | 仮絵（新規） |
| 孕ませ中盤（全力種付け） | `cg_seed_mid_<char>` | 仮絵（新規） |
| 孕ませフィニッシュ（全力種付け） | `cg_seed_finish_<char>` | 仮絵（新規） |
| 出産シーン | `birth_<char>` | 既存 |

新規スロットのIDは各キャラの `presentation`（assaultIntroImageId 等6キー）にも登録し、カタログのスロット定義（admin/server.py build_catalog）は presentation 優先＋命名規則フォールバックで解決する。

## 追加・流用の内訳

- 新規アセット定義: **64件**（総アセット 170 → 234）
  - 犯され導入（じっくり）×13 / 犯されフィニッシュ（じっくり）×12 / 孕ませ導入×13 / 孕ませ中盤×13 / 孕ませフィニッシュ×13
  - 全て 1024×640 の仮絵（PIL生成。暗背景に「仮絵」＋キャラ名＋スロット名＋アセットIDを明示）を `assets/generated/cg/` に配置。生成ツール: `tools/build_image_slots.py`
- 流用した既存絵: **14件**（犯され中盤＝襲撃CG×13、リタの犯されフィニッシュ＝直接襲撃CG×1）

## 配線

- 対象: 部屋イベント78件（じっくり行為／全力種付け × 通常／絶望値・高／絶望値最大）＋捕獲イベント13件 ＝ **91イベント / 805ノード**
- 区切り: whiteFlashノード位置 w を基準に、序盤 [0, w-3) ＝導入、中盤 [w-3, w) ＝中盤、[w, 終了] ＝フィニッシュ（クライマックス＋直後の絶頂・余韻ノードを含む）
- 絶望値最大ステージのフィニッシュは既存の絶望値最大CG（`cg_ze_max_<char>`）を優先使用
- 捕獲イベントは じっくり側3枚セットで配線
- eventScenes ミラーは部屋イベント78件分を scene_from_event で再生成し整合（捕獲イベントは eventScenes 対象外）。admin の normalize ラウンドトリップでノード差分 0 件を確認
- これにより、以前から未配線だった襲撃CG・絶望値最大CGの割当落ちも解消

## config 反映確認

- /api/catalog: 全13キャラ × 13スロットが解決され表示されることを確認（counts: events 187 / characters 13 / assets 234）
- 新規スロット（cg_seed_mid_princess）へ replace API でテスト画像を差し替え→ハッシュ変化と自動バックアップを確認→バックアップから復元しハッシュ一致（差し替えフローが新規スロットでも機能）

## テスト結果（全PASS）

- campaign_v4_acceptance PASS（38）/ adult_core_cycle PASS（24）/ final_completion PASS（209、カバレッジ187/187）
- full_progression PASS（ゴブリン34体・王城到達、基準値と同一）
- MVP self-test PASS / MVP UI input PASS / white_flash PASS（91件維持）
- test_admin_integrity 13 OK / validator エラー 0件 / 参照欠け（missing asset references）0件

## スクリーンショット

- 01_event_assault_intro.png — ミナ・じっくり行為 ノード2（導入＝仮絵）
- 02_event_assault_mid.png — 同 ノード4（中盤＝既存襲撃CG）
- 03_event_assault_finish.png — 同 ノード7（フィニッシュ＝仮絵）
- 04_event_seed_finish.png — ミナ・全力種付け ノード7（孕ませフィニッシュ＝仮絵）
- 05_catalog_characters.png — カタログ「立ち絵・キャラ画像」タブ（ミナの全13スロット）
- 06_catalog_characters_scrolled.png — 同（リタ：フィニッシュに直接襲撃CGが流用表示）
