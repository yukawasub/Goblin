# 絵柄作り直し計画（sekamajo_anime_style）

画風基準: `~/workspace/custom-skills/sekamajo_anime_style/SKILL.md`
（クリーンなデジタルセル画、細く均一な濃茶の主線、フラットなセル塗り＋1〜2階調の薄い影、髪は大きな色面＋帯状ツヤ、頬のピンクの照れ、白＋テーマカラー＋金の衣装、約6頭身、大きな丸い目に単色ベタ寄り虹彩＋大きな白丸ハイライト1つ、鼻は点・口は小さく唇なし、白背景の全身立ち絵 1024x1536）

## 完了（2026-12-30、画風確定バッチ）

| 対象 | 配置先 | 内容 |
|---|---|---|
| ゴブリン（新デザイン） | `assets/units/goblin_warrior.png` | 凶悪化：濃い緑の肌、筋肉質、鋭い牙、傷跡、琥珀の目、骨の肩当て・牙の装飾、短剣 |
| ミナ | `assets/generated/characters/village_adult_frightened.png` | 茶ボブ、生成りブラウス＋茶エプロンドレス、金の髪飾り |
| リタ | `assets/generated/characters/village_adult_02.png` | 深緑の長い三つ編み、赤茶ワンピース＋白エプロン |
| ルルナ | `assets/generated/characters/campaign/mage_apprentice.png` | 白＋青＋金の見習いローブ、青宝玉の杖 |

生成元（webp）は `assets/generated/new_art/` に保持。いずれも参照検証済み（Godot import + self-test PASS）。

## 完了（2026-12-30、バッチ2）

立ち絵 10キャラ（全て目視合格、再生成0回）:

| キャラ | 配置先 |
|---|---|
| サラ（town_girl_01） | `assets/generated/characters/town_adult.png` |
| ティア（town_girl_02） | `assets/generated/characters/campaign/town_02.png` |
| カノン（adventurer_apprentice） | `assets/generated/characters/apprentice_adventurer_adult.png` |
| レイラ（swordswoman） | `assets/generated/characters/adventurer_adult.png` |
| セレス（sister） | `assets/generated/characters/sister_adult.png` |
| エルミナ（mage） | `assets/generated/characters/campaign/mage.png` |
| アーディス（knight） | `assets/generated/characters/campaign/knight.png` |
| メイファ（maid） | `assets/generated/characters/campaign/maid.png` |
| シルヴィ（thief） | `assets/generated/characters/campaign/thief.png` |
| リーリア（princess） | `assets/generated/characters/campaign/princess.png` |

怯え差分 13人分（1024x1536、性格で書き分け、各キャラの `damagedBattleImageId` へ接続済み）:
- ミナは既存 `village_adult_frightened.png` が充当。
- 新規12点: `village_adult_02_frightened` / `campaign/mage_apprentice_frightened` / `town_adult_frightened` / `campaign/town_02_frightened` / `apprentice_adventurer_adult_frightened` / `adventurer_adult_frightened` / `sister_adult_frightened` / `campaign/mage_frightened` / `campaign/knight_frightened` / `campaign/maid_frightened` / `campaign/thief_frightened` / `campaign/princess_frightened`（各 .png、characters/ 配下の同名パス）
- リーリアのみ怯えが弱く1回再生成。軽微な注記: メイファは鍵束の傍で手を握る形、シルヴィの短剣は通常の握り、レイラの怯えは目元中心で控えめ、サラの膝の震えは弱め。

出産シーンCG 13人分（2048x1152、`assets/generated/cg/birth_<character_id>.png`、出産イベント `hara_max_<charId>` の eventCgId へ接続済み）:
- 全13キャラ分を生成し目視合格。アーディスのみ「寝台の木枠を握る」指定が初回未達で1回再生成。
- 内容枠: 巣穴の寝台で腹部を抱える苦悶・汗・毛布/木枠を握る手。流血・ゴア・露骨描写・ゴブリン混入なし。衣装は白い寝間着＋毛布。
- 軽微な注記: 背景の土壁にやや質感のある塗りが残る（キャラ本体は画風条件を満たす）。

検証: `docs/verification/art-batch2-2026-12-30.md`（import OK / self-test PASS / full-progression PASS）。

## 未完了（残作業）

- ミナの被ダメージ絵 `village_adult_damaged.png`、カットイン `village_adult_cutin.png` は旧画風のまま。新画風で作り直す。
- ゴブリンの特殊ユニット（結界破り/開錠）は現在も `goblin_warrior` 共用。新デザインをベースに色・装飾違いのバリエーションを作るかは要判断。
