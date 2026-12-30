# 成人向けコアループ本格書き換え（2026-12-30、branch: feature/adult-core-rewrite）

## コアループ仕様（実装済み）

捕獲 → 巣穴の部屋へ配置 → 個別イベント/行動で **孕値** 上昇 → 孕値100で **妊娠** → ターン経過（妊娠期間 gestationTurns=1）で **出産イベント** がキュー → 出産で **ゴブリン勢力がキャラごとの産出数だけ増加** → **出産後の回復期間**（2〜4ターン、孕値は上がらない）→ 回復後に再び孕値を蓄積できる（周回可能）。

- 内部キー `hara` は互換のため維持。表示名は `conditionStats.hara.displayName = "孕値"`、`haraGeneration.statDisplayName = "孕値"`、UI/ガイド文も孕値に統一（内部ID `hara_max_*` 等は互換のため据え置き）。
- 状態: `pregnancyState` = none / pregnant / recovering、`recoveryTurnsRemaining`、`totalBirths`、`childrenBorn`（キャラ別）、`state.totalChildrenBorn`（全体累計）。
- 産出数（`haraGeneration.birthCount` = 従来 count）: ミナ2 / リタ2 / ルルナ3 / サラ3 / ティア3 / カノン3 / レイラ3 / セレス4 / エルミナ4 / アーディス4 / メイファ4 / シルヴィ5 / リーリア5。特殊能力付与（ルルナ=結界破り、エルミナ=開錠）は従来どおり出産イベント完了時に付与。
- 回復期間: `haraGeneration.recoveryTurns` = 2 + (level % 3) で2〜4ターン。回復中は行動不可・孕値上昇なし（モデル側でガード）。
- ストーリーイベントキュー: `state.pendingStoryEvents` に捕獲/段階/妊娠/出産後イベントが積まれ、巣穴画面で自動再生される（`pending_story_events()` / `complete_story_event()`）。

## イベント実装（全13キャラ）

各キャラに以下を実装（イベント総数 242 → 320）:

| 種別 | ID形式 | 件数 |
|---|---|---|
| 捕獲 | `capture_<charId>` | 13 |
| 孕値段階 25/50/75 | `haru_<charId>_<25|50|75>` | 39 |
| 妊娠（孕値100到達） | `pregnancy_<charId>` | 13 |
| 出産 | `hara_max_<charId>`（従来IDを出産イベントとして書き換え） | 13 |
| 出産後 | `postbirth_<charId>` | 13 |

- 本文は全91件がキャラ固有（重複テキスト0件を検証済み）。性格・口調は docs/character-sheets.md 準拠。
- 成人テーマ（捕獲・巣穴・妊娠・出産）は物語として明示するが、露骨な長文描写は本体に直書きしていない。各イベントに `bodySlot: data_user/events/<eventId>.txt` を分離してあり、外部configで本文の差し替え・拡張が可能。
- 既存の208キャライベント（行動A/B/C）は土台として維持。

## 検証

- `docs/verification/adult-core-rewrite-2026-12-30.md` 参照。
  - campaign_v4_acceptance: PASS（38 checks）
  - adult_core_cycle_test（新規・通し検証）: PASS（24 checks）— 捕獲→孕値100→妊娠→出産→勢力+2→回復→再蓄積までを通常APIのみで検証
  - full_progression（全13キャラ通常プレイ通し）: PASS（28ターン、最終ゴブリン34体、standard ending）

## 残作業

- 絵の作り直しは docs/ART_REWRITE_PLAN.md 参照（バッチ2完了：立ち絵13人・怯え差分13人・出産CG13点。残りはミナの被ダメージ/カットイン旧画風分のみ）。
- 既存の行動イベントで `ze_max` / `kai_max` バリアント同士が同一本文になっている箇所（旧データ由来、13キャラ分）が残っている。今回の新規91件とは別枠で、バリアント別本文への書き分けが今後の課題。
