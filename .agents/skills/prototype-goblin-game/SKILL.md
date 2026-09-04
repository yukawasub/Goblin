---
name: prototype-goblin-game
description: Gobiln Gameの初回Godot 4.xプロトタイプとConfig管理画面を作成・更新・検証する。文字ベースのサンプル画像、Python/Pillowによる仮素材生成、キャラクター・マップ・Event CG・カットイン、Godotで動作する演出、JSONをフォームで追加編集する管理UX、ゴブリン数連動のHP・攻撃力、初回プレイアブル確認を扱う作業で使用する。GPT Imageや生成AI画像は使用しない。
---

# Prototype Goblin Game

## 必須ルール

- GPT Image、ImageGen、拡散モデル、画像生成APIを使用しない。
- 仮画像をPythonとPillowで決定的に生成し、文字、単色、枠線、グリッド、単純図形だけで構成する。
- カットインとバトルエフェクトをGodot 4.x上で実際に動かす。静止画像の表示だけで完了扱いにしない。
- Config管理画面を初回必須成果物として実装し、主要データの追加・編集にJSONの手書きを要求しない。
- 主人公側HPと攻撃力を参加中の有効ゴブリン数と1体当たり設定値から算出する。
- 原案のゲーム構造と固定変換語を変更しない。
- 成人向け・残酷な仮素材を作らない。

## 必須参照

作業開始時に次を読む。

1. `../../../docs/GAME_SPEC.md`
2. `../../../docs/INITIAL_DEVELOPMENT_RULES.md`
3. `../develop-goblin-game/references/terminology-contract.md`
4. `../develop-goblin-game/references/concept-contract.md`
5. `references/godot-prototype-contract.md`
6. `references/admin-config-contract.md`

## ワークフロー

1. Godotプロジェクト、Godotバージョン、Python、Pillow、既存アセット構成を確認する。
2. `scripts/generate_placeholder_assets.py` を実行し、初回必須PNGとマニフェストを生成する。
3. 画像IDとパスをJSONまたはGodot Resourceから参照し、コードへファイル名を直書きしない。
4. Config管理画面を実装し、主要JSONを一覧、フォーム、アセットプレビュー、条件ビルダー、検証ペインから編集できるようにする。
5. 管理画面で保存したJSONをGodot側と同じ検証契約で読み込み、表示とロジックへ反映する。
6. `CutInPlayer` と `BattleEffectPlayer` を再利用可能なGodotシーンとして実装する。
7. HP50%未満のトリガーからカットインを1回だけ再生する。
8. 最低1種類の技からヒットフラッシュ、画面揺れ、衝撃エフェクトを再生する。
9. ゴブリン数と1体当たり設定値から主人公側HP・攻撃力を計算し、HP減少時に攻撃力を再計算する。
10. 管理画面とGodotを実際に起動し、編集、保存、反映、初回再生、連続再生を確認する。
11. 実行コマンド、確認した画面・シーン、未確認事項を報告する。

## 仮画像生成

リポジトリルートから実行する。

```text
python .agents/skills/prototype-goblin-game/scripts/generate_placeholder_assets.py --output assets/placeholders/generated
```

標準の `python` がなければ利用可能なPython実行ファイルを特定する。Pillowがなければ勝手に別方式へ変更せず、依存関係の追加許可または利用可能なランタイムを確認する。

生成後に次を確認する。

- `character_01.png`: 512×512
- `map_01.png`: 1280×720
- `event_cg_01.png`: 768×768
- `cutin_01.png`: 1280×360
- `placeholder_manifest.json`: 4画像の寸法、用途、SHA-256、非AI生成フラグ

## Godot実装

- 固定タイミングのカットインに `AnimationPlayer` を使う。
- 動的な開始位置、画面揺れ、フラッシュ補間に毎回新しい `Tween` を作る。
- UIとカットインを `CanvasLayer` でゲームワールドから分離する。
- 衝撃表現に `GPUParticles2D`、`Line2D`、`Polygon2D`、`ShaderMaterial` のいずれかを使う。
- 再生後に位置、色、スケール、表示、入力状態を初期値へ戻す。
- `cutin_finished` と `effect_finished` シグナルを発行する。
- エフェクト設定を `effectId` でデータから参照する。

## Config管理画面

- `references/admin-config-contract.md` の画面構成、編集対象、保存契約、受け入れテストを実装する。
- キャラクター画像、イベント台詞・画像、マップ画像、開放条件、アイテム、特殊能力、レベル、能力値、ゴブリン1体当たりの強さをフォームで追加・編集する。
- アセット参照は登録済み相対パスから選択し、サムネイルと参照元を表示する。
- 保存前にスキーマと参照を検証し、エラー時は公開用JSONを書き換えない。
- 管理画面だけで完結した見た目にせず、書き出したデータを実際のGodotプロトタイプで読み込んで確認する。

## 完了条件

- Python生成スクリプトを実行して4画像とマニフェストを再生成できる。
- Godotが生成画像をインポートして表示できる。
- HP条件カットインがスライドインから終了まで1回だけ動く。
- 最低1種類のバトル技エフェクトがゲーム内トリガーから動く。
- 同じ演出を複数回再生しても初期状態へ戻る。
- Config管理画面から必須データを追加・編集・検証・保存でき、JSONの手書きが不要である。
- Config管理画面の変更がGodotの画像、台詞、マップ、開放条件、能力値へ反映される。
- ゴブリン数の変化で主人公側HP・攻撃力が仕様どおり変化する。
- Godotを実行していない場合は完了と報告しない。
