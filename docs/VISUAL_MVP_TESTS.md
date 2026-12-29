# MVP視覚自動テスト

開発者がGodotの実画面を見ながら、MVPの主要導線と2種類のエンディングを確認するための自動テストである。テスト中のマウス・キーボード操作は不要。

## 1. 通常エンディング

`visual_test_standard_ending.bat` をダブルクリックする。

次を自動表示・検証する。

1. 冒頭イベント
2. 攻撃操作を含む固定敗北チュートリアル
3. 獲得対象キャラクター戦とHP50%未満カットイン
4. チュートリアルResultとCharacter Room追加
5. HARA MAX履歴が不足した状態
6. 城攻略と通常エンディングイベント
7. `ENDING — STANDARD` 画面

## 2. 全員HARA MAXエンディング

`visual_test_all_hara_max_ending.bat` をダブルクリックする。

通常ルートと同じチュートリアルに加え、HARA生成設定を持つ全5キャラクターのHARA MAX到達履歴を作成する。状態値をリセットした後も履歴が保持されることを条件一覧で表示し、城攻略後に `ENDING — ALL HARA MAX` へ到達することを検証する。

## 結果

- 各工程は画面下部の `VISUAL AUTO TEST` 表示で確認できる。
- 成功時は最終画面に `PASS 10/10` を表示し、6秒後に自動終了する。
- 失敗時は理由を画面に表示し、終了コード1を返す。
- 成功時の最終画面は `.runtime/appdata/Godot/app_userdata/Goblin Dominion Prototype/` にPNG保存する。
- コマンドライン検証で終了後の一時停止を省略する場合は、BATへ `--no-pause` を渡す。
