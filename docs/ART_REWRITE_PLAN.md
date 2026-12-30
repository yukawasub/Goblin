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

## 未完了（次のバッチで生成）

立ち絵 10キャラ（各1枚、白背景・全身・1024x1536、上記画風骨子＋キャラシートの見た目で生成）:

1. サラ（town_girl_01）→ `assets/generated/characters/town_adult.png`：茶ウェーブヘア、緑のロングコートドレス、本と肩掛け鞄
2. ティア（town_girl_02）→ `assets/generated/characters/campaign/town_02.png`：黒ショートボブ、青緑と白のオフショルダードレス
3. カノン（adventurer_apprentice）→ `assets/generated/characters/apprentice_adventurer_adult.png`：赤毛ショート、革の冒険者服とブーツ
4. レイラ（swordswoman）→ `assets/generated/characters/adventurer_adult.png`：紺ロングポニーテール、青と銀の軽鎧、長剣
5. セレス（sister）→ `assets/generated/characters/sister_adult.png`：銀髪、紺の修道服とベール、金の刺繍
6. エルミナ（mage）→ `assets/generated/characters/campaign/mage.png`：水色ロングウェーブ、紺と白の高位ローブ、大杖
7. アーディス（knight）→ `assets/generated/characters/campaign/knight.png`：赤毛編み髪、緑と金のタバードに銀の鎧、大剣
8. メイファ（maid）→ `assets/generated/characters/campaign/maid.png`：焦げ茶お団子ヘア、黒白メイド服、鍵束
9. シルヴィ（thief）→ `assets/generated/characters/campaign/thief.png`：明るい茶ショート、深緑スカーフと軽装の近衛装束、短剣
10. リーリア（princess）→ `assets/generated/characters/campaign/princess.png`：金ロングウェーブ、水色と白のドレス、小さな王冠

差分（立ち絵の画風確定後）:
- ミナの被ダメージ絵 `village_adult_damaged.png`、カットイン `village_adult_cutin.png` は旧画風のまま。新画風で作り直す。
- ゴブリンの特殊ユニット（結界破り/開錠）は現在も `goblin_warrior` 共用。新デザインをベースに色・装飾違いのバリエーションを作るかは要判断。
