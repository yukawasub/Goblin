# 全スクショプレイ インデックス（2026-12-30）

フェーズ1（UI全体最終調整 c9b5a67）の後に、実プレイ表示系（回想リプレイ／戦闘／拠点フロー）で全撮影した記録。
撮影はすべてゲーム本体の表示機能そのもので行い、スクリプトは画面遷移とフィクスチャ設定のみ。

## サマリ

| 区分 | 撮影数 | 備考 |
|---|---|---|
| 全イベント | 304 / 304 | 全件、見出し・本文・イラスト表示状態で撮影。専用CG付き79件は全てCGがノード1にあり、その場面で撮影 |
| キャラ詳細 | 13 / 13 | |
| 巣穴の牢セル | 13 / 13 | 4枚のスクロール撮影で全員の名札つきセルをカバー |
| バトル | 11 / 11 | 全7地域分（チュートリアル2＋地域9） |
| カットイン表示 | 13 / 13 | ＋実戦闘での発動撮影1件（ミナ） |
| 特殊部隊（出産結果） | 2 / 2 | 結界破り（ルルナ出産）／開錠（エルミナ出産） |
| エンディング | 5 / 5 | ＋敗北ゲームオーバー画面 |
| 主要画面 | 10 | タイトル／マップ序盤・終盤／拠点／ステージ／回想（全開放）／ターン結果はフェーズ1記録参照 |
| **合計** | **360** | 未撮影項目は「該当なし」2件のみ（下記） |

### 該当なし（未撮影ではない）
- リタ／サラ／ティアの「戦闘での敵姿」：ゲームデータに3人を敵とするバトル定義が存在しない（発見イベントで加入するキャラ）。
- 快楽値最大の専用CG：ミナ／ルルナ／サラ／カノン／エルミナ分は画像生成ツールの安全制限で未生成のため、該当イベントは立ち絵表示のまま撮影（ゲームの現行表示そのまま。設定画面から差し替え可能）。

## カットイン整備

全13キャラに専用カットイン（横長バストアップ、白背景、ピンチ表情／sekamajo_anime_style）を用意し、`cutinImageId` へ配線した。
従来はミナ以外、縦長の通常立ち絵がそのまま流れていた。戦闘で敵HPが閾値を割ると `CutInPlayer` が帯（1280×360、KEEP_ASPECT_COVERED）で表示する。

| キャラ | カットインアセット | 表示撮影 |
|---|---|---|
| ミナ | village_adult_cutin（assets/generated/characters/village_adult_cutin.png） | [cutins/village_girl_01_cutin.png](cutins/village_girl_01_cutin.png) |
| リタ | village_girl_02_cutin（assets/generated/characters/village_girl_02_cutin.png） | [cutins/village_girl_02_cutin.png](cutins/village_girl_02_cutin.png) |
| ルルナ | mage_apprentice_cutin（assets/generated/characters/mage_apprentice_cutin.png） | [cutins/mage_apprentice_cutin.png](cutins/mage_apprentice_cutin.png) |
| サラ | town_girl_01_cutin（assets/generated/characters/town_girl_01_cutin.png） | [cutins/town_girl_01_cutin.png](cutins/town_girl_01_cutin.png) |
| ティア | town_girl_02_cutin（assets/generated/characters/town_girl_02_cutin.png） | [cutins/town_girl_02_cutin.png](cutins/town_girl_02_cutin.png) |
| カノン | adventurer_apprentice_cutin（assets/generated/characters/adventurer_apprentice_cutin.png） | [cutins/adventurer_apprentice_cutin.png](cutins/adventurer_apprentice_cutin.png) |
| レイラ | swordswoman_cutin（assets/generated/characters/swordswoman_cutin.png） | [cutins/swordswoman_cutin.png](cutins/swordswoman_cutin.png) |
| セレス | sister_cutin（assets/generated/characters/sister_cutin.png） | [cutins/sister_cutin.png](cutins/sister_cutin.png) |
| エルミナ | mage_cutin（assets/generated/characters/mage_cutin.png） | [cutins/mage_cutin.png](cutins/mage_cutin.png) |
| アーディス | knight_cutin（assets/generated/characters/knight_cutin.png） | [cutins/knight_cutin.png](cutins/knight_cutin.png) |
| メイファ | maid_cutin（assets/generated/characters/maid_cutin.png） | [cutins/maid_cutin.png](cutins/maid_cutin.png) |
| シルヴィ | thief_cutin（assets/generated/characters/thief_cutin.png） | [cutins/thief_cutin.png](cutins/thief_cutin.png) |
| リーリア | princess_cutin（assets/generated/characters/princess_cutin.png） | [cutins/princess_cutin.png](cutins/princess_cutin.png) |

実戦闘での発動：[cutins/battle_triggered_mina.png](cutins/battle_triggered_mina.png)（ミナ戦で与ダメ8、HP 12→4となり閾値50%を割って発動した瞬間）

## 主要画面

| 画面 | スクショ | 説明 |
|---|---|---|
| タイトル | [screens/title.png](screens/title.png) | |
| マップ（序盤・解放1地域） | [screens/map_early.png](screens/map_early.png) | |
| マップ（終盤・全員捕獲後） | [screens/map_late.png](screens/map_late.png) | |
| 拠点（序盤） | [screens/base_early.png](screens/base_early.png) | |
| ステージ（辺境の村） | [screens/stage_first.png](screens/stage_first.png) | |
| 回想（全304件開放状態） | [screens/gallery_full.png](screens/gallery_full.png) | |
| 巣穴セル 1行目〜2行目 | [screens/nest_cells_top.png](screens/nest_cells_top.png) | |
| 巣穴セル 3行目 | [screens/nest_cells_mid.png](screens/nest_cells_mid.png) | |
| 巣穴セル 4行目 | [screens/nest_cells_row4.png](screens/nest_cells_row4.png) | |
| 巣穴セル 5行目（リーリア） | [screens/nest_cells_bottom.png](screens/nest_cells_bottom.png) | |

## キャラ×種別 表

| キャラ | 詳細 | 巣穴セル | 戦闘の敵姿 | 捕獲 | 絶望値最大 | 快楽値最大 | 出産 |
|---|---|---|---|---|---|---|---|
| ミナ | [characters/village_girl_01_detail.png](characters/village_girl_01_detail.png) | [screens/nest_cells_top.png](screens/nest_cells_top.png) | [battles/battle_tutorial_village_01.png](battles/battle_tutorial_village_01.png) | [events/capture_village_girl_01.png](events/capture_village_girl_01.png) | [events/room_village_girl_01_action_a_ze_max.png](events/room_village_girl_01_action_a_ze_max.png) | [events/room_village_girl_01_action_a_kai_max.png](events/room_village_girl_01_action_a_kai_max.png) | [events/hara_max_village_girl_01.png](events/hara_max_village_girl_01.png) |
| リタ | [characters/village_girl_02_detail.png](characters/village_girl_02_detail.png) | [screens/nest_cells_top.png](screens/nest_cells_top.png) | 該当なし（敵バトル定義なし） | [events/capture_village_girl_02.png](events/capture_village_girl_02.png) | [events/room_village_girl_02_action_a_ze_max.png](events/room_village_girl_02_action_a_ze_max.png) | [events/room_village_girl_02_action_a_kai_max.png](events/room_village_girl_02_action_a_kai_max.png) | [events/hara_max_village_girl_02.png](events/hara_max_village_girl_02.png) |
| ルルナ | [characters/mage_apprentice_detail.png](characters/mage_apprentice_detail.png) | [screens/nest_cells_top.png](screens/nest_cells_top.png) | [battles/battle_mage_apprentice.png](battles/battle_mage_apprentice.png) | [events/capture_mage_apprentice.png](events/capture_mage_apprentice.png) | [events/room_mage_apprentice_action_a_ze_max.png](events/room_mage_apprentice_action_a_ze_max.png) | [events/room_mage_apprentice_action_a_kai_max.png](events/room_mage_apprentice_action_a_kai_max.png) | [events/hara_max_mage_apprentice.png](events/hara_max_mage_apprentice.png) |
| サラ | [characters/town_girl_01_detail.png](characters/town_girl_01_detail.png) | [screens/nest_cells_top.png](screens/nest_cells_top.png) | 該当なし（敵バトル定義なし） | [events/capture_town_girl_01.png](events/capture_town_girl_01.png) | [events/room_town_girl_01_action_a_ze_max.png](events/room_town_girl_01_action_a_ze_max.png) | [events/room_town_girl_01_action_a_kai_max.png](events/room_town_girl_01_action_a_kai_max.png) | [events/hara_max_town_girl_01.png](events/hara_max_town_girl_01.png) |
| ティア | [characters/town_girl_02_detail.png](characters/town_girl_02_detail.png) | [screens/nest_cells_top.png](screens/nest_cells_top.png) | 該当なし（敵バトル定義なし） | [events/capture_town_girl_02.png](events/capture_town_girl_02.png) | [events/room_town_girl_02_action_a_ze_max.png](events/room_town_girl_02_action_a_ze_max.png) | [events/room_town_girl_02_action_a_kai_max.png](events/room_town_girl_02_action_a_kai_max.png) | [events/hara_max_town_girl_02.png](events/hara_max_town_girl_02.png) |
| カノン | [characters/adventurer_apprentice_detail.png](characters/adventurer_apprentice_detail.png) | [screens/nest_cells_top.png](screens/nest_cells_top.png) | [battles/battle_adventurer_apprentice.png](battles/battle_adventurer_apprentice.png) | [events/capture_adventurer_apprentice.png](events/capture_adventurer_apprentice.png) | [events/room_adventurer_apprentice_action_a_ze_max.png](events/room_adventurer_apprentice_action_a_ze_max.png) | [events/room_adventurer_apprentice_action_a_kai_max.png](events/room_adventurer_apprentice_action_a_kai_max.png) | [events/hara_max_adventurer_apprentice.png](events/hara_max_adventurer_apprentice.png) |
| レイラ | [characters/swordswoman_detail.png](characters/swordswoman_detail.png) | [screens/nest_cells_mid.png](screens/nest_cells_mid.png) | [battles/battle_swordswoman.png](battles/battle_swordswoman.png) | [events/capture_swordswoman.png](events/capture_swordswoman.png) | [events/room_swordswoman_action_a_ze_max.png](events/room_swordswoman_action_a_ze_max.png) | [events/room_swordswoman_action_a_kai_max.png](events/room_swordswoman_action_a_kai_max.png) | [events/hara_max_swordswoman.png](events/hara_max_swordswoman.png) |
| セレス | [characters/sister_detail.png](characters/sister_detail.png) | [screens/nest_cells_mid.png](screens/nest_cells_mid.png) | [battles/battle_sister.png](battles/battle_sister.png) | [events/capture_sister.png](events/capture_sister.png) | [events/room_sister_action_a_ze_max.png](events/room_sister_action_a_ze_max.png) | [events/room_sister_action_a_kai_max.png](events/room_sister_action_a_kai_max.png) | [events/hara_max_sister.png](events/hara_max_sister.png) |
| エルミナ | [characters/mage_detail.png](characters/mage_detail.png) | [screens/nest_cells_mid.png](screens/nest_cells_mid.png) | [battles/battle_mage.png](battles/battle_mage.png) | [events/capture_mage.png](events/capture_mage.png) | [events/room_mage_action_a_ze_max.png](events/room_mage_action_a_ze_max.png) | [events/room_mage_action_a_kai_max.png](events/room_mage_action_a_kai_max.png) | [events/hara_max_mage.png](events/hara_max_mage.png) |
| アーディス | [characters/knight_detail.png](characters/knight_detail.png) | [screens/nest_cells_row4.png](screens/nest_cells_row4.png) | [battles/battle_knight.png](battles/battle_knight.png)／[battles/battle_tutorial_swordswoman.png](battles/battle_tutorial_swordswoman.png) | [events/capture_knight.png](events/capture_knight.png) | [events/room_knight_action_a_ze_max.png](events/room_knight_action_a_ze_max.png) | [events/room_knight_action_a_kai_max.png](events/room_knight_action_a_kai_max.png) | [events/hara_max_knight.png](events/hara_max_knight.png) |
| メイファ | [characters/maid_detail.png](characters/maid_detail.png) | [screens/nest_cells_row4.png](screens/nest_cells_row4.png) | [battles/battle_maid.png](battles/battle_maid.png) | [events/capture_maid.png](events/capture_maid.png) | [events/room_maid_action_a_ze_max.png](events/room_maid_action_a_ze_max.png) | [events/room_maid_action_a_kai_max.png](events/room_maid_action_a_kai_max.png) | [events/hara_max_maid.png](events/hara_max_maid.png) |
| シルヴィ | [characters/thief_detail.png](characters/thief_detail.png) | [screens/nest_cells_row4.png](screens/nest_cells_row4.png) | [battles/battle_thief.png](battles/battle_thief.png) | [events/capture_thief.png](events/capture_thief.png) | [events/room_thief_action_a_ze_max.png](events/room_thief_action_a_ze_max.png) | [events/room_thief_action_a_kai_max.png](events/room_thief_action_a_kai_max.png) | [events/hara_max_thief.png](events/hara_max_thief.png) |
| リーリア | [characters/princess_detail.png](characters/princess_detail.png) | [screens/nest_cells_bottom.png](screens/nest_cells_bottom.png) | [battles/battle_princess.png](battles/battle_princess.png) | [events/capture_princess.png](events/capture_princess.png) | [events/room_princess_action_a_ze_max.png](events/room_princess_action_a_ze_max.png) | [events/room_princess_action_a_kai_max.png](events/room_princess_action_a_kai_max.png) | [events/hara_max_princess.png](events/hara_max_princess.png) |

※ 絶望値最大／快楽値最大は代表として行動Aのリンク。他に行動B・C分も全イベント表に収録。

## バトル表

| バトルID | 名称 | 敵 | スクショ |
|---|---|---|---|
| battle_adventurer_apprentice | 冒険者戦 | カノン | [battles/battle_adventurer_apprentice.png](battles/battle_adventurer_apprentice.png) |
| battle_knight | 騎士戦 | アーディス | [battles/battle_knight.png](battles/battle_knight.png) |
| battle_mage | 魔術師戦 | エルミナ | [battles/battle_mage.png](battles/battle_mage.png) |
| battle_mage_apprentice | ルルナ戦 | ルルナ | [battles/battle_mage_apprentice.png](battles/battle_mage_apprentice.png) |
| battle_maid | メイファ戦 | メイファ | [battles/battle_maid.png](battles/battle_maid.png) |
| battle_princess | 姫戦 | リーリア | [battles/battle_princess.png](battles/battle_princess.png) |
| battle_sister | シスター戦 | セレス | [battles/battle_sister.png](battles/battle_sister.png) |
| battle_swordswoman | 剣士戦 | レイラ | [battles/battle_swordswoman.png](battles/battle_swordswoman.png) |
| battle_thief | シルヴィ戦 | シルヴィ | [battles/battle_thief.png](battles/battle_thief.png) |
| battle_tutorial_swordswoman | 騎士との遭遇 | アーディス | [battles/battle_tutorial_swordswoman.png](battles/battle_tutorial_swordswoman.png) |
| battle_tutorial_village_01 | ミナ戦 | ミナ | [battles/battle_tutorial_village_01.png](battles/battle_tutorial_village_01.png) |

## 特殊部隊

| 部隊 | 生成場面 | スクショ |
|---|---|---|
| 結界破りゴブリン | ルルナの出産結果（特殊能力ゴブリン誕生・能力「結界破り」） | [special/unit_barrier_breaker.png](special/unit_barrier_breaker.png) |
| 開錠ゴブリン | エルミナの出産結果（特殊能力ゴブリン誕生・能力「開錠」） | [special/unit_lockpicker.png](special/unit_lockpicker.png) |

## エンディング

| 種別 | スクショ |
|---|---|
| 制覇 | [endings/ending_standard.png](endings/ending_standard.png) |
| ALL孕値MAX | [endings/ending_all_hara_max.png](endings/ending_all_hara_max.png) |
| 支配 | [endings/ending_domination.png](endings/ending_domination.png) |
| 繁栄 | [endings/ending_prosperity.png](endings/ending_prosperity.png) |
| 敗北 | [endings/ending_defeat.png](endings/ending_defeat.png) |
| ゲームオーバー（敗北） | [endings/game_over_defeat.png](endings/game_over_defeat.png) |

## 全イベント表（304件）

| ID | タイトル | 対象キャラ | 種別 | CG | スクショ | 1行説明 |
|---|---|---|---|---|---|---|
| capture_adventurer_apprentice | カノン・捕獲イベント | カノン | 物語 |  | [events/capture_adventurer_apprentice.png](events/capture_adventurer_apprentice.png) | 街道の依頼帰り。カノンは包囲の中でも剣を抜き、三体までを相手取った。数に押され、膝をついたのは実力ではなく物量の… |
| capture_knight | アーディス・捕獲イベント | アーディス | 物語 |  | [events/capture_knight.png](events/capture_knight.png) | 関門の戦い。アーディスは部下を逃がすために最後まで残り、剣を置いたのは部下の姿が見えなくなってからだった。 |
| capture_mage | エルミナ・捕獲イベント | エルミナ | 物語 |  | [events/capture_mage.png](events/capture_mage.png) | 古代の扉の前。エルミナは包囲されても逃げず、王の目を値踏みするように眺めていた。捕獲は、彼女にとって観察の始まり… |
| capture_mage_apprentice | ルルナ・捕獲イベント | ルルナ | 物語 |  | [events/capture_mage_apprentice.png](events/capture_mage_apprentice.png) | 結界の実験場。ルルナは罠と知らず、興味に目を輝かせて包囲の中心へ自分から入ってきた。 |
| capture_maid | メイファ・捕獲イベント | メイファ | 物語 |  | [events/capture_maid.png](events/capture_maid.png) | 城への納品路。メイファは鍵束を握りしめたまま包囲された。彼女の抵抗は、荷物を一つも落とさないという形で終わった。 |
| capture_princess | リーリア・捕獲イベント | リーリア | 物語 |  | [events/capture_princess.png](events/capture_princess.png) | 城の庭。リーリアは護衛が倒れても逃げなかった。王女の誇りが、彼女をその場に立たせ続けた。 |
| capture_sister | セレス・捕獲イベント | セレス | 物語 |  | [events/capture_sister.png](events/capture_sister.png) | 礼拝堂の結界が破れた日、セレスは逃げなかった。祈りの場を守るため、最後まで祭壇の前に立ち続けたからだ。 |
| capture_swordswoman | レイラ・捕獲イベント | レイラ | 物語 |  | [events/capture_swordswoman.png](events/capture_swordswoman.png) | 砦のレイラは、たった一人で包囲を三度切り返した。だが巣穴の王は退かず、剣が止んだのは彼女の体力が尽きた時だった。 |
| capture_thief | シルヴィ・捕獲イベント | シルヴィ | 物語 |  | [events/capture_thief.png](events/capture_thief.png) | 城の裏口。シルヴィは包囲を笑って迎えた。だが逃げ道の全てに先回りされていたと知った時、その笑みが初めて揺れた。 |
| capture_town_girl_01 | サラ・捕獲イベント | サラ | 物語 |  | [events/capture_town_girl_01.png](events/capture_town_girl_01.png) | 薬草の買い付けに山へ入ったサラは、帰り道で包囲された。本の知識と現実の牙の差を、彼女は静かに測っていた。 |
| capture_town_girl_02 | ティア・捕獲イベント | ティア | 物語 |  | [events/capture_town_girl_02.png](events/capture_town_girl_02.png) | 仕立て屋の納品帰り。ティアは包囲されても、まず相手の服装の出来を値踏みした。度胸か、虚勢か。 |
| capture_village_girl_01 | ミナ・捕獲イベント | ミナ | 物語 |  | [events/capture_village_girl_01.png](events/capture_village_girl_01.png) | 村はずれの畑。収穫を抱えたミナを取り囲むのに、時間はかからなかった。逃げ道は塞がれ、背後には巣穴へ続く闇が口を開… |
| capture_village_girl_02 | リタ・捕獲イベント | リタ | 物語 |  | [events/capture_village_girl_02.png](events/capture_village_girl_02.png) | 妹を探しに来たリタは、自ら罠の中心へ歩いてきた。包囲が閉じるまで、彼女は一歩も退かなかった。 |
| event_dispatch_arrival_town_girl_02 | ティア・探索帰還 | ティア | シナリオ |  | [events/event_dispatch_arrival_town_girl_02.png](events/event_dispatch_arrival_town_girl_02.png) | 「はじめまして！　仕立て屋のティアだよ。……ここ、服がボロボロの子ばっかりじゃん。あたしが直してあげる！」 |
| event_dispatch_arrival_village_girl_02 | リタ・探索帰還 | リタ | シナリオ |  | [events/event_dispatch_arrival_village_girl_02.png](events/event_dispatch_arrival_village_girl_02.png) | 「ミナ！　無事だったのね……。……私はリタ。妹と一緒なら、ここで生きていけます」 |
| event_ending | 制覇エンディング | — | シナリオ |  | [events/event_ending.png](events/event_ending.png) | 「……見事です。最弱のゴブリンが、王国を手にするなど、誰が想像したでしょう」 |
| event_ending_all_hara_max | 全員孕値MAX達成 | — | シナリオ |  | [events/event_ending_all_hara_max.png](events/event_ending_all_hara_max.png) | 巣穴の全員の孕値が、限界を超えた夜。王は女たちを見渡し、静かに笑った。 |
| event_ending_defeat | 敗北エンディング | — | シナリオ |  | [events/event_ending_defeat.png](events/event_ending_defeat.png) | 巣穴の灯が、消えた。残されたのは空の部屋と、冷えた寝台、そして果たされなかった野心だけだった。 |
| event_ending_domination | 支配エンディング | — | シナリオ | CG | [events/event_ending_domination.png](events/event_ending_domination.png) | 全ての女が捕らわれ、全ての女が母となった。累計の産声は、巣穴を一つの王国と呼ぶに足る数に達した。 |
| event_ending_prosperity | 繁栄エンディング | — | シナリオ | CG | [events/event_ending_prosperity.png](events/event_ending_prosperity.png) | 巣穴の子らの数が、かつてのゴブリン集落の常識を超えた。食料は回り、兵は満ち、巣穴は一つの勢力として王国に認知され… |
| event_intro | 冒頭 | — | シナリオ | CG | [events/event_intro.png](events/event_intro.png) | 最弱の魔獣、ゴブリン。虐げられ、狩られ、巣穴の奥で震えるだけの存在――だった。ある日、一匹のゴブリンが立ち上がる… |
| hara_max_adventurer_apprentice | カノン・出産イベント | カノン | キャラ | CG | [events/hara_max_adventurer_apprentice.png](events/hara_max_adventurer_apprentice.png) | カノンの出産は戦いだった。悲鳴ではなく気合の声で痛みを押し切り、最後まで意識を手放さなかった。 |
| hara_max_knight | アーディス・出産イベント | アーディス | キャラ | CG | [events/hara_max_knight.png](events/hara_max_knight.png) | アーディスの出産は、戦場の負傷より過酷だった。それでも彼女は悲鳴を上げず、歯を食いしばって産声を引き寄せた。 |
| hara_max_mage | エルミナ・出産イベント | エルミナ | キャラ | CG | [events/hara_max_mage.png](events/hara_max_mage.png) | エルミナの出産には、魔力の乱れが伴った。寝台の周囲で小さな光が明滅し、巣穴の者が息を呑んだ。 |
| hara_max_mage_apprentice | ルルナ・出産イベント | ルルナ | キャラ | CG | [events/hara_max_mage_apprentice.png](events/hara_max_mage_apprentice.png) | ルルナの出産は、巣穴中が息を詰めた。産まれる子が、礼拝堂の結界を破る鍵になるからだ。 |
| hara_max_maid | メイファ・出産イベント | メイファ | キャラ | CG | [events/hara_max_maid.png](events/hara_max_maid.png) | メイファの出産は、予定表通りには進まなかった。痛みの波に計画は崩れ、彼女は初めて人前で取り乱した。 |
| hara_max_princess | リーリア・出産イベント | リーリア | キャラ | CG | [events/hara_max_princess.png](events/hara_max_princess.png) | リーリアの出産は、巣穴総出の見守りの中で行われた。王女の意地で声を殺し続けたが、最後は素の女の声が漏れた。 |
| hara_max_sister | セレス・出産イベント | セレス | キャラ | CG | [events/hara_max_sister.png](events/hara_max_sister.png) | セレスの出産は祈りと共にあった。痛みの波の合間に祈祷を唱え、最後は声を上げて子らを迎えた。 |
| hara_max_swordswoman | レイラ・出産イベント | レイラ | キャラ | CG | [events/hara_max_swordswoman.png](events/hara_max_swordswoman.png) | レイラの出産は、静かな戦場だった。声を殺し、汗を拭い、最後の一押しで産声を引き上げた。 |
| hara_max_thief | シルヴィ・出産イベント | シルヴィ | キャラ | CG | [events/hara_max_thief.png](events/hara_max_thief.png) | シルヴィの出産は、軽口の数だけ痛みが深かった。それでも彼女は最後まで笑おうとし、産声に負けて泣いた。 |
| hara_max_town_girl_01 | サラ・出産イベント | サラ | キャラ | CG | [events/hara_max_town_girl_01.png](events/hara_max_town_girl_01.png) | サラの出産は静かに始まり、静かに荒れた。自ら調合した薬を飲み、歯を食いしばって産声を待った。 |
| hara_max_town_girl_02 | ティア・出産イベント | ティア | キャラ | CG | [events/hara_max_town_girl_02.png](events/hara_max_town_girl_02.png) | ティアの出産の日、彼女は自作の安産ドレスに着替えて寝台に就いた。可愛く産む。それが彼女の戦い方だった。 |
| hara_max_village_girl_01 | ミナ・出産イベント | ミナ | キャラ | CG | [events/hara_max_village_girl_01.png](events/hara_max_village_girl_01.png) | 陣痛は夜通し続いた。ミナは毛布を握りしめ、何度も名前を呼んだ。――王の名を、である。 |
| hara_max_village_girl_02 | リタ・出産イベント | リタ | キャラ | CG | [events/hara_max_village_girl_02.png](events/hara_max_village_girl_02.png) | リタの出産は、悲鳴より指示の声が目立った。最後の瞬間まで、彼女は姉であり、仕切り役だった。 |
| haru_adventurer_apprentice_25 | カノン・孕値25到達 | カノン | 物語 |  | [events/haru_adventurer_apprentice_25.png](events/haru_adventurer_apprentice_25.png) | 「孕値？　なんだよそれ、あたしの体を数値で呼ぶな！　……食事は食う。力を溜めて、いつか逃げるためだからな」 |
| haru_adventurer_apprentice_50 | カノン・孕値50到達 | カノン | 物語 |  | [events/haru_adventurer_apprentice_50.png](events/haru_adventurer_apprentice_50.png) | 孕値が半ばを過ぎ、カノンの逃走計画は机上の空論になっていった。代わりに訓練場で若いゴブリンの相手をする姿が増えた… |
| haru_adventurer_apprentice_75 | カノン・孕値75到達 | カノン | 物語 |  | [events/haru_adventurer_apprentice_75.png](events/haru_adventurer_apprentice_75.png) | 「……お腹、重くなってきた。剣も振りにくい。……なのに逃げたい気持ちが、日に日に薄れてく。……悔しいけど、本当だ… |
| haru_knight_25 | アーディス・孕値25到達 | アーディス | 物語 |  | [events/haru_knight_25.png](events/haru_knight_25.png) | 「孕値とやら、騎士の体を測る物差しにするな。……食事は摂る。部下との約束を守るため、死ぬわけにはいかない」 |
| haru_knight_50 | アーディス・孕値50到達 | アーディス | 物語 |  | [events/haru_knight_50.png](events/haru_knight_50.png) | 孕値が半ばを過ぎ、アーディスは巣穴の見回りを始めた。捕虜の身で、秩序を守る側に回りつつあった。 |
| haru_knight_75 | アーディス・孕値75到達 | アーディス | 物語 |  | [events/haru_knight_75.png](events/haru_knight_75.png) | 「……腹が重い。鎧も着けられん。……だが不思議だ、恐怖はない。あるのは、産む覚悟だけだ」 |
| haru_mage_25 | エルミナ・孕値25到達 | エルミナ | 物語 |  | [events/haru_mage_25.png](events/haru_mage_25.png) | 「孕値……体の変化を数値化するのね。原始的だけど、悪くない。……私自身の変化も、観察対象としては一級よ」 |
| haru_mage_50 | エルミナ・孕値50到達 | エルミナ | 物語 |  | [events/haru_mage_50.png](events/haru_mage_50.png) | 孕値が半ばを過ぎ、エルミナは巣穴の蔵書と古代文字の解読に没頭し始めた。抵抗ではなく、知的支配への参加だった。 |
| haru_mage_75 | エルミナ・孕値75到達 | エルミナ | 物語 |  | [events/haru_mage_75.png](events/haru_mage_75.png) | 「……お腹の魔力が高まっているわ。子の素質ね。……知識欲で始めた観察が、いつの間にか母の自覚に変わっている。……… |
| haru_mage_apprentice_25 | ルルナ・孕値25到達 | ルルナ | 物語 |  | [events/haru_mage_apprentice_25.png](events/haru_mage_apprentice_25.png) | 「孕値25、観測っと。……ねえ王様、あたしの体、どう変わっていくの？　実験動物みたいで、ちょっとワクワク……しち… |
| haru_mage_apprentice_50 | ルルナ・孕値50到達 | ルルナ | 物語 |  | [events/haru_mage_apprentice_50.png](events/haru_mage_apprentice_50.png) | 孕値が半ばを超え、ルルナの観察日誌は自分の体の記録で埋まるようになった。恐怖より知的好奇心が勝ち始めている。 |
| haru_mage_apprentice_75 | ルルナ・孕値75到達 | ルルナ | 物語 |  | [events/haru_mage_apprentice_75.png](events/haru_mage_apprentice_75.png) | 「あと少しで100……。ねえ、産まれた子は本当に結界を破れるの？　……あたしの子が、巣穴の役に立つんだ。そう思う… |
| haru_maid_25 | メイファ・孕値25到達 | メイファ | 物語 |  | [events/haru_maid_25.png](events/haru_maid_25.png) | 「孕値の管理表を作りました。体の変化は記録すべきです。……自分の分が上がっていくのは、複雑な気分ですけれど」 |
| haru_maid_50 | メイファ・孕値50到達 | メイファ | 物語 |  | [events/haru_maid_50.png](events/haru_maid_50.png) | 孕値が半ばを過ぎ、メイファは巣穴の生活管理を一手に引き受けるようになった。支配の仕組みの中に、自分の席を作ったの… |
| haru_maid_75 | メイファ・孕値75到達 | メイファ | 物語 |  | [events/haru_maid_75.png](events/haru_maid_75.png) | 「……お腹が重くなり、鍵束の音が変わりました。……産む準備は万端です。毛布の枚数も、数えてあります」 |
| haru_princess_25 | リーリア・孕値25到達 | リーリア | 物語 |  | [events/haru_princess_25.png](events/haru_princess_25.png) | 「孕値、と。……王女の体を数で測るなど、王国では死罪ですよ。……ですが、ここは巣穴。……体の変化は、わたくしが一… |
| haru_princess_50 | リーリア・孕値50到達 | リーリア | 物語 |  | [events/haru_princess_50.png](events/haru_princess_50.png) | 孕値が半ばを過ぎ、リーリアは巣穴の子たちの教育に口を出すようになった。支配される王女が、次の世代の支配者の母とし… |
| haru_princess_75 | リーリア・孕値75到達 | リーリア | 物語 |  | [events/haru_princess_75.png](events/haru_princess_75.png) | 「……お腹が重くなり、ドレスの仕立て直しが要るようになりました。……ティアの仕事が増えますね。……ふふ、巣穴の日… |
| haru_sister_25 | セレス・孕値25到達 | セレス | 物語 |  | [events/haru_sister_25.png](events/haru_sister_25.png) | 「孕値、と。……体の変化は、祈りの中で静かに受け止めています。……抵抗しないのは、弱さではありません。諦観です」 |
| haru_sister_50 | セレス・孕値50到達 | セレス | 物語 |  | [events/haru_sister_50.png](events/haru_sister_50.png) | 孕値が半ばを過ぎ、セレスの祈りは巣穴の母たちのために捧げられるようになった。安産の祈りは、巣穴の日常に溶け込んで… |
| haru_sister_75 | セレス・孕値75到達 | セレス | 物語 |  | [events/haru_sister_75.png](events/haru_sister_75.png) | 「……お腹が重くなり、祈りの言葉が変わってきました。赦しを乞う祈りから、守ってくださいという祈りへ。……母になる… |
| haru_swordswoman_25 | レイラ・孕値25到達 | レイラ | 物語 |  | [events/haru_swordswoman_25.png](events/haru_swordswoman_25.png) | 「孕値……。体の変化は自覚している。剣の冴えが鈍るのが、一番堪えるな」 |
| haru_swordswoman_50 | レイラ・孕値50到達 | レイラ | 物語 |  | [events/haru_swordswoman_50.png](events/haru_swordswoman_50.png) | 孕値が半ばを過ぎ、レイラは訓練場に立つようになった。命じられたからではない。若いゴブリンたちの未熟さが、剣士の目… |
| haru_swordswoman_75 | レイラ・孕値75到達 | レイラ | 物語 |  | [events/haru_swordswoman_75.png](events/haru_swordswoman_75.png) | 「……腹が重い。だが、気持ちは凪いでいる。……逃げる夢は、もう見ない。見るのは、子の顔だ」 |
| haru_thief_25 | シルヴィ・孕値25到達 | シルヴィ | 物語 |  | [events/haru_thief_25.png](events/haru_thief_25.png) | 「孕値って物差し、斥候の体を測るには面白いね。……あたしの逃げ道は塞がれたけど、体の変化は塞げないか」 |
| haru_thief_50 | シルヴィ・孕値50到達 | シルヴィ | 物語 |  | [events/haru_thief_50.png](events/haru_thief_50.png) | 孕値が半ばを過ぎ、シルヴィは巣穴の抜け道を全て把握した上で、逃げなくなった。本人曰く「出る理由より、残る理由の方… |
| haru_thief_75 | シルヴィ・孕値75到達 | シルヴィ | 物語 |  | [events/haru_thief_75.png](events/haru_thief_75.png) | 「……お腹、重くなった。身軽さが売りの斥候が、この様だよ。……でも不思議と、悪くない気分なんだ」 |
| haru_town_girl_01_25 | サラ・孕値25到達 | サラ | 物語 |  | [events/haru_town_girl_01_25.png](events/haru_town_girl_01_25.png) | 「孕値、というのね。体の変化を記録しているわ。……抵抗しないのは、諦めたからじゃない。観察のためよ」 |
| haru_town_girl_01_50 | サラ・孕値50到達 | サラ | 物語 |  | [events/haru_town_girl_01_50.png](events/haru_town_girl_01_50.png) | 孕値が半ばを過ぎ、サラの記録ノートは薬草の調合表に変わりつつあった。巣穴の妊婦たちのための、安産の薬である。 |
| haru_town_girl_01_75 | サラ・孕値75到達 | サラ | 物語 |  | [events/haru_town_girl_01_75.png](events/haru_town_girl_01_75.png) | 「……お腹の張りが増えてきたわ。記録と一致する。……怖くないと言えば嘘になる。でも、逃げたいとはもう思わない」 |
| haru_town_girl_02_25 | ティア・孕値25到達 | ティア | 物語 |  | [events/haru_town_girl_02_25.png](events/haru_town_girl_02_25.png) | 「孕値って何その物騒な単位……。あたしの体、勝手に測らないでよ。……でもまあ、ご飯は美味しいし、布は好きに使って… |
| haru_town_girl_02_50 | ティア・孕値50到達 | ティア | 物語 |  | [events/haru_town_girl_02_50.png](events/haru_town_girl_02_50.png) | 孕値が半ばを過ぎる頃、巣穴の女たちの衣装は見違えるようになっていた。ティアの仕事である。抵抗の矛先が、生活の改善… |
| haru_town_girl_02_75 | ティア・孕値75到達 | ティア | 物語 |  | [events/haru_town_girl_02_75.png](events/haru_town_girl_02_75.png) | 「……お腹、だいぶ出てきた。ドレスの型紙、自分の分だけ何度も直してる。……産む時も、可愛くいたいんだ」 |
| haru_village_girl_01_25 | ミナ・孕値25到達 | ミナ | 物語 |  | [events/haru_village_girl_01_25.png](events/haru_village_girl_01_25.png) | 巣穴の部屋に通されて数日。ミナは食事を運ぶたび、王の姿を探しては身を固くするようになった。孕値は四分の一を超えた… |
| haru_village_girl_01_50 | ミナ・孕値50到達 | ミナ | 物語 |  | [events/haru_village_girl_01_50.png](events/haru_village_girl_01_50.png) | 「……最近、お腹の奥が変なんです。熱いような、落ち着かないような……。ねえ、これ、どうなっちゃうんですか……？」 |
| haru_village_girl_01_75 | ミナ・孕値75到達 | ミナ | 物語 |  | [events/haru_village_girl_01_75.png](events/haru_village_girl_01_75.png) | 孕値は残り僅か。ミナは王の足音を聞くと、怯えながらも隠しきれない期待で耳を澄ますようになっていた。 |
| haru_village_girl_02_25 | リタ・孕値25到達 | リタ | 物語 |  | [events/haru_village_girl_02_25.png](events/haru_village_girl_02_25.png) | 「食事はいただくわ。意地で倒れたら、ミナを守れないから。……でも勘違いしないで。従ったわけじゃない」 |
| haru_village_girl_02_50 | リタ・孕値50到達 | リタ | 物語 |  | [events/haru_village_girl_02_50.png](events/haru_village_girl_02_50.png) | 孕値が半ばを超えた頃、リタの抵抗は形を変えた。逃げるためではなく、巣穴の秩序を正すために口を出すようになったのだ… |
| haru_village_girl_02_75 | リタ・孕値75到達 | リタ | 物語 |  | [events/haru_village_girl_02_75.png](events/haru_village_girl_02_75.png) | 「……お腹の重さにも、慣れてきたわ。最初は呪っていたのに。……人って、怖いくらい順応するのね」 |
| postbirth_adventurer_apprentice | カノン・出産後イベント | カノン | 物語 |  | [events/postbirth_adventurer_apprentice.png](events/postbirth_adventurer_apprentice.png) | 「回復中は素振りだけ許可してくれ。鈍るのが一番怖い。……子たちの寝顔を見ると、不思議と焦りも減るけどな」 |
| postbirth_knight | アーディス・出産後イベント | アーディス | 物語 |  | [events/postbirth_knight.png](events/postbirth_knight.png) | 「回復中は素振りと見回りだけ許可されている。……子らの寝顔を見ると、剣の重さの意味が変わっていく」 |
| postbirth_mage | エルミナ・出産後イベント | エルミナ | 物語 |  | [events/postbirth_mage.png](events/postbirth_mage.png) | 「回復中は子たちの魔力測定をしているわ。数値は優秀。……母親という役職も、悪くないものね」 |
| postbirth_mage_apprentice | ルルナ・出産後イベント | ルルナ | 物語 |  | [events/postbirth_mage_apprentice.png](events/postbirth_mage_apprentice.png) | 「回復中は日誌の整理をしてます。子たちはもう結界の欠片を齧って遊んでるの。……将来が楽しみだね」 |
| postbirth_maid | メイファ・出産後イベント | メイファ | 物語 |  | [events/postbirth_maid.png](events/postbirth_maid.png) | 「回復の予定表を作りました。子守りの当番も含めて。……私がいなくても回る仕組みが、私の置き土産です」 |
| postbirth_princess | リーリア・出産後イベント | リーリア | 物語 |  | [events/postbirth_princess.png](events/postbirth_princess.png) | 「回復の間、子たちの教育計画を立てています。巣穴の子には、巣穴の学びを。……母の仕事は、尽きませんね」 |
| postbirth_sister | セレス・出産後イベント | セレス | 物語 |  | [events/postbirth_sister.png](events/postbirth_sister.png) | 「回復の間、子たちのための祈祷書を書いています。……巣穴の子は、皆祝福されるべきですから」 |
| postbirth_swordswoman | レイラ・出産後イベント | レイラ | 物語 |  | [events/postbirth_swordswoman.png](events/postbirth_swordswoman.png) | 「回復の間、型の稽古だけは続けている。……子の寝顔を見ると、剣を取る手が優しくなるのが分かる。悪いことではない」 |
| postbirth_thief | シルヴィ・出産後イベント | シルヴィ | 物語 |  | [events/postbirth_thief.png](events/postbirth_thief.png) | 「回復中は子たちの寝顔を数えるのが日課。五人もいると賑やかでね。……斥候の静けさとは、無縁の生活だよ」 |
| postbirth_town_girl_01 | サラ・出産後イベント | サラ | 物語 |  | [events/postbirth_town_girl_01.png](events/postbirth_town_girl_01.png) | 「回復は順調よ。自前の薬が効いているわ。……子たちの検診記録も付け始めたの。巣穴の薬師の仕事は、増える一方ね」 |
| postbirth_town_girl_02 | ティア・出産後イベント | ティア | 物語 |  | [events/postbirth_town_girl_02.png](events/postbirth_town_girl_02.png) | 「回復中も針仕事は止めないよ。子たちの服、サイズアウトが早いの。……巣穴の仕立て屋は忙しいんだから」 |
| postbirth_village_girl_01 | ミナ・出産後イベント | ミナ | 物語 |  | [events/postbirth_village_girl_01.png](events/postbirth_village_girl_01.png) | 「体はまだ重いですけど、子たちが泣くと、放っておけなくて……。巣穴の母って、こういうことなんですね」 |
| postbirth_village_girl_02 | リタ・出産後イベント | リタ | 物語 |  | [events/postbirth_village_girl_02.png](events/postbirth_village_girl_02.png) | 「回復の間、子守りは皆に分担させたわ。仕組みは作ったから、私は体を戻すことに専念する。……次に備えて、ね」 |
| pregnancy_adventurer_apprentice | カノン・妊娠イベント（孕値100） | カノン | 物語 |  | [events/pregnancy_adventurer_apprentice.png](events/pregnancy_adventurer_apprentice.png) | 「孕値100、妊娠かよ……。……冒険者のあたしが、ゴブリンの子を産む。笑っちゃうよな。……でも、腹の子は無関係だ… |
| pregnancy_knight | アーディス・妊娠イベント（孕値100） | アーディス | 物語 |  | [events/pregnancy_knight.png](events/pregnancy_knight.png) | 「孕値100。……身ごもったか。騎士の道は、ここで終わるのではない。……守る対象が、王国から巣穴へ移っただけだ」 |
| pregnancy_mage | エルミナ・妊娠イベント（孕値100） | エルミナ | 物語 |  | [events/pregnancy_mage.png](events/pregnancy_mage.png) | 「孕値100。妊娠ね。……魔術師エルミナが、ゴブリンの子を宿す。学会が知ったら卒倒するでしょうね。ふふ」 |
| pregnancy_mage_apprentice | ルルナ・妊娠イベント（孕値100） | ルルナ | 物語 |  | [events/pregnancy_mage_apprentice.png](events/pregnancy_mage_apprentice.png) | 「孕値100、妊娠確定……！　日誌に大きく書かなきゃ。被験者ルルナ、ゴブリンの子を妊娠。……怖さより、嬉しさが先… |
| pregnancy_maid | メイファ・妊娠イベント（孕値100） | メイファ | 物語 |  | [events/pregnancy_maid.png](events/pregnancy_maid.png) | 「孕値100。妊娠ですね。……管理表に印を付けました。被験者は、私。……不思議と、手は震えませんでした」 |
| pregnancy_princess | リーリア・妊娠イベント（孕値100） | リーリア | 物語 |  | [events/pregnancy_princess.png](events/pregnancy_princess.png) | 「孕値100。……身ごもりました。王国の第一王女が、ゴブリンの子を。……歴史書には、どう書かれるのでしょうね」 |
| pregnancy_sister | セレス・妊娠イベント（孕値100） | セレス | 物語 |  | [events/pregnancy_sister.png](events/pregnancy_sister.png) | 「孕値100……。身ごもりました。……神の与えた試練が、新しい命に変わるのですね。……不思議と、穏やかな気持ちで… |
| pregnancy_swordswoman | レイラ・妊娠イベント（孕値100） | レイラ | 物語 |  | [events/pregnancy_swordswoman.png](events/pregnancy_swordswoman.png) | 「孕値100。……身ごもったか。剣の道は、ここで途切れるのではないな。……守るものが、増えるだけだ」 |
| pregnancy_thief | シルヴィ・妊娠イベント（孕値100） | シルヴィ | 物語 |  | [events/pregnancy_thief.png](events/pregnancy_thief.png) | 「孕値100、妊娠っと。……近衛騎士がゴブリンの子を宿す。姫様が知ったら卒倒するね。……あたしは、楽しみだけど」 |
| pregnancy_town_girl_01 | サラ・妊娠イベント（孕値100） | サラ | 物語 |  | [events/pregnancy_town_girl_01.png](events/pregnancy_town_girl_01.png) | 「孕値100。妊娠、確定ね。……ノートの新しいページを開くわ。『被験者：サラ・ミント』……自分のことなのに、他人… |
| pregnancy_town_girl_02 | ティア・妊娠イベント（孕値100） | ティア | 物語 |  | [events/pregnancy_town_girl_02.png](events/pregnancy_town_girl_02.png) | 「孕値100、妊娠……。はいはい、覚悟はできてるよ。……ねえ王様、あたしの子には一番可愛い産着を作るから。楽しみ… |
| pregnancy_village_girl_01 | ミナ・妊娠イベント（孕値100） | ミナ | 物語 |  | [events/pregnancy_village_girl_01.png](events/pregnancy_village_girl_01.png) | 「……できた、んですね。私のお腹に、ゴブリンの子が……。最初は泣いてばかりだったのに、今は手が勝手にお腹を守って… |
| pregnancy_village_girl_02 | リタ・妊娠イベント（孕値100） | リタ | 物語 |  | [events/pregnancy_village_girl_02.png](events/pregnancy_village_girl_02.png) | 「孕値100……妊娠、ね。覚悟はしていたわ。……ミナ、私も母になるのよ。巣穴でね」 |
| room_adventurer_apprentice_action_a_default | 冒険者・行動A・対話・通常 | カノン | キャラ |  | [events/room_adventurer_apprentice_action_a_default.png](events/room_adventurer_apprentice_action_a_default.png) | 巣穴の奥の部屋に連れ込まれたカノンは、土壁を背に震えていた。王の言葉が、逃げ場のない静けさの中で低く響く。「離せ… |
| room_adventurer_apprentice_action_a_kai_max | 冒険者・行動A・対話・快楽値最大 | カノン | キャラ |  | [events/room_adventurer_apprentice_action_a_kai_max.png](events/room_adventurer_apprentice_action_a_kai_max.png) | 王の声が聞こえただけで、カノンの体が小さく震えた。快楽に堕ちた女の反応は、素直で分かりやすい。王は笑みを浮かべた… |
| room_adventurer_apprentice_action_a_kaimax | 冒険者・行動A・対話・快楽値最大 | カノン | キャラ |  | [events/room_adventurer_apprentice_action_a_kaimax.png](events/room_adventurer_apprentice_action_a_kaimax.png) | 巣穴の部屋。王の言葉を聞くカノンの頬が、日に日に火照るようになっていた。抵抗の言葉は、もう形だけだ。「……ちくし… |
| room_adventurer_apprentice_action_a_ze_max | 冒険者・行動A・対話・絶望値最大 | カノン | キャラ | CG | [events/room_adventurer_apprentice_action_a_ze_max.png](events/room_adventurer_apprentice_action_a_ze_max.png) | 絶望に暮れ、壊れてしまったカノンが、巣穴の部屋の隅に座っていた。王が名を呼んでも、返事は遅く、短い。「……まけな… |
| room_adventurer_apprentice_action_a_zemax | 冒険者・行動A・対話・絶望値最大 | カノン | キャラ |  | [events/room_adventurer_apprentice_action_a_zemax.png](events/room_adventurer_apprentice_action_a_zemax.png) | 巣穴に連れ込まれてから、幾度夜を越えただろう。カノンの瞳から、少しずつ光が失われていく。王の言葉にも、反応が鈍い… |
| room_adventurer_apprentice_action_b_default | 冒険者・行動B・訓練・通常 | カノン | キャラ |  | [events/room_adventurer_apprentice_action_b_default.png](events/room_adventurer_apprentice_action_b_default.png) | 巣穴の決まりを体に覚え込ませる時間だ。カノンは俯き、王の声だけが部屋を支配していた。「離せっ、まだ負けてない！　… |
| room_adventurer_apprentice_action_b_kai_max | 冒険者・行動B・訓練・快楽値最大 | カノン | キャラ |  | [events/room_adventurer_apprentice_action_b_kai_max.png](events/room_adventurer_apprentice_action_b_kai_max.png) | 巣穴の訓練場。王の手が触れると、カノンは待ちかねたように体を預けた。訓練の意味は、もう二人だけのものだ。「……も… |
| room_adventurer_apprentice_action_b_kaimax | 冒険者・行動B・訓練・快楽値最大 | カノン | キャラ |  | [events/room_adventurer_apprentice_action_b_kaimax.png](events/room_adventurer_apprentice_action_b_kaimax.png) | 巣穴の訓練場。王の手が触れるたび、カノンの体が小さく跳ねる。抵抗する理由が、日に日に薄れていく。「……ちくしょう… |
| room_adventurer_apprentice_action_b_ze_max | 冒険者・行動B・訓練・絶望値最大 | カノン | キャラ | CG | [events/room_adventurer_apprentice_action_b_ze_max.png](events/room_adventurer_apprentice_action_b_ze_max.png) | 巣穴の決まりだけが体に残った。カノンは無表情で号令をこなし、心はもうどこにもいなかった。「……まけない……まけ、… |
| room_adventurer_apprentice_action_b_zemax | 冒険者・行動B・訓練・絶望値最大 | カノン | キャラ |  | [events/room_adventurer_apprentice_action_b_zemax.png](events/room_adventurer_apprentice_action_b_zemax.png) | 躾の号令に、カノンの体だけが反射で動く。心はどこか遠く、巣穴の天井を見上げたままだった。「……抜け出す、って言い… |
| room_adventurer_apprentice_action_c_default | 冒険者・行動C・生活支援・通常 | カノン | キャラ |  | [events/room_adventurer_apprentice_action_c_default.png](events/room_adventurer_apprentice_action_c_default.png) | 夜、王の寝所に召されたカノンが、連れ込まれた巣穴の奥で小さく震えていた。扉の閉まる音が、静かに響いた。「離せっ、… |
| room_adventurer_apprentice_action_c_kai_max | 冒険者・行動C・生活支援・快楽値最大 | カノン | キャラ |  | [events/room_adventurer_apprentice_action_c_kai_max.png](events/room_adventurer_apprentice_action_c_kai_max.png) | 呼ばれなくても、カノンは王の気配を探して巣穴を彷徨う。今夜も彼女は、王の部屋の前で待っていた。「……もう勝ち負け… |
| room_adventurer_apprentice_action_c_kaimax | 冒険者・行動C・生活支援・快楽値最大 | カノン | キャラ |  | [events/room_adventurer_apprentice_action_c_kaimax.png](events/room_adventurer_apprentice_action_c_kaimax.png) | 夜伽に召されたカノンの足取りは、以前より迷いがなかった。巣穴の奥へ連れられながら、彼女の体は期待に震えていた。「… |
| room_adventurer_apprentice_action_c_ze_max | 冒険者・行動C・生活支援・絶望値最大 | カノン | キャラ | CG | [events/room_adventurer_apprentice_action_c_ze_max.png](events/room_adventurer_apprentice_action_c_ze_max.png) | 夜伽に召されたカノンは、抵抗どころか感情すら見せず、巣穴の奥へ連れられていった。人形のような静けさだった。「……… |
| room_adventurer_apprentice_action_c_zemax | 冒険者・行動C・生活支援・絶望値最大 | カノン | キャラ |  | [events/room_adventurer_apprentice_action_c_zemax.png](events/room_adventurer_apprentice_action_c_zemax.png) | 夜伽に召されても、カノンは抵抗しなくなった。されるがままに巣穴の奥へ連れられ、静かに目を伏せる。「……抜け出す、… |
| room_knight_action_a_default | 騎士・行動A・対話・通常 | アーディス | キャラ |  | [events/room_knight_action_a_default.png](events/room_knight_action_a_default.png) | 巣穴の奥の部屋に連れ込まれたアーディスは、土壁を背に震えていた。王の言葉が、逃げ場のない静けさの中で低く響く。「… |
| room_knight_action_a_kai_max | 騎士・行動A・対話・快楽値最大 | アーディス | キャラ | CG | [events/room_knight_action_a_kai_max.png](events/room_knight_action_a_kai_max.png) | 快楽に堕ちたアーディスは、王の言葉を聞くだけで頬を染める。巣穴の部屋で、二人きりの時間が始まった。「……今夜、私… |
| room_knight_action_a_kaimax | 騎士・行動A・対話・快楽値最大 | アーディス | キャラ |  | [events/room_knight_action_a_kaimax.png](events/room_knight_action_a_kaimax.png) | 連れ込まれた当初とは違う。アーディスは王の声に体を震わせながらも、その目には熱が宿り始めていた。「……っ、騎士の… |
| room_knight_action_a_ze_max | 騎士・行動A・対話・絶望値最大 | アーディス | キャラ | CG | [events/room_knight_action_a_ze_max.png](events/room_knight_action_a_ze_max.png) | 心が底まで沈んだアーディス。王の言葉は、水面に落ちる雫のように、小さな波紋だけを残して消えた。「……騎士、アーデ… |
| room_knight_action_a_zemax | 騎士・行動A・対話・絶望値最大 | アーディス | キャラ |  | [events/room_knight_action_a_zemax.png](events/room_knight_action_a_zemax.png) | 希望を数えることをやめたアーディスが、巣穴の部屋で静かに座っていた。王の問いかけに、答えが返るまで間がある。「…… |
| room_knight_action_b_default | 騎士・行動B・訓練・通常 | アーディス | キャラ |  | [events/room_knight_action_b_default.png](events/room_knight_action_b_default.png) | 訓練と称して巣穴の広間に呼び出されたアーディス。逃げ場のない視線の中で、王の躾が静かに進む。「王国の剣として、屈… |
| room_knight_action_b_kai_max | 騎士・行動B・訓練・快楽値最大 | アーディス | キャラ | CG | [events/room_knight_action_b_kai_max.png](events/room_knight_action_b_kai_max.png) | 号令のたびに、アーディスの体が素直に反応する。王の躾は完成していた。彼女はもう、巣穴の外の世界を思い出さない。「… |
| room_knight_action_b_kaimax | 騎士・行動B・訓練・快楽値最大 | アーディス | キャラ |  | [events/room_knight_action_b_kaimax.png](events/room_knight_action_b_kaimax.png) | 躾の最中、アーディスの呼吸が乱れる。訓練のはずの時間が、彼女の体に別の意味を持ち始めていた。王は見逃さない。「…… |
| room_knight_action_b_ze_max | 騎士・行動B・訓練・絶望値最大 | アーディス | キャラ | CG | [events/room_knight_action_b_ze_max.png](events/room_knight_action_b_ze_max.png) | 壊れたあとの静けさが、訓練場を満たしていた。アーディスは言われるままに動き、言われなければ止まったままだった。「… |
| room_knight_action_b_zemax | 騎士・行動B・訓練・絶望値最大 | アーディス | キャラ |  | [events/room_knight_action_b_zemax.png](events/room_knight_action_b_zemax.png) | 躾の号令に、アーディスの体だけが反射で動く。心はどこか遠く、巣穴の天井を見上げたままだった。「……規律も、誇りも… |
| room_knight_action_c_default | 騎士・行動C・生活支援・通常 | アーディス | キャラ |  | [events/room_knight_action_c_default.png](events/room_knight_action_c_default.png) | 夜、王の寝所に召されたアーディスが、連れ込まれた巣穴の奥で小さく震えていた。扉の閉まる音が、静かに響いた。「王国… |
| room_knight_action_c_kai_max | 騎士・行動C・生活支援・快楽値最大 | アーディス | キャラ | CG | [events/room_knight_action_c_kai_max.png](events/room_knight_action_c_kai_max.png) | 夜伽の支度を済ませたアーディスが、自ら王の寝所の扉を開けた。巣穴の夜は、彼女にとって一日の始まりだった。「……今… |
| room_knight_action_c_kaimax | 騎士・行動C・生活支援・快楽値最大 | アーディス | キャラ |  | [events/room_knight_action_c_kaimax.png](events/room_knight_action_c_kaimax.png) | 呼ばれたアーディスは俯きながらも、王の寝所への道を間違えなかった。体はもう、この巣穴の夜を覚えてしまっている。「… |
| room_knight_action_c_ze_max | 騎士・行動C・生活支援・絶望値最大 | アーディス | キャラ | CG | [events/room_knight_action_c_ze_max.png](events/room_knight_action_c_ze_max.png) | 夜伽に召されたアーディスは、抵抗どころか感情すら見せず、巣穴の奥へ連れられていった。人形のような静けさだった。「… |
| room_knight_action_c_zemax | 騎士・行動C・生活支援・絶望値最大 | アーディス | キャラ |  | [events/room_knight_action_c_zemax.png](events/room_knight_action_c_zemax.png) | 夜伽に召されても、アーディスは抵抗しなくなった。されるがままに巣穴の奥へ連れられ、静かに目を伏せる。「……規律も… |
| room_mage_action_a_default | 魔術師・行動A・対話・通常 | エルミナ | キャラ |  | [events/room_mage_action_a_default.png](events/room_mage_action_a_default.png) | 巣穴の部屋。松明の明かりの下で、エルミナは王と向き合わされていた。外の世界の話は、もう届かない。「ふふ、面白い子… |
| room_mage_action_a_kai_max | 魔術師・行動A・対話・快楽値最大 | エルミナ | キャラ |  | [events/room_mage_action_a_kai_max.png](events/room_mage_action_a_kai_max.png) | 王の声が聞こえただけで、エルミナの体が小さく震えた。快楽に堕ちた女の反応は、素直で分かりやすい。王は笑みを浮かべ… |
| room_mage_action_a_kaimax | 魔術師・行動A・対話・快楽値最大 | エルミナ | キャラ |  | [events/room_mage_action_a_kaimax.png](events/room_mage_action_a_kaimax.png) | 言葉で屈服させる時間。エルミナの視線は王から逸らせず、指先が小さく震えていた。心と体の答えが、ずれ始めている。「… |
| room_mage_action_a_ze_max | 魔術師・行動A・対話・絶望値最大 | エルミナ | キャラ | CG | [events/room_mage_action_a_ze_max.png](events/room_mage_action_a_ze_max.png) | 絶望に暮れ、壊れてしまったエルミナが、巣穴の部屋の隅に座っていた。王が名を呼んでも、返事は遅く、短い。「……ああ… |
| room_mage_action_a_zemax | 魔術師・行動A・対話・絶望値最大 | エルミナ | キャラ |  | [events/room_mage_action_a_zemax.png](events/room_mage_action_a_zemax.png) | 絶望が静かに積もっていく。エルミナは王の言葉を聞いているのか、いないのか、虚ろな目で壁を見ていた。「……知識欲だ… |
| room_mage_action_b_default | 魔術師・行動B・訓練・通常 | エルミナ | キャラ |  | [events/room_mage_action_b_default.png](events/room_mage_action_b_default.png) | 訓練と称して巣穴の広間に呼び出されたエルミナ。逃げ場のない視線の中で、王の躾が静かに進む。「ふふ、面白い子たちね… |
| room_mage_action_b_kai_max | 魔術師・行動B・訓練・快楽値最大 | エルミナ | キャラ |  | [events/room_mage_action_b_kai_max.png](events/room_mage_action_b_kai_max.png) | 躾の時間は、エルミナにとってご褒美の時間に変わっていた。王の号令に、彼女は熱のこもった目で応える。「……今夜は研… |
| room_mage_action_b_kaimax | 魔術師・行動B・訓練・快楽値最大 | エルミナ | キャラ |  | [events/room_mage_action_b_kaimax.png](events/room_mage_action_b_kaimax.png) | 訓練と称した躾の中で、エルミナは自分の変化に気づき、目を伏せた。頬の熱は、誤魔化せなかった。「……困った体になっ… |
| room_mage_action_b_ze_max | 魔術師・行動B・訓練・絶望値最大 | エルミナ | キャラ | CG | [events/room_mage_action_b_ze_max.png](events/room_mage_action_b_ze_max.png) | 巣穴の決まりだけが体に残った。エルミナは無表情で号令をこなし、心はもうどこにもいなかった。「……ああ、あなたね。… |
| room_mage_action_b_zemax | 魔術師・行動B・訓練・絶望値最大 | エルミナ | キャラ |  | [events/room_mage_action_b_zemax.png](events/room_mage_action_b_zemax.png) | 訓練場に連れ出されたエルミナの動きは正確だが、そこに意志はない。王は満足げにその様子を見ていた。「……知識欲だけ… |
| room_mage_action_c_default | 魔術師・行動C・生活支援・通常 | エルミナ | キャラ |  | [events/room_mage_action_c_default.png](events/room_mage_action_c_default.png) | 巣穴の夜は長い。王に呼ばれたエルミナは、震える足で自ら扉を開けた。逃げるという選択肢は、もう残っていない。「ふふ… |
| room_mage_action_c_kai_max | 魔術師・行動C・生活支援・快楽値最大 | エルミナ | キャラ |  | [events/room_mage_action_c_kai_max.png](events/room_mage_action_c_kai_max.png) | 王の寝所に連れ込まれた日々が、エルミナを変えた。今夜、彼女は自分から王の腕の中に収まりに来た。「……今夜は研究は… |
| room_mage_action_c_kaimax | 魔術師・行動C・生活支援・快楽値最大 | エルミナ | キャラ |  | [events/room_mage_action_c_kaimax.png](events/room_mage_action_c_kaimax.png) | 夜伽に召されたエルミナの足取りは、以前より迷いがなかった。巣穴の奥へ連れられながら、彼女の体は期待に震えていた。… |
| room_mage_action_c_ze_max | 魔術師・行動C・生活支援・絶望値最大 | エルミナ | キャラ | CG | [events/room_mage_action_c_ze_max.png](events/room_mage_action_c_ze_max.png) | 夜伽に召されたエルミナは、抵抗どころか感情すら見せず、巣穴の奥へ連れられていった。人形のような静けさだった。「…… |
| room_mage_action_c_zemax | 魔術師・行動C・生活支援・絶望値最大 | エルミナ | キャラ |  | [events/room_mage_action_c_zemax.png](events/room_mage_action_c_zemax.png) | 王の寝所に連れ込まれたエルミナの体から、力が抜けていた。絶望は、音もなく人を変えていく。「……知識欲だけは枯れな… |
| room_mage_apprentice_action_a_default | ルルナ・行動A・対話・通常 | ルルナ | キャラ |  | [events/room_mage_apprentice_action_a_default.png](events/room_mage_apprentice_action_a_default.png) | 巣穴の部屋。松明の明かりの下で、ルルナは王と向き合わされていた。外の世界の話は、もう届かない。「わ、わたしは結界… |
| room_mage_apprentice_action_a_kai_max | ルルナ・行動A・対話・快楽値最大 | ルルナ | キャラ |  | [events/room_mage_apprentice_action_a_kai_max.png](events/room_mage_apprentice_action_a_kai_max.png) | 快楽に堕ちたルルナは、王の言葉を聞くだけで頬を染める。巣穴の部屋で、二人きりの時間が始まった。「……ねえ王さま、… |
| room_mage_apprentice_action_a_kaimax | ルルナ・行動A・対話・快楽値最大 | ルルナ | キャラ |  | [events/room_mage_apprentice_action_a_kaimax.png](events/room_mage_apprentice_action_a_kaimax.png) | 連れ込まれた当初とは違う。ルルナは王の声に体を震わせながらも、その目には熱が宿り始めていた。「……へ、変なの。胸… |
| room_mage_apprentice_action_a_ze_max | ルルナ・行動A・対話・絶望値最大 | ルルナ | キャラ | CG | [events/room_mage_apprentice_action_a_ze_max.png](events/room_mage_apprentice_action_a_ze_max.png) | 絶望に暮れ、壊れてしまったルルナが、巣穴の部屋の隅に座っていた。王が名を呼んでも、返事は遅く、短い。「……じっけ… |
| room_mage_apprentice_action_a_zemax | ルルナ・行動A・対話・絶望値最大 | ルルナ | キャラ |  | [events/room_mage_apprentice_action_a_zemax.png](events/room_mage_apprentice_action_a_zemax.png) | 巣穴に連れ込まれてから、幾度夜を越えただろう。ルルナの瞳から、少しずつ光が失われていく。王の言葉にも、反応が鈍い… |
| room_mage_apprentice_action_b_default | ルルナ・行動B・訓練・通常 | ルルナ | キャラ |  | [events/room_mage_apprentice_action_b_default.png](events/room_mage_apprentice_action_b_default.png) | 訓練と称して巣穴の広間に呼び出されたルルナ。逃げ場のない視線の中で、王の躾が静かに進む。「わ、わたしは結界の研究… |
| room_mage_apprentice_action_b_kai_max | ルルナ・行動B・訓練・快楽値最大 | ルルナ | キャラ |  | [events/room_mage_apprentice_action_b_kai_max.png](events/room_mage_apprentice_action_b_kai_max.png) | 巣穴の訓練場。王の手が触れると、ルルナは待ちかねたように体を預けた。訓練の意味は、もう二人だけのものだ。「……ね… |
| room_mage_apprentice_action_b_kaimax | ルルナ・行動B・訓練・快楽値最大 | ルルナ | キャラ |  | [events/room_mage_apprentice_action_b_kaimax.png](events/room_mage_apprentice_action_b_kaimax.png) | 巣穴の訓練場。王の手が触れるたび、ルルナの体が小さく跳ねる。抵抗する理由が、日に日に薄れていく。「……へ、変なの… |
| room_mage_apprentice_action_b_ze_max | ルルナ・行動B・訓練・絶望値最大 | ルルナ | キャラ | CG | [events/room_mage_apprentice_action_b_ze_max.png](events/room_mage_apprentice_action_b_ze_max.png) | 壊れたあとの静けさが、訓練場を満たしていた。ルルナは言われるままに動き、言われなければ止まったままだった。「……… |
| room_mage_apprentice_action_b_zemax | ルルナ・行動B・訓練・絶望値最大 | ルルナ | キャラ |  | [events/room_mage_apprentice_action_b_zemax.png](events/room_mage_apprentice_action_b_zemax.png) | 訓練場に連れ出されたルルナの動きは正確だが、そこに意志はない。王は満足げにその様子を見ていた。「……ねえ、結界っ… |
| room_mage_apprentice_action_c_default | ルルナ・行動C・生活支援・通常 | ルルナ | キャラ |  | [events/room_mage_apprentice_action_c_default.png](events/room_mage_apprentice_action_c_default.png) | 巣穴の夜は長い。王に呼ばれたルルナは、震える足で自ら扉を開けた。逃げるという選択肢は、もう残っていない。「わ、わ… |
| room_mage_apprentice_action_c_kai_max | ルルナ・行動C・生活支援・快楽値最大 | ルルナ | キャラ |  | [events/room_mage_apprentice_action_c_kai_max.png](events/room_mage_apprentice_action_c_kai_max.png) | 王の寝所に連れ込まれた日々が、ルルナを変えた。今夜、彼女は自分から王の腕の中に収まりに来た。「……ねえ王さま、今… |
| room_mage_apprentice_action_c_kaimax | ルルナ・行動C・生活支援・快楽値最大 | ルルナ | キャラ |  | [events/room_mage_apprentice_action_c_kaimax.png](events/room_mage_apprentice_action_c_kaimax.png) | 呼ばれたルルナは俯きながらも、王の寝所への道を間違えなかった。体はもう、この巣穴の夜を覚えてしまっている。「……… |
| room_mage_apprentice_action_c_ze_max | ルルナ・行動C・生活支援・絶望値最大 | ルルナ | キャラ | CG | [events/room_mage_apprentice_action_c_ze_max.png](events/room_mage_apprentice_action_c_ze_max.png) | 夜伽に召されたルルナは、抵抗どころか感情すら見せず、巣穴の奥へ連れられていった。人形のような静けさだった。「……… |
| room_mage_apprentice_action_c_zemax | ルルナ・行動C・生活支援・絶望値最大 | ルルナ | キャラ |  | [events/room_mage_apprentice_action_c_zemax.png](events/room_mage_apprentice_action_c_zemax.png) | 夜伽に召されても、ルルナは抵抗しなくなった。されるがままに巣穴の奥へ連れられ、静かに目を伏せる。「……ねえ、結界… |
| room_maid_action_a_default | メイファ・行動A・対話・通常 | メイファ | キャラ |  | [events/room_maid_action_a_default.png](events/room_maid_action_a_default.png) | 巣穴の部屋。松明の明かりの下で、メイファは王と向き合わされていた。外の世界の話は、もう届かない。「お、お待ちくだ… |
| room_maid_action_a_kai_max | メイファ・行動A・対話・快楽値最大 | メイファ | キャラ | CG | [events/room_maid_action_a_kai_max.png](events/room_maid_action_a_kai_max.png) | 快楽に堕ちたメイファは、王の言葉を聞くだけで頬を染める。巣穴の部屋で、二人きりの時間が始まった。「……今夜のご用… |
| room_maid_action_a_kaimax | メイファ・行動A・対話・快楽値最大 | メイファ | キャラ |  | [events/room_maid_action_a_kaimax.png](events/room_maid_action_a_kaimax.png) | 巣穴の部屋。王の言葉を聞くメイファの頬が、日に日に火照るようになっていた。抵抗の言葉は、もう形だけだ。「……完璧… |
| room_maid_action_a_ze_max | メイファ・行動A・対話・絶望値最大 | メイファ | キャラ | CG | [events/room_maid_action_a_ze_max.png](events/room_maid_action_a_ze_max.png) | 心が底まで沈んだメイファ。王の言葉は、水面に落ちる雫のように、小さな波紋だけを残して消えた。「……お仕え、いたし… |
| room_maid_action_a_zemax | メイファ・行動A・対話・絶望値最大 | メイファ | キャラ |  | [events/room_maid_action_a_zemax.png](events/room_maid_action_a_zemax.png) | 絶望が静かに積もっていく。メイファは王の言葉を聞いているのか、いないのか、虚ろな目で壁を見ていた。「……時間通り… |
| room_maid_action_b_default | メイファ・行動B・訓練・通常 | メイファ | キャラ |  | [events/room_maid_action_b_default.png](events/room_maid_action_b_default.png) | 訓練と称して巣穴の広間に呼び出されたメイファ。逃げ場のない視線の中で、王の躾が静かに進む。「お、お待ちください。… |
| room_maid_action_b_kai_max | メイファ・行動B・訓練・快楽値最大 | メイファ | キャラ | CG | [events/room_maid_action_b_kai_max.png](events/room_maid_action_b_kai_max.png) | 躾の時間は、メイファにとってご褒美の時間に変わっていた。王の号令に、彼女は熱のこもった目で応える。「……今夜のご… |
| room_maid_action_b_kaimax | メイファ・行動B・訓練・快楽値最大 | メイファ | キャラ |  | [events/room_maid_action_b_kaimax.png](events/room_maid_action_b_kaimax.png) | 躾の最中、メイファの呼吸が乱れる。訓練のはずの時間が、彼女の体に別の意味を持ち始めていた。王は見逃さない。「……… |
| room_maid_action_b_ze_max | メイファ・行動B・訓練・絶望値最大 | メイファ | キャラ | CG | [events/room_maid_action_b_ze_max.png](events/room_maid_action_b_ze_max.png) | 巣穴の決まりだけが体に残った。メイファは無表情で号令をこなし、心はもうどこにもいなかった。「……お仕え、いたしま… |
| room_maid_action_b_zemax | メイファ・行動B・訓練・絶望値最大 | メイファ | キャラ |  | [events/room_maid_action_b_zemax.png](events/room_maid_action_b_zemax.png) | 躾の号令に、メイファの体だけが反射で動く。心はどこか遠く、巣穴の天井を見上げたままだった。「……時間通りに、起き… |
| room_maid_action_c_default | メイファ・行動C・生活支援・通常 | メイファ | キャラ |  | [events/room_maid_action_c_default.png](events/room_maid_action_c_default.png) | 夜伽に召され、巣穴の奥の部屋へ連れてこられたメイファ。帰る道は、もう彼女の記憶から消えかけている。「お、お待ちく… |
| room_maid_action_c_kai_max | メイファ・行動C・生活支援・快楽値最大 | メイファ | キャラ | CG | [events/room_maid_action_c_kai_max.png](events/room_maid_action_c_kai_max.png) | 王の寝所に連れ込まれた日々が、メイファを変えた。今夜、彼女は自分から王の腕の中に収まりに来た。「……今夜のご用命… |
| room_maid_action_c_kaimax | メイファ・行動C・生活支援・快楽値最大 | メイファ | キャラ |  | [events/room_maid_action_c_kaimax.png](events/room_maid_action_c_kaimax.png) | 呼ばれたメイファは俯きながらも、王の寝所への道を間違えなかった。体はもう、この巣穴の夜を覚えてしまっている。「…… |
| room_maid_action_c_ze_max | メイファ・行動C・生活支援・絶望値最大 | メイファ | キャラ | CG | [events/room_maid_action_c_ze_max.png](events/room_maid_action_c_ze_max.png) | 王の寝所。メイファはされるがまま、虚ろな目で天井を見ていた。絶望の底は、こんなにも静かだ。「……お仕え、いたしま… |
| room_maid_action_c_zemax | メイファ・行動C・生活支援・絶望値最大 | メイファ | キャラ |  | [events/room_maid_action_c_zemax.png](events/room_maid_action_c_zemax.png) | 夜伽に召されても、メイファは抵抗しなくなった。されるがままに巣穴の奥へ連れられ、静かに目を伏せる。「……時間通り… |
| room_princess_action_a_default | 姫・行動A・対話・通常 | リーリア | キャラ |  | [events/room_princess_action_a_default.png](events/room_princess_action_a_default.png) | 巣穴の奥の部屋に連れ込まれたリーリアは、土壁を背に震えていた。王の言葉が、逃げ場のない静けさの中で低く響く。「わ… |
| room_princess_action_a_kai_max | 姫・行動A・対話・快楽値最大 | リーリア | キャラ | CG | [events/room_princess_action_a_kai_max.png](events/room_princess_action_a_kai_max.png) | もう抵抗の演技すらしない。リーリアは王の前に座り、甘えるような目で見上げた。彼女の世界は、この巣穴で完結している… |
| room_princess_action_a_kaimax | 姫・行動A・対話・快楽値最大 | リーリア | キャラ |  | [events/room_princess_action_a_kaimax.png](events/room_princess_action_a_kaimax.png) | 言葉で屈服させる時間。リーリアの視線は王から逸らせず、指先が小さく震えていた。心と体の答えが、ずれ始めている。「… |
| room_princess_action_a_ze_max | 姫・行動A・対話・絶望値最大 | リーリア | キャラ | CG | [events/room_princess_action_a_ze_max.png](events/room_princess_action_a_ze_max.png) | 心が底まで沈んだリーリア。王の言葉は、水面に落ちる雫のように、小さな波紋だけを残して消えた。「……わたくしは……… |
| room_princess_action_a_zemax | 姫・行動A・対話・絶望値最大 | リーリア | キャラ |  | [events/room_princess_action_a_zemax.png](events/room_princess_action_a_zemax.png) | 巣穴に連れ込まれてから、幾度夜を越えただろう。リーリアの瞳から、少しずつ光が失われていく。王の言葉にも、反応が鈍… |
| room_princess_action_b_default | 姫・行動B・訓練・通常 | リーリア | キャラ |  | [events/room_princess_action_b_default.png](events/room_princess_action_b_default.png) | 巣穴での躾が始まる。連れ込まれたリーリアは、王の前に立たされ、震える膝で号令を聞いていた。「わたくしは王国の第一… |
| room_princess_action_b_kai_max | 姫・行動B・訓練・快楽値最大 | リーリア | キャラ | CG | [events/room_princess_action_b_kai_max.png](events/room_princess_action_b_kai_max.png) | 巣穴の訓練場。王の手が触れると、リーリアは待ちかねたように体を預けた。訓練の意味は、もう二人だけのものだ。「……… |
| room_princess_action_b_kaimax | 姫・行動B・訓練・快楽値最大 | リーリア | キャラ |  | [events/room_princess_action_b_kaimax.png](events/room_princess_action_b_kaimax.png) | 訓練と称した躾の中で、リーリアは自分の変化に気づき、目を伏せた。頬の熱は、誤魔化せなかった。「……王女としての矜… |
| room_princess_action_b_ze_max | 姫・行動B・訓練・絶望値最大 | リーリア | キャラ | CG | [events/room_princess_action_b_ze_max.png](events/room_princess_action_b_ze_max.png) | 壊れたあとの静けさが、訓練場を満たしていた。リーリアは言われるままに動き、言われなければ止まったままだった。「…… |
| room_princess_action_b_zemax | 姫・行動B・訓練・絶望値最大 | リーリア | キャラ |  | [events/room_princess_action_b_zemax.png](events/room_princess_action_b_zemax.png) | 躾の号令に、リーリアの体だけが反射で動く。心はどこか遠く、巣穴の天井を見上げたままだった。「……国の未来を憂う気… |
| room_princess_action_c_default | 姫・行動C・生活支援・通常 | リーリア | キャラ |  | [events/room_princess_action_c_default.png](events/room_princess_action_c_default.png) | 巣穴の夜は長い。王に呼ばれたリーリアは、震える足で自ら扉を開けた。逃げるという選択肢は、もう残っていない。「わた… |
| room_princess_action_c_kai_max | 姫・行動C・生活支援・快楽値最大 | リーリア | キャラ | CG | [events/room_princess_action_c_kai_max.png](events/room_princess_action_c_kai_max.png) | 夜伽の支度を済ませたリーリアが、自ら王の寝所の扉を開けた。巣穴の夜は、彼女にとって一日の始まりだった。「……今夜… |
| room_princess_action_c_kaimax | 姫・行動C・生活支援・快楽値最大 | リーリア | キャラ |  | [events/room_princess_action_c_kaimax.png](events/room_princess_action_c_kaimax.png) | 呼ばれたリーリアは俯きながらも、王の寝所への道を間違えなかった。体はもう、この巣穴の夜を覚えてしまっている。「…… |
| room_princess_action_c_ze_max | 姫・行動C・生活支援・絶望値最大 | リーリア | キャラ | CG | [events/room_princess_action_c_ze_max.png](events/room_princess_action_c_ze_max.png) | 王の寝所。リーリアはされるがまま、虚ろな目で天井を見ていた。絶望の底は、こんなにも静かだ。「……わたくしは……。… |
| room_princess_action_c_zemax | 姫・行動C・生活支援・絶望値最大 | リーリア | キャラ |  | [events/room_princess_action_c_zemax.png](events/room_princess_action_c_zemax.png) | 巣穴の夜。呼ばれたリーリアは無言で扉を開け、無言で王の前に立った。感情の起伏が、日に日に平らになっていく。「……… |
| room_sister_action_a_default | シスター・行動A・対話・通常 | セレス | キャラ |  | [events/room_sister_action_a_default.png](events/room_sister_action_a_default.png) | 捕らえられ、巣穴に連れ込まれたセレスの前に、王がゆっくりと座る。言葉の一つひとつが、縄のように彼女を縛っていく。… |
| room_sister_action_a_kai_max | シスター・行動A・対話・快楽値最大 | セレス | キャラ | CG | [events/room_sister_action_a_kai_max.png](events/room_sister_action_a_kai_max.png) | 王の声が聞こえただけで、セレスの体が小さく震えた。快楽に堕ちた女の反応は、素直で分かりやすい。王は笑みを浮かべた… |
| room_sister_action_a_kaimax | シスター・行動A・対話・快楽値最大 | セレス | キャラ |  | [events/room_sister_action_a_kaimax.png](events/room_sister_action_a_kaimax.png) | 言葉で屈服させる時間。セレスの視線は王から逸らせず、指先が小さく震えていた。心と体の答えが、ずれ始めている。「…… |
| room_sister_action_a_ze_max | シスター・行動A・対話・絶望値最大 | セレス | キャラ | CG | [events/room_sister_action_a_ze_max.png](events/room_sister_action_a_ze_max.png) | 心が底まで沈んだセレス。王の言葉は、水面に落ちる雫のように、小さな波紋だけを残して消えた。「……かみ、さま……。… |
| room_sister_action_a_zemax | シスター・行動A・対話・絶望値最大 | セレス | キャラ |  | [events/room_sister_action_a_zemax.png](events/room_sister_action_a_zemax.png) | 絶望が静かに積もっていく。セレスは王の言葉を聞いているのか、いないのか、虚ろな目で壁を見ていた。「……祈りの言葉… |
| room_sister_action_b_default | シスター・行動B・訓練・通常 | セレス | キャラ |  | [events/room_sister_action_b_default.png](events/room_sister_action_b_default.png) | 巣穴での躾が始まる。連れ込まれたセレスは、王の前に立たされ、震える膝で号令を聞いていた。「……神のご加護を。……… |
| room_sister_action_b_kai_max | シスター・行動B・訓練・快楽値最大 | セレス | キャラ | CG | [events/room_sister_action_b_kai_max.png](events/room_sister_action_b_kai_max.png) | 躾の時間は、セレスにとってご褒美の時間に変わっていた。王の号令に、彼女は熱のこもった目で応える。「……今夜も、私… |
| room_sister_action_b_kaimax | シスター・行動B・訓練・快楽値最大 | セレス | キャラ |  | [events/room_sister_action_b_kaimax.png](events/room_sister_action_b_kaimax.png) | 躾の最中、セレスの呼吸が乱れる。訓練のはずの時間が、彼女の体に別の意味を持ち始めていた。王は見逃さない。「……い… |
| room_sister_action_b_ze_max | シスター・行動B・訓練・絶望値最大 | セレス | キャラ | CG | [events/room_sister_action_b_ze_max.png](events/room_sister_action_b_ze_max.png) | 巣穴の決まりだけが体に残った。セレスは無表情で号令をこなし、心はもうどこにもいなかった。「……かみ、さま……。…… |
| room_sister_action_b_zemax | シスター・行動B・訓練・絶望値最大 | セレス | キャラ |  | [events/room_sister_action_b_zemax.png](events/room_sister_action_b_zemax.png) | 訓練場に連れ出されたセレスの動きは正確だが、そこに意志はない。王は満足げにその様子を見ていた。「……祈りの言葉が… |
| room_sister_action_c_default | シスター・行動C・生活支援・通常 | セレス | キャラ |  | [events/room_sister_action_c_default.png](events/room_sister_action_c_default.png) | 夜、王の寝所に召されたセレスが、連れ込まれた巣穴の奥で小さく震えていた。扉の閉まる音が、静かに響いた。「……神の… |
| room_sister_action_c_kai_max | シスター・行動C・生活支援・快楽値最大 | セレス | キャラ | CG | [events/room_sister_action_c_kai_max.png](events/room_sister_action_c_kai_max.png) | 王の寝所に連れ込まれた日々が、セレスを変えた。今夜、彼女は自分から王の腕の中に収まりに来た。「……今夜も、私の部… |
| room_sister_action_c_kaimax | シスター・行動C・生活支援・快楽値最大 | セレス | キャラ |  | [events/room_sister_action_c_kaimax.png](events/room_sister_action_c_kaimax.png) | 夜伽に召されたセレスの足取りは、以前より迷いがなかった。巣穴の奥へ連れられながら、彼女の体は期待に震えていた。「… |
| room_sister_action_c_ze_max | シスター・行動C・生活支援・絶望値最大 | セレス | キャラ | CG | [events/room_sister_action_c_ze_max.png](events/room_sister_action_c_ze_max.png) | 呼ばれれば来る。触れられれば、わずかに反応する。壊れたセレスの夜が、巣穴で静かに始まった。「……かみ、さま……。… |
| room_sister_action_c_zemax | シスター・行動C・生活支援・絶望値最大 | セレス | キャラ |  | [events/room_sister_action_c_zemax.png](events/room_sister_action_c_zemax.png) | 王の寝所に連れ込まれたセレスの体から、力が抜けていた。絶望は、音もなく人を変えていく。「……祈りの言葉が、途中で… |
| room_swordswoman_action_a_default | 剣士・行動A・対話・通常 | レイラ | キャラ |  | [events/room_swordswoman_action_a_default.png](events/room_swordswoman_action_a_default.png) | 巣穴の奥の部屋に連れ込まれたレイラは、土壁を背に震えていた。王の言葉が、逃げ場のない静けさの中で低く響く。「……… |
| room_swordswoman_action_a_kai_max | 剣士・行動A・対話・快楽値最大 | レイラ | キャラ | CG | [events/room_swordswoman_action_a_kai_max.png](events/room_swordswoman_action_a_kai_max.png) | もう抵抗の演技すらしない。レイラは王の前に座り、甘えるような目で見上げた。彼女の世界は、この巣穴で完結している。… |
| room_swordswoman_action_a_kaimax | 剣士・行動A・対話・快楽値最大 | レイラ | キャラ |  | [events/room_swordswoman_action_a_kaimax.png](events/room_swordswoman_action_a_kaimax.png) | 巣穴の部屋。王の言葉を聞くレイラの頬が、日に日に火照るようになっていた。抵抗の言葉は、もう形だけだ。「……不覚だ… |
| room_swordswoman_action_a_ze_max | 剣士・行動A・対話・絶望値最大 | レイラ | キャラ | CG | [events/room_swordswoman_action_a_ze_max.png](events/room_swordswoman_action_a_ze_max.png) | 絶望に暮れ、壊れてしまったレイラが、巣穴の部屋の隅に座っていた。王が名を呼んでも、返事は遅く、短い。「…………。… |
| room_swordswoman_action_a_zemax | 剣士・行動A・対話・絶望値最大 | レイラ | キャラ |  | [events/room_swordswoman_action_a_zemax.png](events/room_swordswoman_action_a_zemax.png) | 希望を数えることをやめたレイラが、巣穴の部屋で静かに座っていた。王の問いかけに、答えが返るまで間がある。「……剣… |
| room_swordswoman_action_b_default | 剣士・行動B・訓練・通常 | レイラ | キャラ |  | [events/room_swordswoman_action_b_default.png](events/room_swordswoman_action_b_default.png) | 巣穴の決まりを体に覚え込ませる時間だ。レイラは俯き、王の声だけが部屋を支配していた。「……剣を取り上げられても、… |
| room_swordswoman_action_b_kai_max | 剣士・行動B・訓練・快楽値最大 | レイラ | キャラ | CG | [events/room_swordswoman_action_b_kai_max.png](events/room_swordswoman_action_b_kai_max.png) | 巣穴の訓練場。王の手が触れると、レイラは待ちかねたように体を預けた。訓練の意味は、もう二人だけのものだ。「……今… |
| room_swordswoman_action_b_kaimax | 剣士・行動B・訓練・快楽値最大 | レイラ | キャラ |  | [events/room_swordswoman_action_b_kaimax.png](events/room_swordswoman_action_b_kaimax.png) | 訓練と称した躾の中で、レイラは自分の変化に気づき、目を伏せた。頬の熱は、誤魔化せなかった。「……不覚だ。……あな… |
| room_swordswoman_action_b_ze_max | 剣士・行動B・訓練・絶望値最大 | レイラ | キャラ | CG | [events/room_swordswoman_action_b_ze_max.png](events/room_swordswoman_action_b_ze_max.png) | 巣穴の決まりだけが体に残った。レイラは無表情で号令をこなし、心はもうどこにもいなかった。「…………。……ああ、あ… |
| room_swordswoman_action_b_zemax | 剣士・行動B・訓練・絶望値最大 | レイラ | キャラ |  | [events/room_swordswoman_action_b_zemax.png](events/room_swordswoman_action_b_zemax.png) | 躾の号令に、レイラの体だけが反射で動く。心はどこか遠く、巣穴の天井を見上げたままだった。「……剣は嘘をつかない。… |
| room_swordswoman_action_c_default | 剣士・行動C・生活支援・通常 | レイラ | キャラ |  | [events/room_swordswoman_action_c_default.png](events/room_swordswoman_action_c_default.png) | 夜伽に召され、巣穴の奥の部屋へ連れてこられたレイラ。帰る道は、もう彼女の記憶から消えかけている。「……剣を取り上… |
| room_swordswoman_action_c_kai_max | 剣士・行動C・生活支援・快楽値最大 | レイラ | キャラ | CG | [events/room_swordswoman_action_c_kai_max.png](events/room_swordswoman_action_c_kai_max.png) | 王の寝所に連れ込まれた日々が、レイラを変えた。今夜、彼女は自分から王の腕の中に収まりに来た。「……今夜は、私の部… |
| room_swordswoman_action_c_kaimax | 剣士・行動C・生活支援・快楽値最大 | レイラ | キャラ |  | [events/room_swordswoman_action_c_kaimax.png](events/room_swordswoman_action_c_kaimax.png) | 夜伽に召されたレイラの足取りは、以前より迷いがなかった。巣穴の奥へ連れられながら、彼女の体は期待に震えていた。「… |
| room_swordswoman_action_c_ze_max | 剣士・行動C・生活支援・絶望値最大 | レイラ | キャラ | CG | [events/room_swordswoman_action_c_ze_max.png](events/room_swordswoman_action_c_ze_max.png) | 夜伽に召されたレイラは、抵抗どころか感情すら見せず、巣穴の奥へ連れられていった。人形のような静けさだった。「……… |
| room_swordswoman_action_c_zemax | 剣士・行動C・生活支援・絶望値最大 | レイラ | キャラ |  | [events/room_swordswoman_action_c_zemax.png](events/room_swordswoman_action_c_zemax.png) | 巣穴の夜。呼ばれたレイラは無言で扉を開け、無言で王の前に立った。感情の起伏が、日に日に平らになっていく。「……剣… |
| room_thief_action_a_default | シルヴィ・行動A・対話・通常 | シルヴィ | キャラ |  | [events/room_thief_action_a_default.png](events/room_thief_action_a_default.png) | 捕らえられ、巣穴に連れ込まれたシルヴィの前に、王がゆっくりと座る。言葉の一つひとつが、縄のように彼女を縛っていく… |
| room_thief_action_a_kai_max | シルヴィ・行動A・対話・快楽値最大 | シルヴィ | キャラ | CG | [events/room_thief_action_a_kai_max.png](events/room_thief_action_a_kai_max.png) | 王の声が聞こえただけで、シルヴィの体が小さく震えた。快楽に堕ちた女の反応は、素直で分かりやすい。王は笑みを浮かべ… |
| room_thief_action_a_kaimax | シルヴィ・行動A・対話・快楽値最大 | シルヴィ | キャラ |  | [events/room_thief_action_a_kaimax.png](events/room_thief_action_a_kaimax.png) | 巣穴の部屋。王の言葉を聞くシルヴィの頬が、日に日に火照るようになっていた。抵抗の言葉は、もう形だけだ。「……やば… |
| room_thief_action_a_ze_max | シルヴィ・行動A・対話・絶望値最大 | シルヴィ | キャラ | CG | [events/room_thief_action_a_ze_max.png](events/room_thief_action_a_ze_max.png) | 絶望に暮れ、壊れてしまったシルヴィが、巣穴の部屋の隅に座っていた。王が名を呼んでも、返事は遅く、短い。「……あ…… |
| room_thief_action_a_zemax | シルヴィ・行動A・対話・絶望値最大 | シルヴィ | キャラ |  | [events/room_thief_action_a_zemax.png](events/room_thief_action_a_zemax.png) | 絶望が静かに積もっていく。シルヴィは王の言葉を聞いているのか、いないのか、虚ろな目で壁を見ていた。「……隠密の勘… |
| room_thief_action_b_default | シルヴィ・行動B・訓練・通常 | シルヴィ | キャラ |  | [events/room_thief_action_b_default.png](events/room_thief_action_b_default.png) | 訓練と称して巣穴の広間に呼び出されたシルヴィ。逃げ場のない視線の中で、王の躾が静かに進む。「おっと、見つかっちゃ… |
| room_thief_action_b_kai_max | シルヴィ・行動B・訓練・快楽値最大 | シルヴィ | キャラ | CG | [events/room_thief_action_b_kai_max.png](events/room_thief_action_b_kai_max.png) | 躾の時間は、シルヴィにとってご褒美の時間に変わっていた。王の号令に、彼女は熱のこもった目で応える。「……今夜、あ… |
| room_thief_action_b_kaimax | シルヴィ・行動B・訓練・快楽値最大 | シルヴィ | キャラ |  | [events/room_thief_action_b_kaimax.png](events/room_thief_action_b_kaimax.png) | 巣穴の訓練場。王の手が触れるたび、シルヴィの体が小さく跳ねる。抵抗する理由が、日に日に薄れていく。「……やばいな… |
| room_thief_action_b_ze_max | シルヴィ・行動B・訓練・絶望値最大 | シルヴィ | キャラ | CG | [events/room_thief_action_b_ze_max.png](events/room_thief_action_b_ze_max.png) | 躾の声に体だけが従う。シルヴィの瞳は虚ろで、巣穴のどこを見ているのか分からない。王は、その従順さを静かに確かめた… |
| room_thief_action_b_zemax | シルヴィ・行動B・訓練・絶望値最大 | シルヴィ | キャラ |  | [events/room_thief_action_b_zemax.png](events/room_thief_action_b_zemax.png) | 躾の号令に、シルヴィの体だけが反射で動く。心はどこか遠く、巣穴の天井を見上げたままだった。「……隠密の勘ってやつ… |
| room_thief_action_c_default | シルヴィ・行動C・生活支援・通常 | シルヴィ | キャラ |  | [events/room_thief_action_c_default.png](events/room_thief_action_c_default.png) | 夜、王の寝所に召されたシルヴィが、連れ込まれた巣穴の奥で小さく震えていた。扉の閉まる音が、静かに響いた。「おっと… |
| room_thief_action_c_kai_max | シルヴィ・行動C・生活支援・快楽値最大 | シルヴィ | キャラ | CG | [events/room_thief_action_c_kai_max.png](events/room_thief_action_c_kai_max.png) | 夜伽の支度を済ませたシルヴィが、自ら王の寝所の扉を開けた。巣穴の夜は、彼女にとって一日の始まりだった。「……今夜… |
| room_thief_action_c_kaimax | シルヴィ・行動C・生活支援・快楽値最大 | シルヴィ | キャラ |  | [events/room_thief_action_c_kaimax.png](events/room_thief_action_c_kaimax.png) | 呼ばれたシルヴィは俯きながらも、王の寝所への道を間違えなかった。体はもう、この巣穴の夜を覚えてしまっている。「…… |
| room_thief_action_c_ze_max | シルヴィ・行動C・生活支援・絶望値最大 | シルヴィ | キャラ | CG | [events/room_thief_action_c_ze_max.png](events/room_thief_action_c_ze_max.png) | 呼ばれれば来る。触れられれば、わずかに反応する。壊れたシルヴィの夜が、巣穴で静かに始まった。「……あ……。……う… |
| room_thief_action_c_zemax | シルヴィ・行動C・生活支援・絶望値最大 | シルヴィ | キャラ |  | [events/room_thief_action_c_zemax.png](events/room_thief_action_c_zemax.png) | 王の寝所に連れ込まれたシルヴィの体から、力が抜けていた。絶望は、音もなく人を変えていく。「……隠密の勘ってやつが… |
| room_town_girl_01_action_a_default | サラ・行動A・対話・通常 | サラ | キャラ |  | [events/room_town_girl_01_action_a_default.png](events/room_town_girl_01_action_a_default.png) | 巣穴の奥の部屋に連れ込まれたサラは、土壁を背に震えていた。王の言葉が、逃げ場のない静けさの中で低く響く。「……本… |
| room_town_girl_01_action_a_kai_max | サラ・行動A・対話・快楽値最大 | サラ | キャラ |  | [events/room_town_girl_01_action_a_kai_max.png](events/room_town_girl_01_action_a_kai_max.png) | 快楽に堕ちたサラは、王の言葉を聞くだけで頬を染める。巣穴の部屋で、二人きりの時間が始まった。「……今夜の記録は、… |
| room_town_girl_01_action_a_kaimax | サラ・行動A・対話・快楽値最大 | サラ | キャラ |  | [events/room_town_girl_01_action_a_kaimax.png](events/room_town_girl_01_action_a_kaimax.png) | 連れ込まれた当初とは違う。サラは王の声に体を震わせながらも、その目には熱が宿り始めていた。「……理屈では分かって… |
| room_town_girl_01_action_a_ze_max | サラ・行動A・対話・絶望値最大 | サラ | キャラ | CG | [events/room_town_girl_01_action_a_ze_max.png](events/room_town_girl_01_action_a_ze_max.png) | 心が底まで沈んだサラ。王の言葉は、水面に落ちる雫のように、小さな波紋だけを残して消えた。「…………本の、字が、読… |
| room_town_girl_01_action_a_zemax | サラ・行動A・対話・絶望値最大 | サラ | キャラ |  | [events/room_town_girl_01_action_a_zemax.png](events/room_town_girl_01_action_a_zemax.png) | 希望を数えることをやめたサラが、巣穴の部屋で静かに座っていた。王の問いかけに、答えが返るまで間がある。「……観察… |
| room_town_girl_01_action_b_default | サラ・行動B・訓練・通常 | サラ | キャラ |  | [events/room_town_girl_01_action_b_default.png](events/room_town_girl_01_action_b_default.png) | 巣穴での躾が始まる。連れ込まれたサラは、王の前に立たされ、震える膝で号令を聞いていた。「……本で読んだゴブリンと… |
| room_town_girl_01_action_b_kai_max | サラ・行動B・訓練・快楽値最大 | サラ | キャラ |  | [events/room_town_girl_01_action_b_kai_max.png](events/room_town_girl_01_action_b_kai_max.png) | 躾の時間は、サラにとってご褒美の時間に変わっていた。王の号令に、彼女は熱のこもった目で応える。「……今夜の記録は… |
| room_town_girl_01_action_b_kaimax | サラ・行動B・訓練・快楽値最大 | サラ | キャラ |  | [events/room_town_girl_01_action_b_kaimax.png](events/room_town_girl_01_action_b_kaimax.png) | 訓練と称した躾の中で、サラは自分の変化に気づき、目を伏せた。頬の熱は、誤魔化せなかった。「……理屈では分かってい… |
| room_town_girl_01_action_b_ze_max | サラ・行動B・訓練・絶望値最大 | サラ | キャラ | CG | [events/room_town_girl_01_action_b_ze_max.png](events/room_town_girl_01_action_b_ze_max.png) | 躾の声に体だけが従う。サラの瞳は虚ろで、巣穴のどこを見ているのか分からない。王は、その従順さを静かに確かめた。「… |
| room_town_girl_01_action_b_zemax | サラ・行動B・訓練・絶望値最大 | サラ | キャラ |  | [events/room_town_girl_01_action_b_zemax.png](events/room_town_girl_01_action_b_zemax.png) | 躾の号令に、サラの体だけが反射で動く。心はどこか遠く、巣穴の天井を見上げたままだった。「……観察記録が、続かなく… |
| room_town_girl_01_action_c_default | サラ・行動C・生活支援・通常 | サラ | キャラ |  | [events/room_town_girl_01_action_c_default.png](events/room_town_girl_01_action_c_default.png) | 夜、王の寝所に召されたサラが、連れ込まれた巣穴の奥で小さく震えていた。扉の閉まる音が、静かに響いた。「……本で読… |
| room_town_girl_01_action_c_kai_max | サラ・行動C・生活支援・快楽値最大 | サラ | キャラ |  | [events/room_town_girl_01_action_c_kai_max.png](events/room_town_girl_01_action_c_kai_max.png) | 呼ばれなくても、サラは王の気配を探して巣穴を彷徨う。今夜も彼女は、王の部屋の前で待っていた。「……今夜の記録は、… |
| room_town_girl_01_action_c_kaimax | サラ・行動C・生活支援・快楽値最大 | サラ | キャラ |  | [events/room_town_girl_01_action_c_kaimax.png](events/room_town_girl_01_action_c_kaimax.png) | 巣穴の夜。王を待つ時間が、サラの中でいつの間にか一番長い時間になっていた。扉の音に、体が先に反応する。「……理屈… |
| room_town_girl_01_action_c_ze_max | サラ・行動C・生活支援・絶望値最大 | サラ | キャラ | CG | [events/room_town_girl_01_action_c_ze_max.png](events/room_town_girl_01_action_c_ze_max.png) | 呼ばれれば来る。触れられれば、わずかに反応する。壊れたサラの夜が、巣穴で静かに始まった。「…………本の、字が、読… |
| room_town_girl_01_action_c_zemax | サラ・行動C・生活支援・絶望値最大 | サラ | キャラ |  | [events/room_town_girl_01_action_c_zemax.png](events/room_town_girl_01_action_c_zemax.png) | 王の寝所に連れ込まれたサラの体から、力が抜けていた。絶望は、音もなく人を変えていく。「……観察記録が、続かなくな… |
| room_town_girl_02_action_a_default | ティア・行動A・対話・通常 | ティア | キャラ |  | [events/room_town_girl_02_action_a_default.png](events/room_town_girl_02_action_a_default.png) | 巣穴の部屋。松明の明かりの下で、ティアは王と向き合わされていた。外の世界の話は、もう届かない。「ちょっと、こんな… |
| room_town_girl_02_action_a_kai_max | ティア・行動A・対話・快楽値最大 | ティア | キャラ | CG | [events/room_town_girl_02_action_a_kai_max.png](events/room_town_girl_02_action_a_kai_max.png) | 快楽に堕ちたティアは、王の言葉を聞くだけで頬を染める。巣穴の部屋で、二人きりの時間が始まった。「……ねえ、今夜は… |
| room_town_girl_02_action_a_kaimax | ティア・行動A・対話・快楽値最大 | ティア | キャラ |  | [events/room_town_girl_02_action_a_kaimax.png](events/room_town_girl_02_action_a_kaimax.png) | 巣穴の部屋。王の言葉を聞くティアの頬が、日に日に火照るようになっていた。抵抗の言葉は、もう形だけだ。「……なによ… |
| room_town_girl_02_action_a_ze_max | ティア・行動A・対話・絶望値最大 | ティア | キャラ | CG | [events/room_town_girl_02_action_a_ze_max.png](events/room_town_girl_02_action_a_ze_max.png) | 心が底まで沈んだティア。王の言葉は、水面に落ちる雫のように、小さな波紋だけを残して消えた。「……あ……。……うん… |
| room_town_girl_02_action_a_zemax | ティア・行動A・対話・絶望値最大 | ティア | キャラ |  | [events/room_town_girl_02_action_a_zemax.png](events/room_town_girl_02_action_a_zemax.png) | 希望を数えることをやめたティアが、巣穴の部屋で静かに座っていた。王の問いかけに、答えが返るまで間がある。「……お… |
| room_town_girl_02_action_b_default | ティア・行動B・訓練・通常 | ティア | キャラ |  | [events/room_town_girl_02_action_b_default.png](events/room_town_girl_02_action_b_default.png) | 巣穴の決まりを体に覚え込ませる時間だ。ティアは俯き、王の声だけが部屋を支配していた。「ちょっと、こんな土だらけの… |
| room_town_girl_02_action_b_kai_max | ティア・行動B・訓練・快楽値最大 | ティア | キャラ | CG | [events/room_town_girl_02_action_b_kai_max.png](events/room_town_girl_02_action_b_kai_max.png) | 号令のたびに、ティアの体が素直に反応する。王の躾は完成していた。彼女はもう、巣穴の外の世界を思い出さない。「……… |
| room_town_girl_02_action_b_kaimax | ティア・行動B・訓練・快楽値最大 | ティア | キャラ |  | [events/room_town_girl_02_action_b_kaimax.png](events/room_town_girl_02_action_b_kaimax.png) | 訓練と称した躾の中で、ティアは自分の変化に気づき、目を伏せた。頬の熱は、誤魔化せなかった。「……なによ、急に優し… |
| room_town_girl_02_action_b_ze_max | ティア・行動B・訓練・絶望値最大 | ティア | キャラ | CG | [events/room_town_girl_02_action_b_ze_max.png](events/room_town_girl_02_action_b_ze_max.png) | 壊れたあとの静けさが、訓練場を満たしていた。ティアは言われるままに動き、言われなければ止まったままだった。「……… |
| room_town_girl_02_action_b_zemax | ティア・行動B・訓練・絶望値最大 | ティア | キャラ |  | [events/room_town_girl_02_action_b_zemax.png](events/room_town_girl_02_action_b_zemax.png) | 躾の号令に、ティアの体だけが反射で動く。心はどこか遠く、巣穴の天井を見上げたままだった。「……おしゃれなんて、も… |
| room_town_girl_02_action_c_default | ティア・行動C・生活支援・通常 | ティア | キャラ |  | [events/room_town_girl_02_action_c_default.png](events/room_town_girl_02_action_c_default.png) | 巣穴の夜は長い。王に呼ばれたティアは、震える足で自ら扉を開けた。逃げるという選択肢は、もう残っていない。「ちょっ… |
| room_town_girl_02_action_c_kai_max | ティア・行動C・生活支援・快楽値最大 | ティア | キャラ | CG | [events/room_town_girl_02_action_c_kai_max.png](events/room_town_girl_02_action_c_kai_max.png) | 夜伽の支度を済ませたティアが、自ら王の寝所の扉を開けた。巣穴の夜は、彼女にとって一日の始まりだった。「……ねえ、… |
| room_town_girl_02_action_c_kaimax | ティア・行動C・生活支援・快楽値最大 | ティア | キャラ |  | [events/room_town_girl_02_action_c_kaimax.png](events/room_town_girl_02_action_c_kaimax.png) | 巣穴の夜。王を待つ時間が、ティアの中でいつの間にか一番長い時間になっていた。扉の音に、体が先に反応する。「……な… |
| room_town_girl_02_action_c_ze_max | ティア・行動C・生活支援・絶望値最大 | ティア | キャラ | CG | [events/room_town_girl_02_action_c_ze_max.png](events/room_town_girl_02_action_c_ze_max.png) | 王の寝所。ティアはされるがまま、虚ろな目で天井を見ていた。絶望の底は、こんなにも静かだ。「……あ……。……うん。… |
| room_town_girl_02_action_c_zemax | ティア・行動C・生活支援・絶望値最大 | ティア | キャラ |  | [events/room_town_girl_02_action_c_zemax.png](events/room_town_girl_02_action_c_zemax.png) | 巣穴の夜。呼ばれたティアは無言で扉を開け、無言で王の前に立った。感情の起伏が、日に日に平らになっていく。「……お… |
| room_village_girl_01_action_a_default | ミナ・行動A・対話・通常 | ミナ | キャラ |  | [events/room_village_girl_01_action_a_default.png](events/room_village_girl_01_action_a_default.png) | 巣穴の奥の部屋に連れ込まれたミナは、土壁を背に震えていた。王の言葉が、逃げ場のない静けさの中で低く響く。「あ、あ… |
| room_village_girl_01_action_a_kai_max | ミナ・行動A・対話・快楽値最大 | ミナ | キャラ |  | [events/room_village_girl_01_action_a_kai_max.png](events/room_village_girl_01_action_a_kai_max.png) | 王の声が聞こえただけで、ミナの体が小さく震えた。快楽に堕ちた女の反応は、素直で分かりやすい。王は笑みを浮かべた。… |
| room_village_girl_01_action_a_kaimax | ミナ・行動A・対話・快楽値最大 | ミナ | キャラ |  | [events/room_village_girl_01_action_a_kaimax.png](events/room_village_girl_01_action_a_kaimax.png) | 巣穴の部屋。王の言葉を聞くミナの頬が、日に日に火照るようになっていた。抵抗の言葉は、もう形だけだ。「……だめ、で… |
| room_village_girl_01_action_a_ze_max | ミナ・行動A・対話・絶望値最大 | ミナ | キャラ | CG | [events/room_village_girl_01_action_a_ze_max.png](events/room_village_girl_01_action_a_ze_max.png) | 心が底まで沈んだミナ。王の言葉は、水面に落ちる雫のように、小さな波紋だけを残して消えた。「……あ……ミナ、です。… |
| room_village_girl_01_action_a_zemax | ミナ・行動A・対話・絶望値最大 | ミナ | キャラ |  | [events/room_village_girl_01_action_a_zemax.png](events/room_village_girl_01_action_a_zemax.png) | 絶望が静かに積もっていく。ミナは王の言葉を聞いているのか、いないのか、虚ろな目で壁を見ていた。「……もう、誰も来… |
| room_village_girl_01_action_b_default | ミナ・行動B・訓練・通常 | ミナ | キャラ |  | [events/room_village_girl_01_action_b_default.png](events/room_village_girl_01_action_b_default.png) | 巣穴の決まりを体に覚え込ませる時間だ。ミナは俯き、王の声だけが部屋を支配していた。「あ、あの……放してください…… |
| room_village_girl_01_action_b_kai_max | ミナ・行動B・訓練・快楽値最大 | ミナ | キャラ |  | [events/room_village_girl_01_action_b_kai_max.png](events/room_village_girl_01_action_b_kai_max.png) | 躾の時間は、ミナにとってご褒美の時間に変わっていた。王の号令に、彼女は熱のこもった目で応える。「……王様。……あ… |
| room_village_girl_01_action_b_kaimax | ミナ・行動B・訓練・快楽値最大 | ミナ | キャラ |  | [events/room_village_girl_01_action_b_kaimax.png](events/room_village_girl_01_action_b_kaimax.png) | 訓練と称した躾の中で、ミナは自分の変化に気づき、目を伏せた。頬の熱は、誤魔化せなかった。「……だめ、です。怖いは… |
| room_village_girl_01_action_b_ze_max | ミナ・行動B・訓練・絶望値最大 | ミナ | キャラ | CG | [events/room_village_girl_01_action_b_ze_max.png](events/room_village_girl_01_action_b_ze_max.png) | 巣穴の決まりだけが体に残った。ミナは無表情で号令をこなし、心はもうどこにもいなかった。「……あ……ミナ、です。…… |
| room_village_girl_01_action_b_zemax | ミナ・行動B・訓練・絶望値最大 | ミナ | キャラ |  | [events/room_village_girl_01_action_b_zemax.png](events/room_village_girl_01_action_b_zemax.png) | 繰り返される巣穴の躾。ミナの瞳は、もう何も映していないように見えた。「……もう、誰も来ないですよね。分かってるの… |
| room_village_girl_01_action_c_default | ミナ・行動C・生活支援・通常 | ミナ | キャラ |  | [events/room_village_girl_01_action_c_default.png](events/room_village_girl_01_action_c_default.png) | 夜、王の寝所に召されたミナが、連れ込まれた巣穴の奥で小さく震えていた。扉の閉まる音が、静かに響いた。「あ、あの…… |
| room_village_girl_01_action_c_kai_max | ミナ・行動C・生活支援・快楽値最大 | ミナ | キャラ |  | [events/room_village_girl_01_action_c_kai_max.png](events/room_village_girl_01_action_c_kai_max.png) | 呼ばれなくても、ミナは王の気配を探して巣穴を彷徨う。今夜も彼女は、王の部屋の前で待っていた。「……王様。……あの… |
| room_village_girl_01_action_c_kaimax | ミナ・行動C・生活支援・快楽値最大 | ミナ | キャラ |  | [events/room_village_girl_01_action_c_kaimax.png](events/room_village_girl_01_action_c_kaimax.png) | 夜伽に召されたミナの足取りは、以前より迷いがなかった。巣穴の奥へ連れられながら、彼女の体は期待に震えていた。「…… |
| room_village_girl_01_action_c_ze_max | ミナ・行動C・生活支援・絶望値最大 | ミナ | キャラ | CG | [events/room_village_girl_01_action_c_ze_max.png](events/room_village_girl_01_action_c_ze_max.png) | 呼ばれれば来る。触れられれば、わずかに反応する。壊れたミナの夜が、巣穴で静かに始まった。「……あ……ミナ、です。… |
| room_village_girl_01_action_c_zemax | ミナ・行動C・生活支援・絶望値最大 | ミナ | キャラ |  | [events/room_village_girl_01_action_c_zemax.png](events/room_village_girl_01_action_c_zemax.png) | 王の寝所に連れ込まれたミナの体から、力が抜けていた。絶望は、音もなく人を変えていく。「……もう、誰も来ないですよ… |
| room_village_girl_02_action_a_default | リタ・行動A・対話・通常 | リタ | キャラ |  | [events/room_village_girl_02_action_a_default.png](events/room_village_girl_02_action_a_default.png) | 捕らえられ、巣穴に連れ込まれたリタの前に、王がゆっくりと座る。言葉の一つひとつが、縄のように彼女を縛っていく。「… |
| room_village_girl_02_action_a_kai_max | リタ・行動A・対話・快楽値最大 | リタ | キャラ | CG | [events/room_village_girl_02_action_a_kai_max.png](events/room_village_girl_02_action_a_kai_max.png) | もう抵抗の演技すらしない。リタは王の前に座り、甘えるような目で見上げた。彼女の世界は、この巣穴で完結している。「… |
| room_village_girl_02_action_a_kaimax | リタ・行動A・対話・快楽値最大 | リタ | キャラ |  | [events/room_village_girl_02_action_a_kaimax.png](events/room_village_girl_02_action_a_kaimax.png) | 巣穴の部屋。王の言葉を聞くリタの頬が、日に日に火照るようになっていた。抵抗の言葉は、もう形だけだ。「……毅然とし… |
| room_village_girl_02_action_a_ze_max | リタ・行動A・対話・絶望値最大 | リタ | キャラ | CG | [events/room_village_girl_02_action_a_ze_max.png](events/room_village_girl_02_action_a_ze_max.png) | 心が底まで沈んだリタ。王の言葉は、水面に落ちる雫のように、小さな波紋だけを残して消えた。「……ミナは……。……あ… |
| room_village_girl_02_action_a_zemax | リタ・行動A・対話・絶望値最大 | リタ | キャラ |  | [events/room_village_girl_02_action_a_zemax.png](events/room_village_girl_02_action_a_zemax.png) | 巣穴に連れ込まれてから、幾度夜を越えただろう。リタの瞳から、少しずつ光が失われていく。王の言葉にも、反応が鈍い。… |
| room_village_girl_02_action_b_default | リタ・行動B・訓練・通常 | リタ | キャラ |  | [events/room_village_girl_02_action_b_default.png](events/room_village_girl_02_action_b_default.png) | 巣穴での躾が始まる。連れ込まれたリタは、王の前に立たされ、震える膝で号令を聞いていた。「ミナには手を出さないで。… |
| room_village_girl_02_action_b_kai_max | リタ・行動B・訓練・快楽値最大 | リタ | キャラ | CG | [events/room_village_girl_02_action_b_kai_max.png](events/room_village_girl_02_action_b_kai_max.png) | 躾の時間は、リタにとってご褒美の時間に変わっていた。王の号令に、彼女は熱のこもった目で応える。「……もう、強がり… |
| room_village_girl_02_action_b_kaimax | リタ・行動B・訓練・快楽値最大 | リタ | キャラ |  | [events/room_village_girl_02_action_b_kaimax.png](events/room_village_girl_02_action_b_kaimax.png) | 躾の最中、リタの呼吸が乱れる。訓練のはずの時間が、彼女の体に別の意味を持ち始めていた。王は見逃さない。「……毅然… |
| room_village_girl_02_action_b_ze_max | リタ・行動B・訓練・絶望値最大 | リタ | キャラ | CG | [events/room_village_girl_02_action_b_ze_max.png](events/room_village_girl_02_action_b_ze_max.png) | 躾の声に体だけが従う。リタの瞳は虚ろで、巣穴のどこを見ているのか分からない。王は、その従順さを静かに確かめた。「… |
| room_village_girl_02_action_b_zemax | リタ・行動B・訓練・絶望値最大 | リタ | キャラ |  | [events/room_village_girl_02_action_b_zemax.png](events/room_village_girl_02_action_b_zemax.png) | 訓練場に連れ出されたリタの動きは正確だが、そこに意志はない。王は満足げにその様子を見ていた。「……守る、って言い… |
| room_village_girl_02_action_c_default | リタ・行動C・生活支援・通常 | リタ | キャラ |  | [events/room_village_girl_02_action_c_default.png](events/room_village_girl_02_action_c_default.png) | 巣穴の夜は長い。王に呼ばれたリタは、震える足で自ら扉を開けた。逃げるという選択肢は、もう残っていない。「ミナには… |
| room_village_girl_02_action_c_kai_max | リタ・行動C・生活支援・快楽値最大 | リタ | キャラ | CG | [events/room_village_girl_02_action_c_kai_max.png](events/room_village_girl_02_action_c_kai_max.png) | 呼ばれなくても、リタは王の気配を探して巣穴を彷徨う。今夜も彼女は、王の部屋の前で待っていた。「……もう、強がりは… |
| room_village_girl_02_action_c_kaimax | リタ・行動C・生活支援・快楽値最大 | リタ | キャラ |  | [events/room_village_girl_02_action_c_kaimax.png](events/room_village_girl_02_action_c_kaimax.png) | 巣穴の夜。王を待つ時間が、リタの中でいつの間にか一番長い時間になっていた。扉の音に、体が先に反応する。「……毅然… |
| room_village_girl_02_action_c_ze_max | リタ・行動C・生活支援・絶望値最大 | リタ | キャラ | CG | [events/room_village_girl_02_action_c_ze_max.png](events/room_village_girl_02_action_c_ze_max.png) | 呼ばれれば来る。触れられれば、わずかに反応する。壊れたリタの夜が、巣穴で静かに始まった。「……ミナは……。……あ… |
| room_village_girl_02_action_c_zemax | リタ・行動C・生活支援・絶望値最大 | リタ | キャラ |  | [events/room_village_girl_02_action_c_zemax.png](events/room_village_girl_02_action_c_zemax.png) | 夜伽に召されても、リタは抵抗しなくなった。されるがままに巣穴の奥へ連れられ、静かに目を伏せる。「……守る、って言… |
| v4_encounter_adventurer_apprentice | 冒険者との出会い | — | シナリオ |  | [events/v4_encounter_adventurer_apprentice.png](events/v4_encounter_adventurer_apprentice.png) | 「街道でゴブリン退治の依頼が出てるんだ。……でもあんたたち、他のゴブリンと目が違う。……どういうことだ？」 |
| v4_encounter_knight | 騎士との出会い | — | シナリオ |  | [events/v4_encounter_knight.png](events/v4_encounter_knight.png) | 「街道の関門は私が守る。……最弱と侮るな、ではないな。お前たちは、もう最弱ではない」 |
| v4_encounter_mage | 魔術師との出会い | — | シナリオ |  | [events/v4_encounter_mage.png](events/v4_encounter_mage.png) | 「古代の扉を開けたいのでしょう？　……ふふ、その鍵は私の中にある。欲しければ、奪ってみせて」 |
| v4_encounter_mage_apprentice | ルルナとの出会い | — | シナリオ |  | [events/v4_encounter_mage_apprentice.png](events/v4_encounter_mage_apprentice.png) | 「結界の向こうに、ゴブリンさんの巣穴があるって本当？　ねえ、あたしに見せて！　……ダメって言っても、ついて行くけ… |
| v4_encounter_maid | メイファとの出会い | — | シナリオ |  | [events/v4_encounter_maid.png](events/v4_encounter_maid.png) | 「城への納品の途中です。……通していただけませんか？　……あら、そうはいかない、ですか」 |
| v4_encounter_princess | 姫との出会い | — | シナリオ |  | [events/v4_encounter_princess.png](events/v4_encounter_princess.png) | 「城の庭に、ゴブリンの王が来たという噂は本当でしたか。……わたくしは逃げません。お話を聞きましょう」 |
| v4_encounter_sister | シスターとの出会い | — | シナリオ |  | [events/v4_encounter_sister.png](events/v4_encounter_sister.png) | 「礼拝堂の結界が破られる日が来るとは……。……分かりました。私の祈りが届くか、試させてください」 |
| v4_encounter_swordswoman | 剣士との出会い | — | シナリオ |  | [events/v4_encounter_swordswoman.png](events/v4_encounter_swordswoman.png) | 「……剣を向けたくない相手もいる。……だが、砦を守るのが私の役目だ。……来い」 |
| v4_encounter_thief | シルヴィとの出会い | — | シナリオ |  | [events/v4_encounter_thief.png](events/v4_encounter_thief.png) | 「城の裏口の巡回中っと。……おや、珍しい侵入者。姫様に報告する前に、少し遊んでいこうかな」 |
| v4_encounter_town_girl_01 | サラとの出会い | — | シナリオ |  | [events/v4_encounter_town_girl_01.png](events/v4_encounter_town_girl_01.png) | 「その薬草籠……あら、巣穴の近くに生える種類ばかり。……少し、お話を聞かせてもらえますか」 |
