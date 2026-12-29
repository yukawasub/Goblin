# ゲーム開発仕様書（一般実装用・抽象化版）

> 最新キャンペーン定義は [CAMPAIGN_DATA_SPEC_V4.md](CAMPAIGN_DATA_SPEC_V4.md) を参照する。2026-09-08の13人編成・育成方式の変更依頼に基づき、旧記述と矛盾する場合はv4を優先する。

Version: 1.4.0  
Status: 実装基準仕様

## 1. 本仕様書の目的

本仕様書は、提示されたゲームコンセプト、シナリオ順序、ゲームループ、勝利条件を変更せず、Codexで実装可能な一般ゲームシステムとして定義する。

原案固有の成人向け演出はゲームロジックへ直接組み込まず、以下の汎用概念として扱う。

- キャラクターごとの `Character Event / Special Interaction`
- `Interaction Count` による同一キャラクターの段階進行
- `Growth / Incubation State` による状態変化
- `Unit Generation Event`
- 通常ユニットまたは `Special Unit Generation`

イベント本文、画像、演出、表示名はJSONから参照する。コアプログラムはイベント内容の意味を解釈せず、条件判定、状態更新、画面表示、ユニット生成のみを行う。

### 1.1 原案・開発用語変換契約

以下の変換は、原案のゲーム内容を別の内容に置き換えるためのものではない。Codexが標準コード、JSON Schema、テスト、一般向け標準データを実装する際に、同じ機械的な因果関係を扱うための固定変換表である。

| 元コンセプト | 開発用内部仕様 | 標準内部名・用途 |
|---|---|---|
| 捕らえた女の子 | Captive / Recruitable Character | マスターデータは `RecruitableCharacter`、獲得後の実行時状態は `captive` |
| 牢屋 | Character Room / Holding Room | 部屋定義は `CharacterRoom`、収容用途は `holding_room` |
| 犯す | Special Interaction | 拠点行動 `special_interaction` |
| 一定回数で孕む | Interaction Countによる状態変化 | `interactionCount` と `interactionThreshold` による遷移 |
| 妊娠 | Growth / Incubation State | `growthState` と `growthProgress` |
| 出産 | Unit Generation Event | イベント種別 `unit_generation` |
| 特殊な女の子 | Special Trait Character | キャラクタータグ `special_trait` |
| 特殊ゴブリン誕生 | Special Unit Generation | 生成結果 `special_unit_generation` |
| 女の子をさらう | Character Capture / Recruitment | 獲得処理 `character_capture` / `character_recruitment` |
| 性的イベント | External Event | 外部JSONイベント `external_event` |
| エロCG | Event CG | 画像参照 `eventCgId` |
| Hイベント | Character Event | キャラクターイベント `character_event` |

用語の適用規則:

- コード、型、JSONキー、JSON Schema、テスト名では「標準内部名・用途」を正規名として使う。
- 日本語UI名、イベント本文、画像はローカライズJSONまたは外部イベントJSONから取得する。
- `RecruitableCharacter` は獲得可能なキャラクター定義、`captive` は獲得後の実行時状態として区別する。
- `Character Event` は拠点から選択するキャラクター単位のイベント、`External Event` は外部JSONから読み込む表示イベントとして区別する。
- `External Event` は外部スクリプトを意味しない。許可済みイベントノードとアクションだけで構成する。
- 原案語を内部名へ変換しても、発生条件、必要回数、ターン消費、食料消費、状態変化、ユニット生成結果を変更しない。

### 1.2 再現度を維持する中核パイプライン

一般実装では次の因果関係を固定する。

```text
Character Capture / Recruitment
  -> Character Room / Holding Room へ割り当て
  -> Character Event から Special Interaction を実行
  -> interactionCount を加算
  -> interactionThreshold 到達
  -> Growth / Incubation State へ遷移
  -> Unit Generation Event を発生
  -> 通常ユニットまたは Special Unit Generation
  -> 必要な特殊能力を取得
  -> 条件付きステージを開放
```

表示データを差し替えても、このパイプラインの順序と結果は変えない。

## 2. 仕様上の制約

- 原案にない世界設定、敵、事件、目的、エンディングを追加しない。
- 主人公の目的である「国の征服」と、最終目標である「城の攻略」を変更しない。
- Codexで作成する標準コンテンツには成人向け表現を含めない。
- バトルは一般向けの非流血表現とし、過度な暴力演出を実装しない。
- 成人向け演出への将来的な差し替えは、別途用意される管理画面と外部JSONの責任範囲とする。
- ゲームロジック、セーブデータ、条件判定は表示コンテンツから分離する。

## 3. ゲーム概要

### 3.1 ジャンル

ターン制・拠点運営・地域攻略型シミュレーションゲーム。

### 3.2 最終目的

ゴブリン勢力を増やし、特殊能力を持つゴブリンを獲得しながら村、町、ダンジョンなどのステージを開放する。最終的に城を攻略するとエンディングとなる。

### 3.3 基本構造

1. 拠点でターン行動を選択する。
2. 探索、拠点イベント、部下派遣などを実行する。
3. イベント条件を満たすとイベントが発生する。
4. イベントからバトルへ派生する場合がある。
5. 食料、ゴブリン数、アイテム、キャラクター状態を更新する。
6. ターン終了時イベントと襲撃判定を行う。
7. ステージ開放条件、ゲームオーバー条件、エンディング条件を判定する。

## 4. シナリオ

### 4.1 冒頭

- 主人公は、ゴブリンを題材にした同人作品に没頭した末に死亡する。
- 転生先ではゴブリンになっていた。
- 主人公は夢を実現できると考え、この国を征服すると意気込む。

成人向けである理由や具体的な描写は標準シナリオへ記載せず、必要な場合は外部イベントデータへ分離する。

### 4.2 チュートリアル

1. 冒険者キャラクターとバトルする。
2. チュートリアル上の固定敗北となる。
3. 主人公は最弱のゴブリンであり、冒険者にも勝てないことが示される。
4. 敗走中に村の `RecruitableCharacter` を発見する。
5. 村の `RecruitableCharacter` とのバトルに勝利する。
6. 勝利後イベントが発生する。
7. `Character Capture / Recruitment` を実行し、対象を巣穴の `Holding Room` へ移動する。
8. 巣穴到着後の `Character Event` が発生する。

戦闘チュートリアルの固定敗北は即時結果にせず、プレイヤーが攻撃操作を行う。主人公側の攻撃では相手HPがわずかしか減らず、相手の反撃2回で敗北する。敗北まで通常の攻撃・反撃・HP更新を実行し、戦闘操作の説明として成立させる。村の `RecruitableCharacter` 戦終了後に専用Tutorial Resultを表示し、このResultで獲得キャラクターの画像、台詞、食料増減を初めて提示する。その後、ターン終了条件を説明し、最初の操作として村の対象キャラクターの `Character Event` を実行させる。

手順、登場人物、勝敗は変更しない。標準実装では、勝利後の具体的な演出を汎用イベントとして扱う。

### 4.3 本編

- ゴブリンを増やす。
- 特殊能力を持つゴブリンを獲得する。
- `Special Unit Generation` で得た特殊能力を利用して次のステージを開放する。
- 村、町、ダンジョンなどを順次攻略する。
- 最終的に城を攻略するとエンディングとなる。

## 5. ターン仕様

### 5.1 ターン開始時

- 現在ターンを表示する。
- 食料、ゴブリン数、探索可能ステージ、進行中状態を表示する。
- 発生予約済みのターン開始イベントを判定する。

### 5.2 選択可能な行動

| 行動 | 内容 | ターン消費 | 食料消費 |
|---|---|---:|---:|
| Special Interaction | `Character Room / Holding Room` で `Character Event` を実行する | 1 | JSON設定値 |
| 探索に出る | 主人公がステージを探索する | 1 | JSON設定値 |
| 部下に探索させる | ゴブリンを派遣して結果を得る | 1 | JSON設定値 |
| 寝る | ターンを進め、状態を回復または整理する | 1 | JSON設定値 |

### 5.3 ターン終了処理

次の順番で処理する。

1. 選択行動の結果を確定する。
2. 食料を消費する。
3. `interactionCount`、`growthState`、`growthProgress` を更新する。
4. 部下派遣の結果を確定する。
5. ターン終了イベントを判定する。
6. 拠点への襲撃イベントを判定する。
7. 食料不足処理を行う。
8. ゴブリン数がゼロか判定する。
9. ステージ開放条件を再評価する。
10. ターン数を加算する。

### 5.4 ターン終了Result

- `Special Interaction`、探索の完了、探索依頼の完了、睡眠・ターンスキップを1ターンの終了点とする。
- ターン終了処理の完了後、次のターンへ移る前にResult画面を表示する。
- Result画面には終了ターン、次ターン、実行行動、食料の行動前値・行動後値・純増減を表示する。
- 飢餓またはユニット生成で勢力数が変化した場合は、ゴブリン数の増減も表示する。
- 終了したターンに `Character Capture / Recruitment` され、巣穴へ追加可能になったキャラクターがいる場合は、キャラクター画像、表示名、JSONイベント由来の台詞を表示する。
- Result表示用データはターン開始時スナップショットとターン終了後状態から生成し、UI側で資源値を再計算しない。

## 6. 資源仕様

### 6.1 食料

- 拠点行動、探索、派遣、その他の設定された行動で減少する。
- バトル勝利、探索成功、部下派遣、イベント報酬で増加する。
- 所持上限、初期値、行動別消費量はJSONで設定する。
- 食料はゼロ未満にならず、最小値ゼロで固定する。

### 6.2 食料不足

- 食料がゼロの状態でターン終了を迎えると、ゴブリン勢力減少処理を開始する。
- 減少数は固定値または計算式の係数をJSONで設定する。
- 標準実装では減少理由の具体的な描写を行わない。
- ゴブリン数がゼロになるとゲームオーバーとなる。

### 6.3 ゴブリン数

- プレイヤー勢力の基本値。
- イベント完了、ユニット生成、報酬などで増加する。
- 食料不足、敗北ペナルティ、イベント結果などで減少できる。
- 最小値はゼロ。

### 6.4 その他の管理値

- 所持アイテム
- キャラクター別進行度
- キャラクター別状態
- キャラクター別 `interactionCount`
- キャラクター別 `growthState` と `growthProgress`
- キャラクター別ユニット生成回数
- ステージ別状態
- イベントフラグ
- 特殊能力の所持状態
- ターン数

追加の管理値はJSONスキーマを拡張して追加できるようにする。

## 7. ワールドマップ仕様

### 7.1 ステージ選択

- ワールドマップ上にステージアイコンを表示する。
- マウスカーソルでステージを選択する。
- 選択時にステージ名、難度、状態、必要条件を表示する。
- 未開放ステージは選択不可とし、開放条件を表示できるようにする。

### 7.2 ステージ状態

各ステージは次の状態を持つ。

- `locked`: 未開放
- `available`: 探索可能
- `exploring`: 探索進行中
- `cleared`: 攻略済み

### 7.3 開放条件

次の条件を単独または複数組み合わせて設定できる。

- 指定アイテムの所持
- 指定イベントの完了
- 指定ステージの攻略
- 指定ゴブリンまたは特殊能力の所持
- 指定キャラクターの状態
- 指定ターンへの到達
- ゴブリン数または食料の閾値
- 任意のフラグ

条件は `all`、`any`、`not` で組み合わせる。

## 8. 探索仕様

### 8.1 ステージ内コマンド

| コマンド | 内容 |
|---|---|
| さらに進む | ステージ進行度を上げ、次の地点またはイベントへ進む |
| ここを探索する | 現在地点の探索イベントを判定する |
| ステージを去る | 探索を終了して巣穴へ戻る |

### 8.2 探索イベント判定

- 現在ステージ、現在地点、進行度、アイテム、特殊能力、フラグ、ターンを条件として判定する。
- 条件を満たすイベントが複数ある場合は、優先度と抽選重みで決定する。
- 一度だけ発生するイベントと繰り返し発生するイベントを設定できる。
- 排他グループを設定し、同時に成立させたくないイベントを制御できる。

### 8.3 探索結果

- 食料獲得
- アイテム獲得
- 通常バトル
- `RecruitableCharacter` とのバトル
- シナリオイベント
- ステージ進行度上昇
- 次地点または次ステージ開放
- 何も発生しない

## 9. 部下探索仕様

### 9.1 派遣

- 派遣するゴブリン数または部隊を選択する。
- 派遣先ステージを選択する。
- 結果確定までのターン数を設定できる。
- 派遣中のゴブリンは、必要に応じて他の行動に使用できない状態とする。

### 9.2 結果

- 食料獲得
- アイテム獲得
- `Character Capture / Recruitment` または `Holding Room` 割り当てイベント
- ゴブリン数の増減
- イベントフラグ更新
- 派遣失敗

成功率、報酬、必要能力、発生イベントはステージごとのJSONで設定する。

## 10. イベント仕様

### 10.1 表示

- イベント開始時、正方形画像を画面前面中央に表示する。
- 画面下部にシナリオまたは台詞を表示する。
- 話者名、本文、次へボタンを表示できる。
- イベントノードごとに `speakerImageId` を任意設定し、設定時は台詞枠の左側へ話者画像を表示する。未設定時はイベントの対象キャラクターまたは話者表示名に一致するキャラクターの立ち絵を使用できる。
- 必要に応じて複数の選択肢ボタンを表示する。
- 選択肢により後続ノード、フラグ、報酬、バトルを分岐できる。
- 正方形画像は `Event CG` として `eventCgId` で参照する。
- `Character Event` と `External Event` は同じイベントランナーを使い、データ種別だけで区別する。

### 10.2 イベント種別

| 種別 | 内部値 | 用途 |
|---|---|---|
| シナリオイベント | `scenario` | 本編、チュートリアル、ステージ進行 |
| キャラクターイベント | `character_event` | `Character Room` から開始するキャラクター単位のイベント |
| 外部イベント | `external_event` | 外部JSONが提供する本文、`Event CG`、選択肢、演出参照 |
| バトルイベント | `battle` | バトル開始前後の遷移 |
| ユニット生成イベント | `unit_generation` | 通常または特殊ユニットの生成 |
| システムイベント | `system` | 食料不足、ゲームオーバー、ステージ開放 |

`external_event` もJSON Schema、許可アクション、相対アセットパスの制約を受ける。

### 10.3 イベントノード

イベントは複数のノードで構成する。

```json
{
  "id": "event_tutorial_after_village_battle",
  "type": "scenario",
  "trigger": {
    "all": [
      { "type": "battle_result", "battleId": "battle_tutorial_village", "value": "win" }
    ]
  },
  "nodes": [
    {
      "id": "node_001",
      "eventCgId": "event_cg_tutorial_001",
      "speakerId": "village_character",
      "textId": "event.tutorial.after_village_battle.001",
      "nextNodeId": "node_002"
    },
    {
      "id": "node_002",
      "textId": "event.tutorial.after_village_battle.002",
      "actions": [
        { "type": "character_capture", "characterId": "village_character" },
        { "type": "assign_character_room", "characterId": "village_character", "roomType": "holding_room" },
        { "type": "set_flag", "flagId": "tutorial_character_moved", "value": true }
      ],
      "end": true
    }
  ]
}
```

### 10.4 許可するイベント処理

- フラグ設定
- 食料増減
- ゴブリン数増減
- アイテム付与・削除
- キャラクター状態変更
- キャラクター進行度変更
- `Character Capture / Recruitment`
- キャラクターの部屋割り当て
- `interactionCount` 加算
- `growthState` 変更
- `growthProgress` 加算
- `Unit Generation Event` 予約・開始
- 通常ユニット・特殊ユニット生成
- ステージ状態変更
- 特殊能力解放
- バトル開始
- 後続イベント予約
- エンディング開始

JSON内の任意コードやスクリプトは実行しない。

## 11. バトル仕様

### 11.1 共通仕様

- キャラクターはドット絵で表現する。
- 技ごとに簡易モーションまたはエフェクトを設定する。
- 標準実装では流血や身体損壊を表現しない。
- バトル開始イベント、バトル本体、勝利イベント、敗北イベントを分離する。
- バトル結果は `win`、`lose`、必要に応じて `escape` とする。
- 初回プロトタイプのカットインとバトルエフェクトはGodot 4.xの実動シーンとして作成し、静止画像の表示だけで完了扱いにしない。
- バトル背景はバトルまたは現在ステージの `backgroundImageId` / `mapImageId` を参照し、マップに対応する画像を表示する。
- キャラクター画像は透過PNGと透過GIFを登録できる。GIFは少なくとも先頭フレームの透過を保持して表示できる。

### 11.2 基本パラメータ

- HP
- 攻撃力
- 防御力
- 素早さ
- 必要に応じて技ポイントまたはMP

計算式と係数はバトル設定JSONから調整できるようにする。

#### 11.2.1 主人公側の勢力連動HP・攻撃力

主人公側は単独キャラクターの固定能力値ではなく、戦闘へ参加するゴブリン集団を1つの戦闘ユニットとして扱う。

- `deployedGoblinCount`: 戦闘開始時に参加するゴブリン数。初回実装では行動可能な現在数を使用し、戦闘設定による上限を任意で設定できる。
- `hpPerGoblin`: ゴブリン1体が主人公側HPへ加算する値。
- `attackPerGoblin`: ゴブリン1体が主人公側攻撃力へ加算する値。
- `partyMaxHp = deployedGoblinCount * hpPerGoblin`
- `activeGoblinCount = ceil(partyCurrentHp / hpPerGoblin)`。値は0から `deployedGoblinCount` の範囲に制限する。
- `partyAttack = activeGoblinCount * attackPerGoblin`

ダメージにより主人公側HPが減ると `activeGoblinCount` も減少し、次の攻撃から攻撃力へ反映する。特殊能力、技、ステージ補正はこの基本値を算出した後に適用する。丸め方式、参加上限、戦闘終了時の勢力数への反映方法をJSONで設定し、Config画面から編集できるようにする。

`hpPerGoblin`、`attackPerGoblin`、補正順序、最小値、上限値をコードへ固定しない。設定値が0以下、結果が不正、または参照するゴブリン定義が存在しない場合は検証エラーとする。

### 11.3 一般兵とのバトル

- 一般兵は主要キャラクター以外の敵として扱う。
- ステージ難度に応じて能力値を決定する。
- 勝利時に食料を獲得する。
- 獲得食料量はステージごとに設定する。
- 必要に応じてアイテムや追加イベントを報酬に設定できる。

### 11.4 Recruitable Characterとのバトル

- `RecruitableCharacter` は個別のバトルデータを持つ。
- HPが最大値の50%未満になった時点でカットインを1回表示する。
- カットインの総表示時間は2秒とし、スライドイン、保持、スライドアウトを含める。
- カットイン画像はキャラクターごとの `cutinImageId` で参照し、Config管理画面から個別設定できるようにする。
- 勝利すると勝利後イベントを開始する。
- 勝利後イベントで `Character Capture / Recruitment` を実行し、実行時状態を `captive` にする。
- `captive` になったキャラクターを巣穴の `Holding Room` へ割り当てる。
- キャラクターごとに `Character Event`、`Special Interaction`、`Growth / Incubation State`、`Unit Generation Event` を設定できる。

### 11.5 固定敗北バトル

- チュートリアルの冒険者少女戦に使用する。
- プレイヤーが勝利条件を満たしても、指定された演出後に敗北結果へ遷移できる。
- 固定敗北はゲームオーバーを発生させない。
- 戦闘後は指定イベントへ必ず遷移する。
- チュートリアル冒険者戦は `playerDamageMultiplier` で与ダメージを抑え、`fixedLossAfterEnemyAttacks: 2` により相手の反撃2回後に敗北させる。各ラウンドで実際のHP計算と画面更新を行う。

## 12. 巣穴・Character Room仕様

### 12.1 Character Room / Holding Room

- 巣穴には複数の `CharacterRoom` スロットを持たせる。
- 獲得キャラクターを収容する部屋種別を `holding_room` とする。
- 部屋数の初期値、上限、開放条件はJSONで設定する。
- 1部屋につき1人の `captive` 状態キャラクターを割り当てる。
- 空室、使用中、ロック中を `empty`、`occupied`、`locked` で管理する。
- 部屋の表示名、説明、背景、アイコンはJSONから変更可能にする。
- 実行時の部屋割り当ては `roomId` と `characterId` の参照で保存する。

### 12.2 Character Event / Special Interaction

- `Holding Room` を選択すると、配置キャラクター、現在の `interactionCount`、`growthState`、実行可能な `Character Event` を表示する。
- `Character Event` のうち、原案の拠点行動に対応するアクションを `special_interaction` とする。
- `Special Interaction` は必ず1ターンとJSON設定値の食料を消費する。
- 正常完了時だけ `interactionCount` を設定値分加算する。キャンセル、ロード失敗、イベント中断では加算しない。
- 実行可否、1ターン内の回数上限、総回数上限、必要アイテム、必要フラグ、必要状態をJSONで設定する。
- 表示本文と `Event CG` は、`Character Event` が参照する `External Event` から取得できる。
- 巣穴の `Character Event` 選択後は、現在 `Character Room` に配置されているキャラクター一覧を表示し、対象選択後にイベントを開始する。
- 各キャラクターは `ZE`、`KAI`、`HARA` の3状態値を独立して持つ。初期値、最大値、通常状態ID、最大時状態IDはキャラクターJSONから設定する。
- 状態値が最大値へ到達したとき、その値に対応する状態IDへ変更する。イベント分岐は `character_value` または `character_state` 条件と優先度で決定する。
- Character Event完了時の状態値増減はイベントの `effects.conditionDeltas` から適用し、Result画面へ変更前、変更後、増減、状態IDを表示する。

### 12.3 Interaction Countによる状態変化

キャラクターごとに次の進行値を独立して保持する。

| フィールド | 型 | 役割 |
|---|---|---|
| `acquisitionState` | enum | `unavailable`、`encountered`、`captive` |
| `roomAssignmentState` | enum | `unassigned`、`held` |
| `interactionCount` | integer | 正常完了した `Special Interaction` の累積回数 |
| `interactionThreshold` | integer / balance reference | `Growth / Incubation State` へ移る必要回数 |
| `growthState` | enum | `inactive`、`incubating`、`ready`、`completed` |
| `growthProgress` | integer | `incubating` 中の進行値 |
| `growthThreshold` | integer / balance reference | `ready` へ移る必要進行値 |
| `unitGenerationCount` | integer | 完了済み `Unit Generation Event` の回数 |
| `lastGenerationEventInstanceId` | string / null | 二重生成防止用のイベント実行ID |

処理順序を次で固定する。

1. `Special Interaction` の条件とコストを検証する。
2. ターンと食料を消費し、対応する `Character Event` を完了する。
3. `interactionCount` を加算する。
4. `interactionCount >= interactionThreshold` かつ `growthState == inactive` なら `growthState` を `incubating` へ変更する。
5. JSONで指定されたトリガー時に `growthProgress` を進める。トリガーと具体値はバランスJSONで設定し、コードへ既定の進行タイミングを埋め込まない。
6. `growthProgress >= growthThreshold` なら `growthState` を `ready` に変更し、`Unit Generation Event` を1回予約する。
7. 生成イベントが正常完了したときだけ `growthState = completed` とし、`unitGenerationCount` を加算する。
8. 繰り返し可能なキャラクターはJSONの `repeatPolicy` に従ってカウンターと状態をリセットする。

閾値到達、状態変更、イベント予約、生成完了は同じトランザクションまたは再実行可能な処理として実装し、セーブ・ロードや再試行で重複生成しないようにする。

### 12.4 Growth / Incubation State

- `inactive`: 必要な `Interaction Count` に未到達。
- `incubating`: 回数条件を満たし、生成準備が進行中。
- `ready`: `Unit Generation Event` の発生条件を満たした状態。
- `completed`: 生成イベントが完了した状態。
- 状態表示名、説明、立ち絵、`Event CG` は外部JSONから参照し、コアコードは状態の意味を解釈しない。
- `growthProgress` の加算トリガーは `turn_end`、`special_interaction_completed`、`event_completed` から選べるようにする。
- 同一ターンに複数トリガーが成立しても、JSONの `advanceLimitPerTurn` を超えて加算しない。

### 12.5 Unit Generation Event

- `growthState == ready` のときだけ `unit_generation` イベントを開始できる。
- 通常の `RecruitableCharacter` は設定された通常ゴブリン数を生成する。
- `special_trait` を持つ `Special Trait Character` は `Special Unit Generation` を追加または置換で実行できる。
- 生成数、ユニット種別、特殊能力、追加・置換方式、繰り返し条件をJSONで設定する。
- 生成処理は、人口値の増加と個別ユニット追加を別アクションとして扱う。
- 特殊ユニットの所持または能力IDをステージ開放条件として参照できる。
- イベント実行IDを保存し、同一イベントから同じユニットを二重生成しない。

### 12.6 キャラクター進行JSON例

次は構造例であり、閾値と生成数の具体値はバランスJSONから参照する。

```json
{
  "characterId": "village_character",
  "characterType": "recruitable_character",
  "traits": ["standard"],
  "capture": {
    "resultState": "captive",
    "destinationRoomType": "holding_room",
    "roomAssignmentState": "held"
  },
  "characterEvent": {
    "id": "character_event_village_special_interaction",
    "type": "character_event",
    "externalEventId": "external_event_village_interaction_default",
    "action": "special_interaction",
    "turnCost": 1,
    "foodCostBalanceKey": "special_interaction.default_food_cost"
  },
  "interactionProgression": {
    "incrementOnCompleted": 1,
    "thresholdBalanceKey": "character.village.interaction_threshold",
    "onThresholdActions": [
      { "type": "set_growth_state", "value": "incubating" },
      { "type": "queue_external_event", "eventId": "external_event_village_growth_start" }
    ]
  },
  "growth": {
    "initialState": "inactive",
    "advanceTrigger": "turn_end",
    "advanceAmount": 1,
    "thresholdBalanceKey": "character.village.growth_threshold",
    "onReadyEventId": "unit_generation_event_village"
  },
  "unitGeneration": {
    "eventId": "unit_generation_event_village",
    "normalUnitTableId": "generation_table_village_standard",
    "specialTraitRuleId": null,
    "repeatPolicy": "configurable"
  }
}
```

### 12.7 Special Trait Character JSON例

```json
{
  "characterId": "special_trait_character_01",
  "characterType": "recruitable_character",
  "traits": ["special_trait", "ability_source_type_01"],
  "unitGeneration": {
    "eventId": "unit_generation_event_special_type_01",
    "generationType": "special_unit_generation",
    "resultUnitTableId": "generation_table_special_type_01",
    "grantedAbilityIds": ["ability_unlock_stage_type_01"],
    "afterActions": [
      { "type": "reevaluate_stage_unlocks" }
    ]
  }
}
```

`special_trait` を持たないキャラクターから `special_unit_generation` を実行してはならない。

## 13. Character Capture / Recruitment仕様

`RecruitableCharacter` が `captive` となり、巣穴の `Holding Room` へ移動する経路は次の3種類とする。

### 13.1 探索中の遭遇

1. ステージ探索中に `RecruitableCharacter` イベントが発生する。
2. バトルへ移行する。
3. 勝利後イベントが発生する。
4. `character_capture` を実行して `acquisitionState` を `captive` にする。
5. `Holding Room` 割り当て後、`roomAssignmentState` を `held` にする。

### 13.2 ターン終了時の襲撃

1. 指定ターンまたは条件成立時に襲撃イベントが発生する。
2. バトルへ移行する。
3. 勝利後イベントが発生する。
4. `Character Capture / Recruitment` と `Holding Room` 割り当てを実行する。

### 13.3 部下探索

1. 部下を指定ステージへ派遣する。
2. 派遣結果として `character_capture` または `character_recruitment` イベントが選ばれる。
3. 結果イベントを表示する。
4. イベント処理により `Holding Room` へ割り当てる。

各キャラクターがどの経路で出現するかはJSONで設定する。

### 13.4 共通獲得結果

- 獲得済みキャラクターを重複獲得しない。
- 空き `Holding Room` がない場合の挙動は、イベント予約、獲得保留、獲得不可のいずれかをJSONで指定する。
- 獲得成功時に `characterId`、`acquisitionState`、`roomAssignmentState`、`acquisitionRoute`、`acquiredTurn`、`roomId` をセーブする。
- `Character Capture / Recruitment` の違いは取得経路の内部分類であり、以後の `Special Interaction` とユニット生成パイプラインは共通とする。

## 14. Special Trait Character / Special Unit Generation仕様

- `special_trait` を持つキャラクターを `Special Trait Character` とする。
- `Special Unit Generation` で生成されたゴブリンは通常ゴブリンと別のユニット種別として管理する。
- 特殊能力IDを1つ以上持つことができる。
- 探索イベント条件、ステージ開放条件、バトル補正、派遣成功率で能力を参照できる。
- 同一能力の重複可否と最大所持数を設定する。
- 対応する `Special Trait Character`、`Unit Generation Event`、生成ユニットの関係をJSONで定義する。
- `special_trait` の有無だけで分岐し、表示名やイベント本文から特殊性を推測しない。

例:

```json
{
  "id": "special_goblin_type_01",
  "baseUnitId": "goblin_normal",
  "abilityIds": ["ability_unlock_stage_type_01"],
  "generationType": "special_unit_generation",
  "sourceCharacterTags": ["special_trait", "special_source_type_01"],
  "unitGenerationEventId": "unit_generation_event_special_type_01",
  "stageConditionTags": ["stage_key_type_01"]
}
```

## 15. データ駆動設計

### 15.1 JSONで管理するデータ

- ゲーム全体設定
- ターンと食料のバランス
- ステージ
- 探索テーブル
- イベント
- イベント条件と処理
- キャラクター
- キャラクター別進行状態
- `Character Room / Holding Room`
- `Character Event / External Event`
- `Event CG` 参照
- `Interaction Count` と `Growth / Incubation State`
- `Unit Generation Event`
- 一般兵
- 通常ゴブリンと特殊ユニット
- 技とモーションID
- アイテム
- バトル
- ステージ開放条件
- エンディング条件
- 表示テキストと画像参照
- アセット台帳とConfig画面用の編集メタデータ
- ゴブリン1体当たりのHP・攻撃力と勢力連動バトル計算設定

### 15.2 コードで管理する処理

- ターン進行
- 条件評価
- イベントノード遷移
- バトル計算
- 資源増減
- 状態機械
- JSON検証
- セーブとロード
- 乱数管理
- エラー処理

### 15.3 推奨ファイル構成

```text
content/
  game_config.json
  balance.json
  stages.json
  exploration_tables.json
  events.json
  character_events.json
  external_events.json
  unit_generation_events.json
  event_cgs.json
  characters.json
  character_progressions.json
  rooms.json
  battles.json
  enemies.json
  goblin_units.json
  abilities.json
  items.json
  progression.json
  assets.json
  localization/ja.json
schemas/
  game_config.schema.json
  stage.schema.json
  event.schema.json
  character.schema.json
  character_progression.schema.json
  character_event.schema.json
  external_event.schema.json
  unit_generation_event.schema.json
  battle.schema.json
  unit.schema.json
  progression.schema.json
  asset.schema.json
admin/
  Config画面のアプリケーション
```

### 15.4 ID規則

- IDは英小文字、数字、アンダースコアを使用する。
- 表示名をIDに使用しない。
- IDはデータ種別内で一意とする。
- セーブ後にIDを変更する場合は旧IDから新IDへの移行表を用意する。

### 15.5 JSON検証

- 起動時またはデータ読み込み時にJSON Schemaで検証する。
- 重複ID、未解決参照、循環参照、範囲外の値を検出する。
- エラー時はファイル名、対象ID、フィールド、理由を表示する。
- 画像や音声の参照はコンテンツルートからの相対パスだけを許可する。
- JSONから任意のコード、コマンド、外部URLを実行しない。

## 16. Config管理画面仕様

Config管理画面は初回開発の必須成果物とする。JSONを直接手書きしなくても、ゲームで使用するデータを追加、複製、編集、削除、検証、プレビュー、保存、書き出しできるローカル管理ツールとして実装する。

キャラクターデータを主要な編集単位とし、`presentation` に立ち絵・戦闘画像・HP半分画像・カットイン、`eventScenes` にイベント画像・台詞、`encounter` に遭遇ステージ・条件・イベント・バトル、`abilityIds` に固有能力を保持する。ゲーム互換用の `events` と `explorationEvents` は管理画面保存時に同期する。

画像・アセット画面はPNG、JPG、WEBP、GIFのドラッグ＆ドロップ追加に対応し、用途、寸法、保存パスを自動登録する。1ファイル15MBを上限とし、プロジェクト外への書き込みや任意拡張子のアップロードは許可しない。

### 16.1 必須管理対象

- キャラクター: ID、表示名、立ち絵、バトル画像、カットイン画像、レベル、HP・攻撃力・防御力・素早さ、特性、特殊能力の有無と能力ID、イベント参照、進行設定。
- イベント: イベント種別、発生条件、話者、台詞、`Event CG`、ノード順、選択肢、許可済みアクション、後続イベント。
- マップ・ステージ: マップ画像、ステージアイコン、座標、難度、地点、探索内容、出現条件、開放条件、報酬。
- アイテム: 表示情報、画像、効果、所持上限、入手元、条件参照。
- 特殊能力: 表示情報、効果、保有者、特殊ユニット、ステージ開放条件との参照。
- ゴブリン・ユニット: 通常・特殊種別、1体当たりHP、1体当たり攻撃力、能力、生成イベント、表示情報。
- バトル・敵: 敵能力値、技、エフェクト、カットイン条件、報酬、固定敗北、勢力連動計算設定。
- 進行・バランス: 食料、ターン消費、各種閾値、成長、生成数、エンディング条件。
- 画像・アセット: 相対パス、用途、寸法、プレビュー、参照元一覧。

同じデータ種別の追加や数値・本文・画像・条件の変更では、ゲームコードの変更を要求しない。

### 16.2 必須UX

- 左側ナビゲーション、一覧、編集フォーム、プレビュー／検証ペインを持つ一貫した画面構成にする。
- 一覧で検索、種別フィルター、並べ替え、複製、新規追加を行えるようにする。
- JSONキーではなく日本語ラベル、説明、入力例、単位を表示し、内部IDも確認・編集できるようにする。
- 画像はファイル選択または登録済みアセットから選び、その場でプレビューする。保存値はコンテンツルートからの相対パスに限定する。
- イベントの台詞、画像、選択肢、アクションはノード単位で並べ替え、追加、削除、プレビューできるようにする。
- マップ上でステージ座標を視覚的に配置し、開放条件を `all`、`any`、`not` の条件ビルダーで編集できるようにする。
- 未保存状態を明示し、破棄確認、元に戻す／やり直す、保存前検証を提供する。
- 削除前に参照元を表示し、参照中データの不用意な削除を防止する。
- エラーを対象タブ、ID、フィールドへ直接案内し、修正方法が分かる日本語メッセージを表示する。
- キーボード操作、十分なコントラスト、フォーカス表示、長い一覧でも操作可能なレイアウトを備える。

### 16.3 保存・検証

- 編集中データを下書きとして保持し、保存時にJSON Schemaと参照整合性を検証する。
- エラーが1件でもある場合は公開用JSONへの反映を拒否し、既存の正常データを壊さない。
- 保存は一時ファイルからの置換などで原子的に行い、直前版のバックアップを作成する。
- インポートとエクスポートを提供し、未知フィールドを黙って削除しない。
- 書き出したJSONをゲーム本体と同じローダーまたは同等の検証器で再検証する。
- 任意コード、スクリプト、外部URLを入力または実行できないようにする。

ゲーム本体はConfig管理画面のプロセスへ依存せず、管理画面が出力した検証済みJSONだけを読み込む。標準JSONは一般向け内容のみとし、外部データの具体的な内容は本仕様の対象外とする。

## 17. セーブ仕様

保存対象:

- セーブスキーマバージョン
- 使用中コンテンツバージョン
- 現在ターン
- 食料
- ゴブリン数
- 所持アイテム
- 所持ユニットと特殊能力
- ステージ状態と進行度
- イベントフラグ
- 既読イベント
- キャラクターの `acquisitionState`、`roomAssignmentState`、獲得経路、獲得ターン
- `Character Room / Holding Room` の配置
- `interactionCount` とイベント実行回数
- `growthState`、`growthProgress`、生成予約状態
- `unitGenerationCount` と最終イベント実行ID
- 部下探索の進行状態
- HARA MAXへ一度でも到達したキャラクターID一覧 `haraMaxReachedCharacterIds`
- 確定したエンディングイベントIDと分岐種別
- 乱数状態

オートセーブはターン開始時、探索開始前、重要バトル開始前、重要イベント完了後に行う。手動セーブは拠点で行う。

## 18. UI画面

1. タイトル画面
2. ワールドマップ
3. ステージ内探索画面
4. イベント画面
5. バトル画面
6. 巣穴メイン画面
7. `Character Room / Holding Room` 一覧
8. `Character Event / Special Interaction` 画面
9. 部下探索画面
10. ゴブリン・特殊能力一覧
11. アイテム一覧
12. セーブ・ロード画面
13. ゲームオーバー画面
14. エンディング画面
15. ターン終了Result画面
16. イベントCG回想画面

## 19. ゲーム終了条件

### 19.1 ゲームオーバー

- ゴブリン数がゼロになった場合。
- チュートリアル固定敗北は対象外。

### 19.2 エンディング

- 城ステージを開放する。
- 城ステージの攻略条件を満たす。
- 最終イベントまたは最終バトルを完了する。
- HARA生成設定とHARA状態値を持つ全キャラクターが一度以上HARA MAXへ到達済みの場合、全員HARA MAXエンディングを再生する。
- 上記を満たさない場合、通常エンディングを再生する。
- 「到達済み」は現在値ではなく履歴で判定し、HARA MAXイベント後にHARAが0へ戻っても、セーブ・ロードしても保持する。
- MVP初期データの対象は村娘、冒険者見習い、シスター、村娘2、街娘の5人とする。対象追加時はHARA生成設定を持つキャラクターを自動的に条件へ含める。
- 城ステージの `endingEventId` と `allHaraMaxEndingEventId` から各イベントを参照し、管理画面から変更できる。

条件の具体値はJSONで設定する。

## 20. MVP受け入れ基準

- 冒頭からチュートリアル終了まで、指定された順序で進行できる。
- 冒険者キャラクター戦が固定敗北として動作する。
- 村の `RecruitableCharacter` 戦の勝利後に `Character Capture / Recruitment` が実行される。
- 獲得キャラクターを `Holding Room` へ割り当て、`Character Event` を表示できる。
- 拠点で4種類のターン行動を選択できる。
- 食料が行動により減少し、探索とバトルで増加する。
- 食料ゼロ時にゴブリン勢力減少処理が発生する。
- ゴブリン数ゼロでゲームオーバーになる。
- マップからステージを選び、進む、探索する、去るを実行できる。
- アイテムまたは特殊能力を条件にイベントを発生できる。
- 一般兵と `RecruitableCharacter` のバトルを実行できる。
- `RecruitableCharacter` のHP50%未満でカットインが表示される。
- カットインがGodot上でスライドイン、保持、スライドアウトまで再生され、完了後に操作を妨げない。
- バトル技の実行時にGodot上でヒットフラッシュ、画面揺れ、またはパーティクルのうち設定されたエフェクトが再生される。
- `Special Interaction` の正常完了時だけ `interactionCount` が増える。
- `interactionThreshold` 到達時に `growthState` が `inactive` から `incubating` へ一度だけ変化する。
- `growthProgress` が条件を満たすと `Unit Generation Event` が一度だけ予約される。
- 通常キャラクターから通常ユニットを生成できる。
- `Special Trait Character` から `Special Unit Generation` を実行できる。
- 特殊ユニットまたは能力IDを条件に次ステージを開放できる。
- セーブ・ロードやイベント再試行でユニットが二重生成されない。
- `External Event` が許可アクション以外のコードやURLを実行できない。
- JSONの追加だけでイベント、キャラクター、ステージ、バトル、ユニットを拡張できる。
- Config管理画面からキャラクター、イベント、マップ、開放条件、アイテム、特殊能力、ユニット、バトル値を追加・編集できる。
- Config管理画面で画像プレビュー、条件編集、参照エラー表示、保存前検証を行える。
- Config管理画面から書き出したJSONをゲームが読み込み、画面・イベント・マップ・バトルへ反映できる。
- ゴブリン数と1体当たり設定値から主人公側HP・攻撃力が算出され、HP減少による有効ゴブリン数の変化が攻撃力へ反映される。
- セーブとロードで全進行状態が復元される。
- HARA MAX履歴が不足した状態で城を攻略し、通常エンディングへ到達できる。
- 対象キャラクター全員のHARA MAX履歴を達成して城を攻略し、全員HARA MAXエンディングへ到達できる。
- 上記2種類のエンディングへ到達可能であることをMVP完成条件とする。

## 20.1 探索情報・キャラクター状態拡張

- ステージ探索中のNPC会話から情報IDを取得し、情報IDを条件に別の探索イベントまたはステージを開放できる。
- 条件成立時の探索でキャラクターエンカウントへ派生し、設定されたバトルを開始できる。
- 巣穴ではキャラクターごとに行動A/B/Cを選択し、各行動のZE/KAI/HARA増減値をConfigから設定できる。
- Room行動A/B/Cは対象キャラクターごとに独立して保持し、各行動の通常・ZE最大・KAI最大分岐ごとに固有のイベントID、Event CG、話者、台詞、ZE/KAI/HARA増減値を持つ。Config管理画面ではキャラクターをキーに、これらを同じ編集画面から変更できる。他キャラクターのRoomイベントを共有参照しない。
- キャラクター編集画面のプレビューペインに、そのキャラクターが所有する各イベントのEvent CG、イベントID、先頭台詞を一覧表示する画像ビューワーを設ける。画像は拡大表示でき、各イベント枠へのドラッグ＆ドロップまたはファイル選択からアップロードし、対象イベントへ直接設定できる。
- ZEとKAIが同時に最大の場合はZE最大イベントを優先する。
- HARA最大中はキャラクターイベントを選択できない。
- HARA最大から設定ターン経過後のResultでは、対象キャラクター名とHARA最大到達を表示する。この時点ではHARAのリセットとユニット生成を行わない。
- Result確認後、キャラクターごとの `haraGeneration.maxEventId` に設定されたHARA MAXイベントを開始する。イベント未完了中は次ターンの行動を禁止し、セーブ・ロード後もイベント待ち状態を復元する。
- HARA MAXイベント終了後にHARAを `resetValue`（標準は0）へ戻し、キャラクター別に設定した数・ユニット・特殊能力を生成する。続くUnit Generation Resultにはゴブリン勢力の増加量 `+XX` を表示し、特殊能力を付与する場合は「特殊能力ゴブリンが生まれた！」と能力名を表示する。
- 探索イベント、情報条件、キャラクター行動、HARA生成設定はConfig管理画面から追加・編集できる。

## 20.2 ターン確定・探索制限

- ターンは「ターン終了」ボタン、または通常バトル勝利時に終了しResultを表示する。
- 固定敗北チュートリアルだけは物語進行のため通常敗北Game Overの例外とする。
- 部下探索実行後はターン終了まで他行動を禁止する。
- 同一ターン中に探索を2回実行した後はターン終了まで他行動を禁止する。
- 「さらに進む」はステージ進度と進度別背景を更新するが、即座にターンを終了しない。
- キャラクターエンカウントではバトル終了までResultを表示せず、勝利時にターンを終了する。
- 部下探索は1回ごとに10%判定し、設定順の5キャラクターを一度ずつCharacter Roomへ追加する。
- 食料が0になった時点、または通常バトル敗北時にゲームオーバーとする。
- 主要画面は縦スクロール可能とし、画面下部の操作ボタンへ常に到達可能にする。
- デバッグ表示として未開放ステージの条件ヒントを巣穴に表示する。
- Configの `debugToolsEnabled` が有効な場合、Character Roomのキャラクター画面からZE・KAI・HARAを個別に最大化し、全状態値を初期値へリセットできる。これらの操作ではターンと食料を消費しない。
- デバッグ操作でHARAを最大化した場合も通常仕様と同じHARA MAXイベントを予約し、次ターンResultで最大到達を表示した後、固有イベント完了時に生成とHARAリセットを行う。イベント開始前は巣穴の再開ボタンから必ずイベントへ戻れるため進行不能にならない。

## 20.3 レイアウト・背景・会話表示

- 巣穴と共通シェルは暗い洞窟背景、深い緑と黒の半透明パネル、苔色と真鍮色のアクセントを使い、ゴブリンの巣穴らしい雰囲気を持たせる。本文と操作ボタンのコントラストは維持する。
- 巣穴メイン画面は、上部にTURN・FOOD・GOBLINS・ABILITIESの独立した資源カード、中央に羊皮紙風の2×2主要行動カード、下部にCharacter Room・セーブ・ロード・タイトルのナビゲーションを配置する。全操作ボタンはゴブリンのイメージカラーである緑系に統一し、通常・ホバー・押下・フォーカス・無効状態を色調差で識別できるようにする。
- 全体マップは平和な人間王国として、村、町、村の東畑、古い礼拝堂、町の市場、ダンジョン入口、城が道路と地形でつながる明るいアニメ背景を使用する。
- 既存の全7ステージは `progressImageIds` に入口・中盤・奥の3枚を順番に保持する。「さらに進む」で進度が変わるたびに対応背景へ切り替える。
- 通常バトルで個別背景が未設定の場合、現在ステージと現在進度に対応する背景を使用する。チュートリアルバトルは村の入口背景を明示参照する。
- NPC会話による情報取得イベントは `presentationMode: overheard_conversation` とし、複数種類の成人村人シルエットが会話しているEvent CGと、ノードごとの話者シルエットを表示する。
- 背景画像はノイズ塗り、粒状感、点描状テクスチャを避け、滑らかなグラデーションと明瞭なセル調の日本アニメ背景として制作する。
- `worldMapImageId`、`hideoutBackgroundImageId`、ステージの `mapImageId` / `progressImageIds`、イベントノードの `speakerImageId` はConfig管理画面から変更できる。

## 20.4 イベントCG回想

- タイトル画面に「イベントCG回想」ボタンを設置する。
- 回想対象は `type: character_event`、有効な `characterId`、1件以上の `eventCgId` をすべて持つ、キャラクターに紐付いたイベントだけとする。シナリオ、探索情報、システムイベントなどは対象外とする。
- 対象イベントがゲーム中に一度でも開始された時点で、そのイベントを回想一覧へ解放する。
- 解放履歴は通常セーブの `unlockedCharacterEventIds` に含めるとともに、専用のローカル解放データへ即時保存する。新規ゲーム開始、手動セーブ忘れ、別セーブ読込後も解放済み回想を維持する。
- 回想一覧にはEvent CGのサムネイル、キャラクター名、イベント名、解放数を表示する。未解放イベントの内容とサムネイルは表示しない。
- 「回想する」を選ぶと対象イベント全体を通常イベントレイアウトで再生する。回想再生では `completedEvents`、ターン、食料、状態値、フラグ、Unit Generationなどゲーム進行を一切変更しない。
- イベント終了またはスキップ後は回想一覧へ戻る。主要操作は縦スクロールで常に到達可能にする。

## 21. 本仕様の対象外

- 成人向けイベントの具体的な本文、画像、演出
- 製品版の最終ゲームエンジン決定。ただし初回プロトタイプはGodot 4.xを使用する。
- オンライン機能、課金、広告、クラウドセーブ
- 原案に存在しない追加シナリオ、追加目的、追加エンディング

## 22. 初回開発・プロトタイプ規則

初回開発では `docs/INITIAL_DEVELOPMENT_RULES.md` を必須規則として適用する。

- 初回の文字ベース仮画像規則を基本とする。ユーザーが明示的にImagen/ImageGen利用を開放した追加素材は、成人・一般向け表現に限定して利用できる。
- キャラクター、マップ、イベントCG、カットインの仮画像はPython画像ライブラリで文字ベースのPNGとして生成する。
- 仮画像はID、用途、寸法、`PLACEHOLDER` 表示を持ち、実画像への差し替えだけでコード変更が不要な構造にする。
- カットインとバトルエフェクトはGodot 4.xの `CanvasLayer`、`Control`、`AnimationPlayer`、`Tween`、`ShaderMaterial`、`GPUParticles2D` などで実装する。
- プロトタイプ完了時には、カットインと最低1種類の技エフェクトをゲーム内トリガーから実際に再生して確認する。
- Config管理画面を初回プロトタイプに含め、主要データをフォーム操作だけで追加・編集・検証・書き出しできるようにする。
- 通常エンディングと全員HARA MAXエンディングには、Godot実画面でチュートリアルから城攻略までを自動再生する開発者向け視覚テストBATをそれぞれ用意する。成功・失敗を画面と終了コードで判定し、成功時の最終画面をPNG保存する。
- 別系統のフル進行回帰テストとして、デバッグ用状態変更を使わず、通常のバトル、探索、部下探索、Room行動、ターン終了、HARA MAXイベント、ステージ進行だけで、全10キャラクター獲得、全7ステージ攻略、全員HARA MAXエンディング、最終セーブ復元までを検証するBATを用意する。
- フル進行回帰テストは、ダブルクリック時にGodotウィンドウで実タイトル・イベント・バトル・Result・Room・マップ・ステージ・エンディング画面を表示し、自動カーソルが実ボタンをハイライトしてUI信号を押下する視認版を標準とする。全進行照合後は実エンディング画面と結果一覧をPNG保存し、CI向けヘッドレス版はコマンド引数で明示的に選択できるようにする。
