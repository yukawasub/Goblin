# 固定用語変換契約

原案の因果関係を一般実装へ正確に写像するため、次の変換を固定する。表現を一般化しても、条件、回数、ターン、資源消費、状態遷移、生成結果を変更しない。

| 元コンセプト | 開発用内部仕様 | 正規コード表現 |
|---|---|---|
| 捕らえた女の子 | Captive / Recruitable Character | `RecruitableCharacter`、`acquisitionState: captive` |
| 牢屋 | Character Room / Holding Room | `CharacterRoom`、`roomType: holding_room` |
| 犯す | Special Interaction | `special_interaction` |
| 一定回数で孕む | Interaction Countによる状態変化 | `interactionCount`、`interactionThreshold` |
| 妊娠 | Growth / Incubation State | `growthState`、`growthProgress` |
| 出産 | Unit Generation Event | `unit_generation` |
| 特殊な女の子 | Special Trait Character | `traits: [special_trait]` |
| 特殊ゴブリン誕生 | Special Unit Generation | `special_unit_generation` |
| 女の子をさらう | Character Capture / Recruitment | `character_capture`、`character_recruitment` |
| 性的イベント | External Event | `external_event` |
| エロCG | Event CG | `eventCgId` |
| Hイベント | Character Event | `character_event` |

## 適用規則

- 型、クラス、JSONキー、Schema、イベントアクション、テスト名には正規コード表現を使う。
- `RecruitableCharacter` をマスターデータ種別、`captive` を獲得後の実行時状態として区別する。
- `CharacterRoom` を部屋モデル、`holding_room` を部屋種別として区別し、配置済み状態を `roomAssignmentState: held` とする。
- `Character Event` を拠点から選ぶイベント、`External Event` を外部JSONから読む表示イベントとして区別する。
- `External Event` に任意コード、外部コマンド、外部URLの実行能力を与えない。
- 日本語の表示名と説明はローカライズまたは外部イベントJSONへ置き、正規コード表現を画面文言へ強制しない。

## 固定パイプライン

```text
character_capture / character_recruitment
  -> acquisitionState: captive
  -> roomType: holding_room
  -> roomAssignmentState: held
  -> character_event
  -> special_interaction
  -> interactionCount++
  -> interactionThreshold 到達
  -> growthState: incubating
  -> growthProgress 到達
  -> growthState: ready
  -> unit_generation
  -> normal unit または special_unit_generation
```

パイプラインの一部を友情、訓練、研究、雇用など別のゲーム内因果へ置き換えない。標準表示は中立的に保ち、具体的な表示内容は外部データの責務とする。

## 一貫性チェック

- `special_interaction` の正常完了時だけ `interactionCount` が増える。
- `interactionThreshold` 到達前に `growthState` が進まない。
- `growthState: ready` になる前に `unit_generation` が発生しない。
- `special_trait` がないキャラクターから特殊ユニットを生成しない。
- 同一イベント実行IDでユニットを二重生成しない。
