data_user フォルダについて（外部config差し替え）
================================================

このフォルダにファイルを置くと、同梱データより優先して読み込まれます。
本体データは書き換わらないので、ファイルを消せばいつでも元に戻ります。

■ 文章・数値データの差し替え
  game_data.json をこのフォルダに置くと、その内容でゲームが起動します。
  元データはゲーム本体フォルダの content/game_data.json が正本です。
  編集は管理画面（start_admin.bat）かテキストエディタで行えます。
  ※ JSONが壊れている場合は無視され、同梱データで起動します。
     その際 user://external_data_error.log に理由が残ります
     （実パスは %APPDATA%\Godot\app_userdata\Goblin Dominion Prototype\ ）。

■ 画像の差し替え
  差し替えたい画像を、同梱時と同じ相対パスでこのフォルダに置きます。
  例: data_user/assets/generated/characters/campaign/knight.png
  対応形式: PNG / JPG / GIF（元データと同じ形式推奨）

■ 音楽・効果音の差し替え
  BGM: data_user/assets/audio/<曲名>.wav（settings.audio のパスに一致させる）
  SE : data_user/assets/audio/se/<名前>.wav
  形式は WAV のみ対応です。

■ 開発メモ
  探索順は (1) exe横の data_user (2) プロジェクト直下の data_user の順。
  販売時は exe と同じフォルダにこの data_user を同梱する想定。
