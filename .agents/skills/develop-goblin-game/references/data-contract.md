# データ・実装契約

## 責務分離

### JSONで管理する

- 全体設定、初期値、消費量、報酬、難度係数
- ステージ、地点、探索テーブル、開放条件
- `Character Event / External Event` のトリガー、ノード、選択肢、`Event CG`、許可済みアクション
- `RecruitableCharacter`、`CharacterRoom / holding_room`
- `interactionCount`、`growthState`、`growthProgress`、進行条件
- `Unit Generation Event`、通常ユニット、特殊ユニット
- バトル、敵、技、モーションID、カットイン条件
- ゴブリン、特殊能力、アイテム、ローカライズ
- ゴブリン1体当たりのHP・攻撃力、参加上限、補正順序、戦闘終了時の勢力反映設定
- エンディング条件

同じデータ種別の追加・編集はConfig管理画面から行えるようにし、JSONの手書きやゲームコード変更を要求しない。

### コードで管理する

- ターン進行順序
- 条件評価器
- イベントノード遷移
- バトル計算と結果確定
- 資源増減と下限制御
- 状態機械
- JSON Schema検証と参照整合性検証
- セーブ、ロード、バージョン移行
- 再現可能な乱数管理

## イベントアクションの許可リスト

- フラグ設定
- 食料増減
- ゴブリン数増減
- アイテム付与・削除
- キャラクター状態・進行度・部屋割り当ての変更
- `character_capture` / `character_recruitment`
- `interactionCount` 加算
- `growthState` 変更と `growthProgress` 加算
- `Unit Generation Event` 予約・開始
- 通常ユニット・特殊ユニット生成
- ステージ状態変更
- 特殊能力解放
- バトル開始
- 後続イベント予約
- エンディング開始

許可リスト外のアクションは読み込み時に拒否する。任意スクリプト、コマンド、動的コード、リモート参照を実行しない。

## データ検証

- すべてのJSONに対応するJSON Schemaを用意する。
- ID一意性、参照先の存在、数値範囲、列挙値、必須フィールドを検証する。
- イベントノード、ステージ依存、能力依存の循環を検出する。
- アセット参照はコンテンツルートからの相対パスだけを許可する。
- エラーはファイル、ID、JSONパス、理由を含める。
- 本番起動前とCIの両方で検証できる形にする。
- Config管理画面とゲーム本体で同じスキーマと参照整合性規則を使用する。

## 勢力連動バトル計算

- `partyMaxHp = deployedGoblinCount * hpPerGoblin` とする。
- `activeGoblinCount = ceil(partyCurrentHp / hpPerGoblin)` とし、0から参加数へ制限する。
- `partyAttack = activeGoblinCount * attackPerGoblin` とする。
- 特殊能力と状態補正は基本値の算出後に、JSONで定義した順序に従って適用する。
- 入力値、丸め、上限、戦闘終了時の勢力反映をConfig管理画面で編集可能にする。

## セーブ互換

- セーブスキーマバージョンとコンテンツバージョンを保存する。
- ターン、食料、勢力、所持品、ユニット、能力、ステージ、イベント、キャラクター進行、派遣、乱数状態を保存する。
- キャラクターごとに `acquisitionState`、`roomAssignmentState`、`roomId`、`interactionCount`、`growthState`、`growthProgress`、`unitGenerationCount`、最終イベント実行IDを保存する。
- データIDを変更するときは旧IDから新IDへの移行を定義する。
- 追加フィールドには安全な既定値を定義し、古いセーブを読み込むテストを追加する。

## 最低限の回帰テスト

- 冒頭からチュートリアル終了まで指定順で進む。
- 最初のバトルは固定敗北し、ゲームオーバーにならない。
- 次の `RecruitableCharacter` 戦は勝利後に `character_capture` から `holding_room` 割り当てへ進む。
- 4種類の拠点行動がターンと設定された食料を消費する。
- 食料ゼロで勢力が減り、勢力ゼロでゲームオーバーになる。
- 探索条件がアイテム、能力、フラグで正しく分岐する。
- 対象キャラクターのHP50%未満でカットインが一度だけ発生する。
- `special_interaction` の正常完了時だけ `interactionCount` が増える。
- 閾値到達で `growthState` が `inactive -> incubating -> ready -> completed` の順に遷移する。
- `ready` 到達後の `Unit Generation Event` 完了時だけユニットが生成される。
- セーブ・ロードとイベント再試行で同一生成イベントが重複適用されない。
- 特殊能力ユニットの所持で次ステージが開放される。
- 城の攻略でエンディングへ遷移する。
- 不正JSON、未解決参照、重複IDを安全に拒否する。
- Config管理画面で保存したキャラクター、イベント、マップ、条件、アイテム、能力、バトル値がゲームへ反映される。
- ゴブリン数と1体当たり設定値を変えたとき、主人公側HP・攻撃力が仕様式どおり変化する。
- セーブ・ロード後に進行状態と乱数結果を復元する。
