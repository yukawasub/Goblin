#!/usr/bin/env python3
"""2026-12-31 仕様変更 (ユーザー指定):
1. イベント種別を2種 (じっくり行為 / 全力種付け) に再編。段階は絶望値ベース
   (通常 / 絶望値・高 / 絶望値最大) の3段階。
2. 快楽値 (KAI) を設定から完全に除去する。
3. 全イベントの文章を全面見直し: 構成は基本「セリフ+地の文+セリフ」、
   ゴブリンの鳴き声セリフ入り、地の文は自然で簡潔に (yomiyasu基準)、
   1イベント200〜300字目安、重複本文ゼロ。
前提は維持: ゴブリンは「性欲のまま女を犯すケダモノ」として認知されている /
複数体で来る / 言葉での屈服なし / 「王」なし / 射精はクライマックスに文章で。
"""
import copy
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA_PATH = ROOT / "content" / "game_data.json"

ACTIONS = [
    {"id": "action_a", "displayName": "じっくり行為", "variants": [
        ("default", "通常", {"ze": 30, "hara": 15}),
        ("zeMid", "絶望値・高", {"ze": 15, "hara": 15}),
        ("zeMax", "絶望値最大", {"ze": 0, "hara": 15}),
    ]},
    {"id": "action_b", "displayName": "全力種付け", "variants": [
        ("default", "通常", {"ze": 10, "hara": 35}),
        ("zeMid", "絶望値・高", {"ze": 5, "hara": 35}),
        ("zeMax", "絶望値最大", {"ze": 0, "hara": 35}),
    ]},
]
SLUG = {"default": "default", "zeMid": "zemax", "zeMax": "ze_max"}

# ゴブリンの鳴き声 (人語は話さない)。短いので重複チェック (>15字) の対象外。
CRIES = [
    "ぐるるる……", "げぎゃっ、げぎゃっ！", "……ぐりゅっ！", "がうっ、がうっ！",
    "ぐおお……", "ぐひっ、ぐひひ……", "げっ、げげっ！", "ぐるっ……がうっ！",
    "ががっ、がががっ！", "ぐりゅりゅ……", "げぎゃぎゃ……！", "うぐっ、ぐおっ！",
]

# キャラ別セリフバンク。キーは scripts の段階: n=通常 m=絶望値・高 x=絶望値最大。
# a=じっくり行為 b=全力種付け。open=導入のセリフ close=締めのセリフ。
VOICE = {
    "village_girl_01": {  # ミナ: 内気で丁寧、おどおど
        "frag": "エプロンの裾が土に汚れ、震える膝が何度も崩れそうになる",
        "a_open_n": "あ、あの……来ないでください……。ゴブリンが何をするか、知ってます。知ってるから、怖いんです……！",
        "a_close_n": "やだ……やだぁ……。姉さん、助けて……私、まだ帰りたい……",
        "a_open_m": "もう、やめてください……。何度も何度も……私、だんだん何も考えられなくなって……",
        "a_close_m": "うぅ……。誰か、気づいて……。声、出しても届かないのに……",
        "a_open_x": "……あ……。……来たんですね……。もう、声も出ない……",
        "a_close_x": "…………。……寒い……。早く、終わって……",
        "b_open_n": "そ、そんな……種付けなんて、やだ……！　私、まだ何も……お願い、離してください……！",
        "b_close_n": "う、うぅ……。いまの、ぜんぶ中……？　やだ、やだよぉ……",
        "b_open_m": "また……？　もうお腹が重いのに……。これ以上は、ほんとに、赤ちゃんが……",
        "b_close_m": "ひっ……。あつい……。また注がれた……私、どうなっちゃうの……",
        "b_open_x": "……あ……。……また、種付け……。もう、数えるのもやめた……",
        "b_close_x": "…………。……お腹、重い……。それだけ、分かる……",
        "cap_open": "や、やだ……！　囲まないで……！　畑のものなら全部あげますから、私じゃなくても……！",
        "cap_close": "つ、連れて行くんですか……？　う、うぅ……。姉さん、ごめんなさい……私、捕まっちゃった……",
        "haru25": "お腹の奥が、ときどき熱いんです……。気のせいだって、思いたいのに……",
        "haru50": "半分まで来たって、こと……？　やだ……私の中、変わっていってる……",
        "haru75": "もう少しで満ちるって……。考えたくない。考えたくないのに、身体は正直で……",
        "preg_open": "嘘……。私のお腹に、ゴブリンの子……？　そんな、そんなこと……",
        "preg_close": "姉さん……。私、どうしたらいいの……。お腹、どんどん大きくなって……",
        "birth_open": "あ……ああ……！　う、生まれる……！　いたい、いたい……！",
        "birth_close": "姉さん……まだ、来ない……。もう、何日経ったんだろう……",
        "post_open": "生まれたのに……終わらないんですね……。この巣穴で、私はずっと……",
        "post_close": "……次は、いつですか……。聞いても、答えは返ってこないのに……",
        "arrive": "",
    },
    "village_girl_02": {  # リタ: 姉、毅然、守る強がり
        "frag": "深緑の三つ編みが乱れ、白いエプロンが土にまみれる",
        "a_open_n": "ミナには近づかないで……！　私が相手になるから、あの子だけは……！",
        "a_close_n": "くっ……。泣いてなんか、いない……。私は、まだ折れてない……",
        "a_open_m": "何度来ても同じよ……。私の心までは、奪えない……はず、なのに……",
        "a_close_m": "はぁ、はぁ……。ミナ……無事でいて。私のことは、いいから……",
        "a_open_x": "……また、あなたたち……。……もう、怒る気力も……",
        "a_close_x": "…………。……ミナ……ごめんね……姉さん、もう……",
        "b_open_n": "種付け……？　冗談じゃないわ。私を孕ませて、群れを増やすつもり……！",
        "b_close_n": "くっ……！　こんなに注いで……私の身体を、巣の道具に……！",
        "b_open_m": "また種付け……。分かってるわよ、目的は……。でも、怖くないって言ったら嘘になる……",
        "b_close_m": "はぁ……はぁ……。お腹が、熱い……。これが、あんたたちのやり方なのね……",
        "b_open_x": "……どうぞ……じゃない。……私は、まだ……ああ、もう、言葉が……",
        "b_close_x": "…………。……重い……。お腹だけが、はっきりしてる……",
        "cap_open": "待ちなさい……！　村の皆は逃げたはず……私を連れて行けば、それで済む話でしょう……！",
        "cap_close": "ミナ……無事でいて……。私は……大丈夫。大丈夫だから……",
        "haru25": "お腹の奥に、熱が残ってる……。気づかないふりは、もうできないわね……",
        "haru50": "半分……。私の身体が、巣のために作り替えられていくみたい……",
        "haru75": "あと少しで満ちる……。怖い。でも、それ以上に悔しい……",
        "preg_open": "孕んだ……。私が、ゴブリンの子を……。ミナに、なんて言えば……",
        "preg_close": "お腹の子は、罪じゃないのに……。なのに、震えが止まらない……",
        "birth_open": "う、うう……！　来る……生まれる……！　ああっ……！",
        "birth_close": "ミナ……。あんただけは、ここに来ちゃだめ……絶対に……",
        "post_open": "生んでも、解放じゃないのね……。分かってたはずなのに、認めたくなかった……",
        "post_close": "次も、その次も……。私の身体は、巣のものにされていく……",
        "arrive": "ミナ……！　無事だったのね……。よかった……本当に、よかった……",
    },
    "mage_apprentice": {  # ルルナ: 元気で早口、好奇心
        "frag": "宝玉の杖を取り落とし、見習いローブの裾が大きく乱れる",
        "a_open_n": "わ、わわっ……！　本で読んだ通りだ……知ってるのと、襲われるのは、全然違う……！",
        "a_close_n": "うぅ……。実験と、ぜんっぜん違う……。怖い、怖いよぉ……",
        "a_open_m": "また来た……。もう記録する元気もないよ……頭がぼーっとする……",
        "a_close_m": "はぁ……はぁ……。エルミナ先輩……助けて、ください……",
        "a_open_x": "……あ……。……もう、驚く力も残ってない……",
        "a_close_x": "…………。……杖、どこ……。もう、どうでもいいか……",
        "b_open_n": "た、種付け！？　やだやだ、知識としては知ってても、されるのは別……！",
        "b_close_n": "うぅ……。中、熱い……。これ、ほんとに孕んじゃうやつだ……",
        "b_open_m": "また……？　あんたたち、増えることしか考えてない……分かってる、けど……",
        "b_close_m": "はぁ、はぁ……。お腹がどくどくする……怖い……",
        "b_open_x": "……ああ……。……また、お腹に……。……もういい、早くして……",
        "b_close_x": "…………。……重い……。数えるの、やめた……",
        "cap_open": "わわっ、囲まれた……！？　ま、待って、話せば分かる……分かんないか、こいつら……！",
        "cap_close": "つ、連れて行かれる……！　先輩、ごめんなさい……私、捕まっちゃった……",
        "haru25": "お腹の奥が熱い……。これ、魔力じゃなくて……うう、考えたくない……",
        "haru50": "半分……。観察してる場合じゃないのに、つい数えちゃう……怖い……",
        "haru75": "もう少しで満ちる……。私の身体、どうなっちゃうの……",
        "preg_open": "孕んだ……。あたしが、ゴブリンの子を……。先輩、聞いたら驚くだろうな……",
        "preg_close": "お腹、大きくなってく……。怖いけど、記録だけは……いや、もう無理……",
        "birth_open": "い、いたい……！　生まれる、生まれちゃう……！　あああ……！",
        "birth_close": "先輩……。あたし、まだここにいるよ……迎えに、来て……",
        "post_open": "生んだのに、帰れないんだ……。実験材料みたいに、ずっとここで……",
        "post_close": "次は結界破りの子を、なんて……。あたしの身体、道具みたい……",
        "arrive": "",
    },
    "town_girl_01": {  # サラ: 知的で理知的
        "frag": "肩掛け鞄が床に落ち、薬草の匂いが土の匂いに消されていく",
        "a_open_n": "本で読んで知っています……。ゴブリンが女に何をするか。知ってるからこそ、怖いんです……",
        "a_close_n": "知識と現実は、違いました……。こんなに、力の差があるなんて……",
        "a_open_m": "また……。観察する余裕も、なくなってきました……頭が、回らない……",
        "a_close_m": "はぁ……。店の皆は、私が消えたことに気づいたでしょうか……",
        "a_open_x": "……あ……。……もう、考えるのも……やめたい……",
        "a_close_x": "…………。……本の世界は、平和だったな……",
        "b_open_n": "種付け……。繁殖のためだけに、私を……。理解できても、受け入れられません……！",
        "b_close_n": "こんなに……。熱が、奥に残ってる……私、孕まされてしまう……",
        "b_open_m": "またですか……。身体の変化は、もう記録するまでもなく分かります……怖い……",
        "b_close_m": "はぁ……。注がれた分だけ、お腹が重い……。これが現実、なんですね……",
        "b_open_x": "……ええ……。……もう、抵抗の意味も……薄れて……",
        "b_close_x": "…………。……お腹だけが、重い……",
        "cap_open": "囲まれた……。逃げ道の計算は、もう終わりました。……それでも、怖いものは怖い……！",
        "cap_close": "連れて行くんですね……。店の鍵も、かけられなかったな……",
        "haru25": "お腹の奥に熱が……。薬草の知識では、説明できない変化です……",
        "haru50": "半分まで……。観察すればするほど、逃げられない現実が見えてきます……",
        "haru75": "満ちるまで、あと少し……。知ることが、こんなに残酷だなんて……",
        "preg_open": "孕みました……。私が、ゴブリンの子を。……認めたくなかったのに……",
        "preg_close": "お腹の子に罪はない。それでも、この手の震えは止まらないんです……",
        "birth_open": "あ、ああ……！　生まれる……！　知識なんて、何の役にも……！",
        "birth_close": "誰か……。店の明かりが、恋しい……。もう、遠い話ですね……",
        "post_open": "出産しても、終わりではない……。次の周期が、もう始まっている……",
        "post_close": "私の身体は、巣の記録みたいに使われていくんですね……",
        "arrive": "",
    },
    "town_girl_02": {  # ティア: 明るく社交的、軽快
        "frag": "お気に入りのドレスが土にまみれ、結った髪がほどけて散る",
        "a_open_n": "ちょ、ちょっと待って……！　あたし高いんだよ？　……なんて、聞いてないよね、こいつら……",
        "a_close_n": "うぅ……。ドレス、ボロボロ……。それより、怖いのが勝っちゃう……",
        "a_open_m": "またぁ……？　もう笑ってごまかせないよ……声、震えてるし……",
        "a_close_m": "はぁ、はぁ……。誰か、あたしがいないって気づいてる……？",
        "a_open_x": "……あ……。……もう、明るくする気力もない……",
        "a_close_x": "…………。……寒い……。誰か、名前呼んで……",
        "b_open_n": "た、種付け！？　あたしを孕ませて増えるつもり！？　勝手すぎるでしょ……！",
        "b_close_n": "うぅ……。中、すごい熱い……。これ、本気で孕ませに来てる……",
        "b_open_m": "また種付け……。あたしのお腹、巣の畑みたいに思われてる……怖い……",
        "b_close_m": "はぁ……。重い……。注がれるたび、現実が増えていく……",
        "b_open_x": "……ああ……。……もう、数も忘れた……早く終わって……",
        "b_close_x": "…………。……お腹、重い……それだけ……",
        "cap_open": "きゃっ……！　囲まれた！？　ねえ、話し合おう？　……目、怖い……やだ、来ないで……！",
        "cap_close": "連れて行かれる……。店の新作、明日並べるはずだったのに……",
        "haru25": "お腹の奥が熱い……。気のせいって言い切れないのが、悔しい……",
        "haru50": "半分だって……。あたしの身体、どうなっていくの……",
        "haru75": "満ちるまで少し……。考えると泣けてくる……",
        "preg_open": "孕んじゃった……。あたしが、ゴブリンの子……。笑えない、ほんとに笑えない……",
        "preg_close": "お腹大きくなるの、鏡で見たくない……。でも現実なんだよね……",
        "birth_open": "いたい、いたい……！　生まれる……！　あああっ……！",
        "birth_close": "誰か……。店の明かり、もう一度見たいな……",
        "post_open": "生んでも帰れないんだね……。あたしの日常、もう戻らないんだ……",
        "post_close": "次も、その次も……。あたしは巣のお母さんにされていく……",
        "arrive": "え、あたし……連れて来られたの……？　ここ、どこ……？　ねえ、誰か答えて……",
    },
}
VOICE.update({
    "cleric": {  # カノン: 清らかで静謐、祈り
        "frag": "白い法衣が土に汚れ、祈りの手が震えて組めなくなる",
        "a_open_n": "神よ……。ゴブリンの所業は教典で知っています……知っているのに、身体が震えます……",
        "a_close_n": "祈りが、届きません……。それでも、私はまだ祈ります……",
        "a_open_m": "また……。祈りの言葉が、だんだん出てこなくなる……怖い……",
        "a_close_m": "神よ……。どうか、他の方々だけは……お守りください……",
        "a_open_x": "……神よ……。……声が、出ません……",
        "a_close_x": "…………。……祈りだけは、まだ……",
        "b_open_n": "種付け……。清い身体を、巣の苗床に……。神よ、なぜお見捨てに……",
        "b_close_n": "熱が、奥に……。私の身体が、変わっていく……怖い……",
        "b_open_m": "また種付け……。お腹の重さが、祈りを曇らせます……",
        "b_close_m": "はぁ……。注がれました……。神よ、見ていらっしゃいますか……",
        "b_open_x": "……あ……。……もう、祈る形に手が組めない……",
        "b_close_x": "…………。……お腹、重い……。神よ……",
        "cap_open": "囲まれましたね……。逃げられるとは思っていません。でも……怖くない、はずが……！",
        "cap_close": "連れて行かれるのですね……。神よ、村の皆をお守りください……",
        "haru25": "お腹の奥に、熱が宿っています……。祈っても、消えてくれません……",
        "haru50": "半分……。身体の変化が、静かに進んでいくのが分かります……",
        "haru75": "満ちるまで、あと少し……。神よ、力を……",
        "preg_open": "孕んでしまいました……。私が、ゴブリンの子を……。神よ……",
        "preg_close": "この子に罪はありません……。分かっているのに、手が震えます……",
        "birth_open": "あ、ああ……！　生まれます……！　神よ、お力を……！",
        "birth_close": "神よ……。私はまだ、ここにいます……見捨てないで……",
        "post_open": "生んでも、救いは来ませんでした……。次が、もう始まっています……",
        "post_close": "私の祈りは、巣の静けさに溶けていく……",
        "arrive": "",
    },
    "knight": {  # レイラ: 凛々しく職務的、騎士
        "frag": "剣を取り落とし、凛々しい顔に初めて動揺が浮かぶ",
        "a_open_n": "ゴブリンの習性は戦術書で知っている……！　だが、実際に囲まれると、話が違う……！",
        "a_close_n": "くっ……。剣士の誇りまで、奪えるものか……！",
        "a_open_m": "またか……。抵抗の型が、だんだん崩れていく……情けない……",
        "a_close_m": "はぁ、はぁ……。部下たちは、無事に退けたはず……それだけでいい……",
        "a_open_x": "……また……。……もう、剣を握る気力も……",
        "a_close_x": "…………。……寒いな……。騎士団は、来ないか……",
        "b_open_n": "種付けだと……！　私を孕ませて兵を増やす気か……！　ふざけるな……！",
        "b_close_n": "くっ……！　奥に、熱が……！　これが奴らの増え方か……！",
        "b_open_m": "また種付け……。分かっている。目的は増殖だ。……それでも、身体は震える……",
        "b_close_m": "はぁ……はぁ……。注がれた……。お腹の重さが、現実を教えてくる……",
        "b_open_x": "……ああ……。……もう、抵抗の型も思い出せない……",
        "b_close_x": "…………。……重い……。それだけが、確かだ……",
        "cap_open": "囲まれたか……！　退路は……ない。だが、ここで怯えるわけには……！",
        "cap_close": "連れて行くなら、行け……！　だが、いつか必ず……くっ……",
        "haru25": "お腹の奥に熱が残る……。戦場の勘が、変化を告げている……",
        "haru50": "半分まで満ちた、か……。私の身体が、敵の補給路にされていく……",
        "haru75": "満ちるまで少し……。歯を食いしばるしかないのが、悔しい……",
        "preg_open": "孕んだ……私が、ゴブリンの子を……。騎士として、女として……くっ……",
        "preg_close": "お腹の子は戦う相手じゃない……。分かっている。分かっているんだ……",
        "birth_open": "う、うう……！　生まれる……！　あああっ……！",
        "birth_close": "騎士団よ……。私はまだ、落ちていない……迎えは、まだか……",
        "post_open": "出産しても解放はない……。敵のやり方を、身をもって知った……",
        "post_close": "次も、その次も孕まされる……。それでも、心までは渡さない……",
        "arrive": "",
    },
    "sister_adult": {  # セレス: 落ち着いた年上の包容力
        "frag": "修道服の乱れを整える余裕もなく、落ち着いた声が初めて震える",
        "a_open_n": "落ち着きなさい、私……。ゴブリンが何をするかは、知っています。知っているから、怖いのですね……",
        "a_close_n": "大丈夫、大丈夫……。そう自分に言い聞かせても、手が震えます……",
        "a_open_m": "また、ですか……。皆を落ち着かせる役の私が、一番揺れているなんて……",
        "a_close_m": "はぁ……。カノンちゃんは、無事かしら……。心配で、眠れません……",
        "a_open_x": "……あら……。……もう、声を整えることも……",
        "a_close_x": "…………。……ごめんなさいね……私も、もう限界みたい……",
        "b_open_n": "種付け……。私を母にして、群れを増やす……。理解しても、震えは止まりません……",
        "b_close_n": "熱い……。奥に注がれました……。私のお腹が、巣のために……",
        "b_open_m": "また種付けですね……。身体の変化は、誤魔化せません……怖いわ……",
        "b_close_m": "はぁ……。重くなりました……。これが、あの子たちのやり方……",
        "b_open_x": "……ええ……。……もう、抵抗する姿も見せられない……",
        "b_close_x": "…………。……お腹だけが、重いわ……",
        "cap_open": "囲まれてしまいましたね……。皆さん、私の後ろへ……。ああ、手が震えます……",
        "cap_close": "連れて行くのですね……。せめて、他の方々はお見逃しを……",
        "haru25": "お腹の奥に、熱が残っています……。静かに、でも確かに進んでいるのね……",
        "haru50": "半分まで……。私の身体が変わっていくのが、分かってしまうのが辛いわ……",
        "haru75": "満ちるまで、あと少し……。落ち着け、落ち着け、私……",
        "preg_open": "孕んでしまいました……。私が、ゴブリンの子を。……母になる準備なんて、していないのに……",
        "preg_close": "この子は悪くない……。そう思うのに、涙が止まらないの……",
        "birth_open": "あ、ああ……！　生まれます……！　い、痛い……！",
        "birth_close": "皆さん……。私はまだ、ここにいます……忘れないで……",
        "post_open": "生んでも、終わりではありませんでした……。次が静かに始まっています……",
        "post_close": "私は、巣の母にされていくのですね……",
        "arrive": "",
    },
    "mage_elite": {  # エルミナ: 高慢で理論派
        "frag": "高位魔術師のローブが泥にまみれ、誇りの高さが恐怖に崩れていく",
        "a_open_n": "ゴブリンの生態は熟知していますわ……！　知っているのと、されるのでは大違いですの……！",
        "a_close_n": "くっ……。私の知識が、屈辱の明細を増やしていくだなんて……",
        "a_open_m": "また……。理論では割り切れても、身体は正直ですわ……震えが……",
        "a_close_m": "はぁ、はぁ……。ルルナは、無事かしら……。あの子だけでも……",
        "a_open_x": "……あ……。……もう、高慢を張る気力も……",
        "a_close_x": "…………。……知識なんて、何の慰めにも……",
        "b_open_n": "種付け……！　私の身体を苗床にして、群れを増やす算段ですわね……！　最低ですわ……！",
        "b_close_n": "熱が、奥に……！　計算通り、ですって……？　私が、計算材料に……",
        "b_open_m": "また種付け……。理論は分かっています。分かっているから、余計に怖いのですわ……",
        "b_close_m": "はぁ……。注がれましたわ……。お腹の重さが、理論を裏付けていく……",
        "b_open_x": "……どうせ……。……もう、抗う言葉も出ませんわ……",
        "b_close_x": "…………。……重い……。それだけは、確かですわ……",
        "cap_open": "囲まれましたわね……。逃走経路は三つ潰れた。……残りも、時間の問題ですわ……！",
        "cap_close": "連れて行く、ですわね……。ルルナには、伝えてちょうだい……私が、捕まったと……",
        "haru25": "お腹の奥に熱が……。魔力の残滓ではありませんわ。もっと生々しい、何かです……",
        "haru50": "半分……。観測するほど、現実が理論通りなのが腹立たしいですわ……",
        "haru75": "満ちるまで僅か……。理論が正しいことが、こんなに残酷だなんて……",
        "preg_open": "孕みましたわ……。私が、ゴブリンの子を。……理論通り、なのが一番悔しい……",
        "preg_close": "お腹の子は、計算外の存在ですわ……。震える手は、理論では止められません……",
        "birth_open": "あ、ああ……！　生まれますわ……！　理論なんて、痛みの前では……！",
        "birth_close": "誰か……。学院の塔の明かりが、遠いですわ……",
        "post_open": "出産後も解放はない……。周期は、もう次へ回っていますわ……",
        "post_close": "私の身体は、巣の理論を実証する材料にされていく……",
        "arrive": "",
    },
    "knight_veteran": {  # アーディス: 沈着なベテラン騎士
        "frag": "歴戦の鎧が泥にまみれ、沈着な顔に初めて焦りがにじむ",
        "a_open_n": "ゴブリンの手口は戦場で見てきた……。だが、女として囲まれるのは、別物だな……",
        "a_close_n": "くっ……。二十年の戦歴が、この部屋では何の意味も持たない……",
        "a_open_m": "またか……。戦術も経験も、ここでは通用しない。それが一番堪える……",
        "a_close_m": "はぁ……。若い騎士たちよ、無事に退いていろ……それだけが救いだ……",
        "a_open_x": "……また来たか……。……もう、声を上げるのも……",
        "a_close_x": "…………。……鎧の重さが、懐かしい……",
        "b_open_n": "種付け……。私を孕ませて、次世代の兵にする気か。……戦場より残酷なやり方だ……",
        "b_close_n": "奥に、熱が……。これが奴らの補給線か。身をもって知るとはな……",
        "b_open_m": "また種付けか……。身体の変化は、戦場の報告より正直だ……怖さもな……",
        "b_close_m": "はぁ……。注がれた……。お腹の重さが、現実を数えている……",
        "b_open_x": "……ああ……。……もう、抗う型も崩れた……",
        "b_close_x": "…………。……重い。それだけが残っている……",
        "cap_open": "囲まれたな……。退路は断たれた。……だが、まさか私が捕まるとは……",
        "cap_close": "連れて行け……。だが覚えておけ。騎士団は、必ず来る……はずだ……",
        "haru25": "お腹の奥に熱が残る……。老練の勘が、変化を告げている……",
        "haru50": "半分、か……。私の身体が、敵の巣の都合で変わっていく……",
        "haru75": "満ちるまで僅か……。歯を食いしばるしかないのが、口惜しい……",
        "preg_open": "孕んだか……。私が、ゴブリンの子を。二十年の戦歴の先が、これとはな……",
        "preg_close": "お腹の子は敵ではない……。分かっている。だが手の震えは、別だ……",
        "birth_open": "う、うう……！　生まれる……！　戦場の傷より、ずっと……！",
        "birth_close": "騎士団よ……。私はまだ、ここにいる……迎えを、待っている……",
        "post_open": "出産しても、解放はないか……。奴らの周期は、もう次へ進んでいる……",
        "post_close": "私の身体は、巣の戦力計算に組み込まれていく……",
        "arrive": "",
    },
    "spy": {  # メイファ: 飄々とした諜報員
        "frag": "軽装の革鎧が床に転がり、飄々とした笑みが初めて消える",
        "a_open_n": "情報としては知ってたけどね……。ゴブリンに捕まると、どうなるか。体験は、別物だよ……",
        "a_close_n": "くっ……。笑って誤魔化せないのは、久しぶりだな……",
        "a_open_m": "またかい……。報告する相手もいないのに、つい状況を数えちゃうよ……",
        "a_close_m": "はぁ……。仲間は、私が消えた理由に気づいたかな……",
        "a_open_x": "……あ……。……もう、飄々とする元気もないよ……",
        "a_close_x": "…………。……情報って、知るほど残酷だね……",
        "b_open_n": "種付けね……。私を孕ませて、群れの数を増やす。単純で、効果的で、最悪の作戦だよ……",
        "b_close_n": "熱が奥に残った……。これ、確実に孕ませに来てるね……怖いな……",
        "b_open_m": "また種付け……。身体の変化は、正直に報告されてくるよ……私の意思と関係なく……",
        "b_close_m": "はぁ……。注がれた分、お腹が重い……。現実は、報告書より重いね……",
        "b_open_x": "……ああ……。……もう、数えるのもやめたよ……",
        "b_close_x": "…………。……重い……。それだけは分かる……",
        "cap_open": "囲まれたか……。逃走経路は、全部塞がれてる。珍しく、私の負けだね……",
        "cap_close": "連れて行かれるのか……。仲間への伝言は、なし。バレたら、向こうが危ないからね……",
        "haru25": "お腹の奥が熱い……。身体からの報告は、いつも正確で残酷だね……",
        "haru50": "半分まで来たってさ……。私の身体、巣の計画通りに進んでる……",
        "haru75": "満ちるまで、あと少し……。知るのが仕事だったのに、今は知るのが一番辛いよ……",
        "preg_open": "孕んだよ……。私が、ゴブリンの子を。報告書には、書けない一行だね……",
        "preg_close": "お腹の子に罪はない……。分かってる。でも、この手は震えたままだよ……",
        "birth_open": "い、痛い……！　生まれる、生まれちゃう……！　ああっ……！",
        "birth_close": "仲間よ……。私はまだ、ここにいるよ……迎えは、まだかな……",
        "post_open": "生んでも解放なし、か……。次の周期が、もう始まってるね……",
        "post_close": "私の身体は、巣の作戦の一部に組み込まれていく……",
        "arrive": "",
    },
    "elf_ranger": {  # シルヴィ: 自然と精霊を愛するエルフ
        "frag": "緑のマントが泥にまみれ、長い耳が恐怖に小さく震える",
        "a_open_n": "森の言い伝えで知っています……。ゴブリンに捕まった娘の末路を。まさか、私がその一人になるなんて……",
        "a_close_n": "精霊たちよ……。声が、届きません……。森が、遠い……",
        "a_open_m": "また……。森の気配が、だんだん感じられなくなります……怖い……",
        "a_close_m": "はぁ……。精霊たちよ、せめて森だけは……お守りください……",
        "a_open_x": "……あ……。……もう、森の匂いも思い出せない……",
        "a_close_x": "…………。……土の匂いだけが、します……",
        "b_open_n": "種付け……。私を孕ませて、群れを増やす……。命を、巣の都合で使うなんて……",
        "b_close_n": "熱が、奥に……。私の身体が、変わっていく……森の子として、怖い……",
        "b_open_m": "また種付け……。お腹の変化は、季節の巡りより正直です……",
        "b_close_m": "はぁ……。注がれました……。重さが、現実を告げています……",
        "b_open_x": "……ああ……。……もう、祈る言葉も森へ届かない……",
        "b_close_x": "…………。……お腹が、重い……",
        "cap_open": "囲まれました……。森の抜け道は、全部塞がれている……。精霊たちよ、なぜ……",
        "cap_close": "連れて行かれるのですね……。森よ、皆を守って……私は、もう……",
        "haru25": "お腹の奥に、熱が宿りました……。精霊の囁きより、はっきりと分かります……",
        "haru50": "半分まで……。私の身体が、巣の季節に合わせられていく……",
        "haru75": "満ちるまで、あと少し……。森の巡りとは違う、残酷な巡りです……",
        "preg_open": "孕んでしまいました……。私が、ゴブリンの子を。森の言い伝えの通り、です……",
        "preg_close": "この子に罪はありません……。それでも、耳の震えは止まらないのです……",
        "birth_open": "あ、ああ……！　生まれます……！　精霊たちよ、お力を……！",
        "birth_close": "森よ……。私はまだ、ここにいます……迎えの風は、まだですか……",
        "post_open": "生んでも、森へは帰れませんでした……。次の巡りが、始まっています……",
        "post_close": "私は、巣の中で実を結ぶ木にされていく……",
        "arrive": "",
    },
    "princess_knight": {  # リーリア: 王国の姫騎士
        "frag": "姫騎士の鎧が床に転がり、気高い顔に恐怖が差す",
        "a_open_n": "ゴブリンの所業は、国の報告で知っています……！　知っているからこそ、震えが止まらない……！",
        "a_close_n": "くっ……。民の前では泣かなかった私が……ここでは、涙が止まらない……",
        "a_open_m": "また……。報告で読んだ行が、自分の現実になっていく……怖い……",
        "a_close_m": "はぁ、はぁ……。国の皆は、私が捕まったと知っているのでしょうか……",
        "a_open_x": "……あ……。……もう、気高さを保つ力も……",
        "a_close_x": "…………。……国よ……。私は、まだ……",
        "b_open_n": "種付け……！　私を孕ませて、群れを増やす……。国の脅威そのものじゃない……！",
        "b_close_n": "熱が、奥に……！　注がれた分だけ、現実が重くなる……！",
        "b_open_m": "また種付け……。身体の変化は、報告書より早く進みます……怖い……",
        "b_close_m": "はぁ……。お腹が重い……。これが、国の脅威の正体……",
        "b_open_x": "……ああ……。……もう、数も分からない……早く終わって……",
        "b_close_x": "…………。……重い……。それだけが、確かです……",
        "cap_open": "囲まれた……！？　私が、ゴブリンごときに……！　……いえ、知っています。捕まった娘がどうなるか……！",
        "cap_close": "連れて行くのですね……。国の皆、すみません……私は、捕まってしまいました……",
        "haru25": "お腹の奥に熱が残ります……。報告書の数字が、自分の身体で進んでいく……",
        "haru50": "半分まで……。私の身体が、国の脅威のために変わっていく……",
        "haru75": "満ちるまで、あと少し……。知る立場だった私が、今は知らされる側……",
        "preg_open": "孕んでしまいました……。私が、ゴブリンの子を。国の報告に載るのは、私の名前……",
        "preg_close": "この子は、国の脅威である前に一つの命……。分かっているのに、手が震えます……",
        "birth_open": "あ、ああ……！　生まれます……！　国の皆、見ないで……！",
        "birth_close": "国の皆よ……。私はまだ、ここにいます……どうか、忘れないで……",
        "post_open": "生んでも、帰国はありませんでした……。次の周期が始まっています……",
        "post_close": "私は、巣の母として数えられていく……国の報告の中で……",
        "arrive": "",
    },
})

# VOICE のキーを実データのキャラクターIDへ対応付け
_REMAP = {"cleric": "adventurer_apprentice", "knight": "swordswoman",
          "sister_adult": "sister", "mage_elite": "mage",
          "knight_veteran": "knight", "spy": "maid",
          "elf_ranger": "thief", "princess_knight": "princess"}
for _old, _new in _REMAP.items():
    VOICE[_new] = VOICE.pop(_old)

# 遭遇イベント (戦闘前) のヒロインのセリフ
ENC_LINE = {
    "mage_apprentice": "囲まれた……！？　ま、待って……あたし一人だよ……？　本で読んだやつだ、これ……！",
    "town_girl_01": "……囲まれましたね。計算では、逃げ切れる確率は……考えたく、ありません……",
    "adventurer_apprentice": "ゴブリン……！　皆さん、私の後ろへ……！　ああ、手が震えます……",
    "swordswoman": "囲んだつもりか……！　だが、捕まった娘の末路は知っている。だからこそ、引けない……！",
    "sister": "皆さん、下がっていてください……。ああ、でも足が……震えていますね、私……",
    "mage": "包囲されましたわ……。逃走経路は……全部、塞がれていますの……！",
    "knight": "囲まれたか……。歴戦の私でも、背筋が凍るな。捕まった娘の話は、聞いている……",
    "maid": "あらら、囲まれちゃった……。冗談を言う余裕もないね、これは……",
    "thief": "森の抜け道まで塞ぐなんて……。精霊たちよ、どうかお守りを……",
    "princess": "私を囲むとは……！　ですが、捕まった娘の運命は知っています。だから、怯えはしません……震えは、別です……",
}

# ---------------------------------------------------------------- narration
ROOM_NARR = {
    ("a", "n"): [
        "巣穴の奥の部屋。{name}は壁際に追い詰められ、{frag}。複数のゴブリンが、急がずに距離を詰める。何をされるかは知っていた。その通りに手が伸び、逃げ場のない身体が押さえつけられる。時間をかけて、ゆっくりと。やがて奥で熱が弾け、白い種が注がれた。",
        "ゴブリンたちは慌てない。{name}の抵抗が弱るのを、群れで囲んで待っていた。やがて手足が押さえられ、{frag}。知っていた通りのことが、順番に起きていく。長い時間の果てに、奥へ熱い種が放たれた。",
        "逃げ道はない。{name}は複数の手に捕まり、{frag}。ゴブリンは性欲のままに女を求めるケダモノだ。その知識が、恐怖を確かなものにした。じわりと追い詰められた果てに、種が奥へ注ぎ込まれた。",
    ],
    ("a", "m"): [
        "何度目かの夜。{name}は部屋の隅で震えることしかできない。{frag}。ゴブリンたちは慣れた様子で群がり、時間をかけて身体を求めていく。抵抗の弱った奥へ、やがて熱い種が放たれた。",
        "絶望が日常になっていく。{name}の抵抗は前より弱く、{frag}。複数のゴブリンが代わる代わる求め、長い行為の果てに、奥で熱が弾けた。種は確かに注がれた。",
        "ゴブリンたちは急がない。{name}の心が折れていくのを、群れは本能で知っていた。{frag}。ゆっくりと、しかし確実に。最後に奥へ種が注がれ、行為は終わった。",
    ],
    ("a", "x"): [
        "絶望の果ての部屋。{name}は声もなく、されるがままに揺れている。{frag}。ゴブリンたちは時間をかけて求め続け、やがて奥へ種を放った。静かな部屋に、重い沈黙だけが残った。",
        "もう抵抗はない。{name}の瞳は虚ろで、{frag}。群れは本能のままに身体を求め、長い時間の果てに種を注いだ。終わっても、{name}はしばらく動けなかった。",
        "慣らされた身体は、もう悲鳴すら上げない。{name}は壁にもたれ、{frag}。ゴブリンたちは満ちるまで求め、奥で熱を弾けさせた。種付けだけが、確かに進んでいく。",
    ],
    ("b", "n"): [
        "種付けのための行為だった。{name}は複数のゴブリンに押さえられ、{frag}。逃げても無駄だと、知識が告げていた。群れは容赦なく奥を狙い、最深部で熱い種を大量に放った。孕ませるためだけの、徹底した種付けだった。",
        "{name}の抵抗は、群れの力の前では意味を持たなかった。{frag}。ゴブリンたちは繁殖のためだけに動き、代わる代わる奥へ迫る。最後に一番深いところで種が弾け、たっぷりと注ぎ込まれた。",
        "目的は一つ、孕ませること。{name}は押さえつけられ、{frag}。ゴブリンは性欲のままに種を運ぶケダモノだ。その本能が、最深部で熱を放った。お腹の奥に、重い熱が残った。",
    ],
    ("b", "m"): [
        "種付けは回を重ねても容赦がない。{name}は押さえられ、{frag}。群れは孕ませるためだけに動き続け、最深部で種を放った。お腹の奥に、また重い熱が積もっていく。",
        "もう何度目か分からない。{name}の抵抗は弱く、{frag}。ゴブリンたちは本能のままに奥を狙い、深いところで熱を弾けさせた。種は確かに、孕ませるために注がれた。",
        "群れの目的は増えること。{name}はそのための身体にされていく。{frag}。力任せの種付けの果てに、最深部へ大量の種が放たれた。",
    ],
    ("b", "x"): [
        "声もない部屋で、種付けだけが淡々と進む。{name}はされるがままに、{frag}。群れは本能のままに最深部へ種を放ち、孕ませるための熱を残した。",
        "抵抗のない身体に、群れは容赦なく種を運ぶ。{name}は虚ろな瞳で天井を見つめ、{frag}。最深部で熱が弾け、お腹の奥が重くなった。",
        "絶望の果てでも、種付けは止まらない。{name}は静かに揺られ、{frag}。ゴブリンたちは満ちるまで種を注ぎ、やがて離れていった。",
    ],
}
ROOM_AFTER = {
    "n": ["終わった後も、{name}の震えは止まらなかった。恐怖は、身体に残り続けた。巣穴の外の世界が、少しだけ遠くなった気がした。",
          "行為が終わっても、{name}はしばらく動けなかった。知っていたはずの現実が、身体に刻まれた。助けは、まだ来なかった。"],
    "m": ["終わった後、{name}は壁にもたれて座り込んだ。絶望は、また少し深くなった。日常だった日々が、思い出せなくなりつつあった。",
          "静けさが戻っても、{name}の涙は止まらなかった。次があることを、知っていたからだ。その繰り返しが、この巣の日常だった。"],
    "x": ["終わった後も、{name}は虚ろな瞳のまま動かなかった。部屋の静けさだけが残った。外の世界の音は、もう届かなかった。",
          "やがてゴブリンたちは離れた。{name}の身体には、種付けの重さだけが残った。それだけが、確かな現実だった。"],
}
CAP_NARR = [
    "囲まれ、押さえられ、逃げ道は消えた。{name}はその場で群れに捕まり、知っていた通りの目に遭った。最中、奥で熱が弾け、最初の種が注がれた。抵抗は、もう届かなかった。こうして{name}は、巣穴へ連れていかれた。",
    "群れは一斉に襲いかかった。{name}の悲鳴は巣穴に吸い込まれ、身体は押さえつけられる。やがて奥へ熱い種が放たれた。捕獲は、ここに完了した。{name}の日常は、この日終わった。",
    "逃げ切れなかった。{name}は複数の手に捕まり、{frag}。群れは本能のままに求め、最深部で種を放った。最初の絶望が、身体に刻まれた。巣穴での日々が、ここから始まった。",
]
HARU_NARR = {
    25: "孕値が四分の一に達した。{name}のお腹の奥で、変化が静かに進んでいる。本人も、それに気づき始めていた。気づかないふりは、もう長くは続かない。",
    50: "孕値は半分を超えた。{name}の身体は、巣の都合に合わせて変わり続けている。逃げ場のない現実が、また一歩近づいた。本人の意思は、そこにはなかった。",
    75: "孕値は満ちる寸前まで来た。{name}のお腹の奥では、妊娠への変化が確実に進んでいる。残された時間は、もう少ない。恐怖だけが、確かに満ちていく。",
}
PREG_NARR = [
    "診断の結果は明白だった。{name}は孕んだ。お腹の中で、ゴブリンの子が育ち始めている。巣の周期は、次の段階へ進んだ。本人の恐怖とは関係なく、時間は進んでいく。",
    "{name}の孕値が満ち、妊娠が確定した。お腹はこれから大きくなる。群れにとっては戦力の芽、本人にとっては逃げ場のない現実だった。出産の日まで、巣穴で過ごすことになる。",
    "孕値100。{name}はゴブリンの子を宿した。出産の時まで、巣穴で静かに過ごすことになる。その静けさは、安らぎではなかった。",
]
BIRTH_NARR = [
    "陣痛は容赦なく押し寄せた。{name}は産室で痛みに耐え、やがて産声が巣穴に響いた。新しい命が、群れに加わった。本人の疲労と恐怖の中で、出産は終わった。",
    "出産の時が来た。{name}の悲鳴の果てに、ゴブリンの子が生まれた。生まれた子は、群れの戦力として育てられていく。母となった現実だけが、重く残った。",
    "長い陣痛の果てに、産声が上がった。{name}は息も絶え絶えに、その声を聞いていた。巣の数は、また増えた。喜びのない出産だった。",
]
POST_NARR = [
    "出産は終わった。だが、巣穴の日々に終わりはない。{name}の身体が回復すれば、次の周期が始まる。それが、この巣の仕組みだった。本人も、それを理解していた。",
    "{name}は回復期間に入った。静かな日々も、解放ではない。やがてまた呼ばれることを、本人も知っていた。静けさの中で、恐怖だけが薄れなかった。",
    "生まれた子は群れに加わり、{name}は部屋へ戻された。出産は区切りではなく、周期の一部にすぎなかった。次も、その次も、同じことが繰り返される。",
]
ENC_NARR_1 = [
    "人気のない道。{name}は足を止めた。前方の闇が、不自然に蠢いていた。人語を持たない存在が、静かに距離を詰めてくる。",
    "帰り道の途中だった。{name}の周囲で、気配が一斉に立ち上がった。囲まれている。それに気づくのが、少し遅かった。",
    "静かな場所だった。だからこそ、{name}は油断した。闇の中から、複数の影が音もなく現れた。",
]
ENC_NARR_2 = [
    "言葉は一切ない。その沈黙が、何をしに来たかを物語っていた。戦闘開始。{name}が負ければ、待っているのは巣穴だった。",
    "逃げ道は塞がれた。{name}に残されたのは、戦うことだけだった。負けの代償は、巣穴での日々。それは誰もが知っていた。",
    "影たちは一斉に距離を詰めた。戦いは始まった。{name}がここで倒れれば、二度と日常には戻れない。",
]
DISPATCH_NARR = [
    "{name}は探索から戻った。外の情報は得られたが、恐怖から解放されることはなかった。巣穴に戻ることだけが、許された帰路だった。",
    "探索は終わった。{name}が持ち帰った情報で、群れは次の獲物を知る。戻る場所は、巣穴しかなかった。",
]

INTRO_NODES = [
    ("システム", "山の奥の巣穴。そこに群れるゴブリンは、人語を持たないケダモノだ。性欲のままに女を襲い、捕らえ、孕ませて数を増やす。その習性は、誰もが知っていた。"),
    ("ゴブリン", "ぐるるる……げぎゃっ、げぎゃっ！"),
    ("システム", "捕らえた女は巣穴に連れ込まれ、絶望の中で子を産まされる。産まれた子は群れの戦力になる。だから巣は、女を狙い続ける。"),
    ("システム", "今はまだ最弱の群れ。だが、数を増やし、やがて王城を落とす。それが、この巣穴の物語だ。"),
]
ENDING_NODES = {
    "event_ending": [
        ("リーリア", "国は……守られたのですね……。私は、まだここに……。ああ、もう、声が……"),
        ("システム", "王城は落ち、姫騎士リーリアは巣穴に囚われた。国の脅威は去ったが、巣穴での日々は終わらない。"),
        ("システム", "制覇エンディング。巣穴の物語は、静かに幕を閉じた。"),
    ],
    "event_ending_all_hara_max": [
        ("システム", "捕らえた女全員が、ゴブリンの子を孕んだ。巣穴の周期は、完全に回り切った。"),
        ("ゴブリン", "げぎゃっ、げぎゃっ！　ぐおお……！"),
        ("システム", "全孕値最大エンディング。群れは増え続け、闇はさらに広がっていく。"),
    ],
    "event_ending_domination": [
        ("システム", "地域一帯は、巣穴の支配下に入った。女たちは恐怖の中で暮らし、群れは静かに増え続ける。"),
        ("システム", "支配エンディング。恐怖の循環の上に、巣の秩序が築かれた。"),
        ("システム", "だが、その秩序の内側で、女たちの絶望は今も続いている。"),
    ],
    "event_ending_prosperity": [
        ("システム", "巣穴の勢力は膨らみ続け、子らの数だけ闇は広がった。繁栄と呼ばれるものの正体は、恐怖の循環だった。"),
        ("システム", "女たちは恐怖の中で子を産み、巣穴は静かに栄えていく。その繁栄の上に、人間の平穏はなかった。"),
        ("システム", "繁栄エンディング。だが、巣穴の物語はまだ続いていく。"),
    ],
    "event_ending_defeat": [
        ("システム", "ゴブリン勢力はゼロになった。巣穴は静まり返り、群れの物語はここで終わる。"),
        ("システム", "敗北エンディング。闇は去った。だが、女たちの恐怖の記憶は消えない。"),
        ("システム", "物語は終わった。巣穴に、音はない。"),
    ],
}


def make_node(template, node_id, speaker, text, cg=None, img=None, flash=False):
    node = copy.deepcopy(template) if template else {}
    node["id"] = node_id
    node["speaker"] = speaker
    node["text"] = text
    if cg is not None:
        node["eventCgId"] = cg
    if img is not None:
        node["speakerImageId"] = img
    if flash:
        node["whiteFlash"] = True
    else:
        node.pop("whiteFlash", None)
    return node


def pick(seq, key):
    return seq[sum(key.encode("utf-8")) % len(seq)]


def main():
    data = json.loads(DATA_PATH.read_text(encoding="utf-8"))
    old_events = {e["id"]: e for e in data["events"]}
    chars = {c["id"]: c for c in data["characters"]}
    order = [c["id"] for c in data["characters"]]

    def tpl(eid, idx=0):
        nodes = old_events[eid]["nodes"]
        return nodes[min(idx, len(nodes) - 1)]

    def dominant_img(eid):
        imgs = [n.get("speakerImageId", "") for n in old_events[eid]["nodes"]]
        return max(set(imgs), key=imgs.count) if imgs else ""

    new_events = {}

    # ---------------------------------------------------------- room events
    for ci, cid in enumerate(order):
        char = chars[cid]
        name = char["displayName"]
        v = VOICE[cid]
        captured_img = char["presentation"]["capturedImageId"]
        for ai, action in enumerate(ACTIONS):
            for vi, (variant, stage_label, deltas) in enumerate(action["variants"]):
                slug = SLUG[variant]
                eid = f"room_{cid}_{action['id']}_{slug}"
                stage_key = {"default": "n", "zeMid": "m", "zeMax": "x"}[variant]
                prefix = "a" if action["id"] == "action_a" else "b"
                open_line = v[f"{prefix}_open_{stage_key}"]
                close_line = v[f"{prefix}_close_{stage_key}"]
                narr = pick(ROOM_NARR[(prefix, stage_key)], eid).format(name=name, frag=v["frag"])
                narr += pick(ROOM_AFTER[stage_key], eid + "_after").format(name=name)
                cry = pick(CRIES, eid)
                pattern = (ci + ai + vi) % 3
                base_tpl = old_events[f"room_{cid}_action_a_default"]["nodes"][0]
                # CG割当は旧イベント (同一ID) のものをそのまま引き継ぐ:
                # 襲撃CG (default/zemax)、絶望値最大CG (ze_max) が維持される。
                cg = dominant_img(eid)
                if pattern == 0:
                    spec = [(name, open_line, False), ("システム", narr, True), (name, close_line, False)]
                elif pattern == 1:
                    spec = [("ゴブリン", cry, False), ("システム", narr, True), (name, close_line, False)]
                else:
                    spec = [(name, open_line, False), ("システム", narr, True), ("ゴブリン", cry, False)]
                nodes = []
                for ni, (sp, tx, fl) in enumerate(spec):
                    img = "goblin_warrior" if sp == "ゴブリン" else ("" if sp == "システム" else captured_img)
                    nodes.append(make_node(base_tpl, f"node_{ni+1:02d}", sp, tx, cg=cg, img=img, flash=fl))
                ev = {
                    "id": eid,
                    "displayName": f"{name}・{action['displayName']}・{stage_label}",
                    "type": "character_event",
                    "characterId": cid,
                    "condition": {"type": "character_captured", "id": cid},
                    "effects": {"conditionDeltas": dict(deltas)},
                    "nodes": nodes,
                }
                if variant == "zeMax":
                    old_zemax = old_events[f"room_{cid}_action_a_ze_max"]
                    ev["priority"] = old_zemax.get("priority", 30)
                    ev["condition"] = copy.deepcopy(old_zemax.get("condition", ev["condition"]))
                new_events[eid] = ev

    # ---------------------------------------------------------- story events
    def rebuild(eid, spec):
        """spec: list of (speaker, text, flash). 画像は旧イベントのものを位置で継承。"""
        old = old_events[eid]
        ev = copy.deepcopy(old)
        deltas = ev.get("effects", {}).get("conditionDeltas")
        if isinstance(deltas, dict):
            deltas.pop("kai", None)
        nodes = []
        for ni, (sp, tx, fl) in enumerate(spec):
            t = tpl(eid, ni)
            img = t.get("speakerImageId", "")
            if sp == "ゴブリン":
                img = "goblin_warrior"
            nodes.append(make_node(t, f"node_{ni+1:02d}", sp, tx, img=img, flash=fl))
        ev["nodes"] = nodes
        new_events[eid] = ev

    for cid in order:
        char = chars[cid]
        name = char["displayName"]
        v = VOICE[cid]
        # capture
        eid = f"capture_{cid}"
        narr = pick(CAP_NARR, eid).format(name=name, frag=v["frag"])
        rebuild(eid, [(name, v["cap_open"], False), ("ゴブリン", pick(CRIES, eid), False),
                      ("システム", narr, True), (name, v["cap_close"], False)])
        # haru stages
        for th in (25, 50, 75):
            eid = f"haru_{cid}_{th}"
            rebuild(eid, [(name, v[f"haru{th}"], False),
                          ("システム", HARU_NARR[th].format(name=name), False)])
        # pregnancy
        eid = f"pregnancy_{cid}"
        rebuild(eid, [(name, v["preg_open"], False),
                      ("システム", pick(PREG_NARR, eid).format(name=name), False),
                      (name, v["preg_close"], False)])
        # birth (hara_max)
        eid = f"hara_max_{cid}"
        rebuild(eid, [(name, v["birth_open"], False),
                      ("システム", pick(BIRTH_NARR, eid).format(name=name), False),
                      (name, v["birth_close"], False)])
        # postbirth
        eid = f"postbirth_{cid}"
        rebuild(eid, [(name, v["post_open"], False),
                      ("システム", pick(POST_NARR, eid).format(name=name), False),
                      (name, v["post_close"], False)])

    # encounters
    for eid in [i for i in old_events if i.startswith("v4_encounter_")]:
        cid = old_events[eid].get("characterId") or eid.replace("v4_encounter_", "")
        name = chars[cid]["displayName"]
        rebuild(eid, [("システム", pick(ENC_NARR_1, eid).format(name=name), False),
                      (name, ENC_LINE[cid], False),
                      ("ゴブリン", pick(CRIES, eid), False),
                      ("システム", pick(ENC_NARR_2, eid).format(name=name), False)])
    # dispatch arrivals
    for eid in [i for i in old_events if i.startswith("event_dispatch_arrival_")]:
        cid = old_events[eid].get("characterId", "")
        name = chars[cid]["displayName"]
        rebuild(eid, [(name, VOICE[cid]["arrive"], False),
                      ("システム", pick(DISPATCH_NARR, eid).format(name=name), False)])
    # intro / endings
    rebuild("event_intro", [(sp, tx, False) for sp, tx in INTRO_NODES])
    for eid, spec in ENDING_NODES.items():
        rebuild(eid, [(sp, tx, False) for sp, tx in spec])

    # ---------------------------------------------------------- characters
    for cid in order:
        char = chars[cid]
        char["conditionStats"] = {k: val for k, val in char["conditionStats"].items() if k != "kai"}
        actions = []
        for action in ACTIONS:
            entry = {"id": action["id"], "displayName": action["displayName"]}
            for variant, _label, deltas in action["variants"]:
                entry[variant] = {"eventId": f"room_{cid}_{action['id']}_{SLUG[variant]}",
                                  "conditionDeltas": dict(deltas)}
            actions.append(entry)
        char["characterActions"] = actions
        keep = [f"room_{cid}_action_a_default", f"room_{cid}_action_a_zemax", f"room_{cid}_action_a_ze_max",
                f"room_{cid}_action_b_default", f"room_{cid}_action_b_zemax", f"room_{cid}_action_b_ze_max",
                f"hara_max_{cid}", f"capture_{cid}", f"haru_{cid}_25", f"haru_{cid}_50", f"haru_{cid}_75",
                f"pregnancy_{cid}", f"postbirth_{cid}"]
        extra = [i for i in char.get("storyEventIds", []) if i in new_events]
        char["eventIds"] = keep + [i for i in extra if i not in keep]

    data["events"] = [new_events[e["id"]] for e in data["events"] if e["id"] in new_events]
    assert len(data["events"]) == len(new_events) == 187, (len(data["events"]), len(new_events))

    # ---------------------------------------------------------- kai_max CG assets: unassign + rename
    for asset in data["assets"]:
        if asset["id"].startswith("cg_kai_max_"):
            cid = asset["id"][len("cg_kai_max_"):]
            asset["id"] = f"cg_unused_{cid}"
            label = f"{chars[cid]['displayName']}・旧CG（未使用）"
            asset["displayName"] = label
            asset["alt"] = label

    # ---------------------------------------------------------- eventScenes regen
    sys.path.insert(0, str(ROOT / "admin"))
    from server import scene_from_event
    ev_by_id = {e["id"]: e for e in data["events"]}
    for char in data["characters"]:
        scenes = []
        for sc in char.get("eventScenes", []):
            if sc["eventId"] in ev_by_id:
                adapted = scene_from_event(ev_by_id[sc["eventId"]])
                sc["displayName"] = adapted["displayName"]
                sc["eventImageId"] = adapted["eventImageId"]
                sc["lines"] = adapted["lines"]
                scenes.append(sc)
        char["eventScenes"] = scenes

    DATA_PATH.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    # ---------------------------------------------------------- validation
    problems = []
    blob = json.dumps(data, ensure_ascii=False)
    if "快楽" in blob:
        problems.append("快楽 remains in data")
    if '"kai":' in blob or "kaiMax" in blob or "kaiMid" in blob or "_kaimax" in blob:
        problems.append("kai key/id remains in data")
    kai_paths = [a["path"] for a in data["assets"] if "kai_max" in a.get("path", "")]
    print(f"note: {len(kai_paths)} unused CG files keep legacy file names on disk (files preserved by design)")
    texts = []
    total_chars = 0
    for e in data["events"]:
        total_chars += sum(len(n["text"]) for n in e["nodes"])
        for n in e["nodes"]:
            texts.append(n["text"])
            if n.get("speaker") == "ゴブリン王":
                problems.append(f"goblin king speaker: {e['id']}")
    seen = set()
    for t in texts:
        if len(t) > 15:
            if t in seen:
                problems.append(f"duplicate text: {t[:40]}")
            seen.add(t)
    for bad in ["ゴブリン王", "王様", "王さま", "ゴブリンさん", "従います", "降参", "ご主人", "主人様", "お仕え", "許して", "産みます", "言葉で屈服", "得体の知れない", "何をされるか分からない", "正体不明"]:
        n = blob.count(bad)
        if n:
            problems.append(f"forbidden '{bad}' x{n}")
    stripped = re.sub(r"王国|王城|王女|王族|王冠|王宮|王都", "", blob)
    if stripped.count("王"):
        problems.append(f"king-kanji remains x{stripped.count('王')}")
    flashes = sum(1 for e in data["events"] for n in e["nodes"] if n.get("whiteFlash"))
    if flashes != 91:
        problems.append(f"whiteFlash count {flashes} != 91")
    # admin roundtrip
    from server import normalize_character_schema
    rt = normalize_character_schema(copy.deepcopy(data))
    rt_by_id = {e["id"]: e for e in rt["events"]}
    for e in data["events"]:
        if rt_by_id[e["id"]].get("nodes") != e.get("nodes"):
            problems.append(f"admin normalize alters nodes: {e['id']}")
    print(f"events: {len(data['events'])}  total chars: {total_chars}  avg/event: {total_chars/len(data['events']):.0f}  flashes: {flashes}")
    if problems:
        print("PROBLEMS:")
        for p in problems[:30]:
            print(" -", p)
        sys.exit(1)
    print("OK")


if __name__ == "__main__":
    main()
