# Godotプロトタイプ契約

## 対象

- Godot 4.x
- GDScript 2
- 2Dプロトタイプ
- 外部画像なしでも成立するカットインとバトルエフェクト

## 推奨ファイル構成

```text
assets/placeholders/generated/
data/effects.json
scenes/effects/cut_in_player.tscn
scenes/effects/battle_effect_player.tscn
scenes/debug/effects_debug.tscn
scripts/effects/cut_in_player.gd
scripts/effects/battle_effect_player.gd
tests/
```

## CutInPlayer

推奨ノード:

```text
CutInPlayer (CanvasLayer)
  Overlay (Control)
    Backdrop (ColorRect)
    CutInTexture (TextureRect)
    CutInLabel (Label)
    AnimationPlayer
```

公開API:

```gdscript
signal cutin_finished(cutin_id: StringName)

func play_cutin(cutin_id: StringName, texture: Texture2D, label_text: String) -> void
func is_playing() -> bool
func reset() -> void
```

規則:

- `CanvasLayer` をHUDより上、デバッグUIより下のレイヤーへ置く。
- `mouse_filter` を再生終了時に `MOUSE_FILTER_IGNORE` へ戻す。
- 多重要求は拒否またはキューへ積み、同一カットインを同時再生しない。
- スライドイン、短い保持、スライドアウトを目視できる長さにする。
- `AnimationPlayer` の固定トラックと、画面幅に依存するTween値を分離する。

## BattleEffectPlayer

公開API:

```gdscript
signal effect_finished(effect_id: StringName)

func play_effect(effect_id: StringName, world_position: Vector2, target: CanvasItem) -> void
func reset() -> void
```

初回エフェクトセット:

1. 対象の `modulate` またはShaderパラメータを短時間変化させる。
2. `Camera2D` またはバトルルートを小さく揺らし、必ず元座標へ戻す。
3. `GPUParticles2D`、`Line2D`、`Polygon2D` のいずれかで非流血の衝撃を表示する。

## データ例

```json
{
  "id": "battle_effect_basic_hit",
  "flashColor": "#FFF4B0",
  "flashDuration": 0.08,
  "shakeStrength": 8.0,
  "shakeDuration": 0.16,
  "particlePreset": "impact_square"
}
```

値はプロトタイプ用であり、コードへ埋め込まず設定として調整可能にする。

## 検証

- カットインの前後で `visible`、位置、色、スケール、入力状態が期待値へ戻る。
- HP閾値フラグにより同じ戦闘中にカットインが2回発生しない。
- エフェクトを連続2回再生してもカメラまたはルートの座標がずれない。
- 対象ノードが途中で解放されてもエラーでゲーム進行を停止しない。
- デバッグシーンからカットインと各エフェクトを個別再生できる。
- Godot実行ログにパースエラー、欠落リソース、シグナル接続エラーがない。
