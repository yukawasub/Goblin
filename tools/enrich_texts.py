# -*- coding: utf-8 -*-
"""
イベントテキスト充実化 (2026-12-30):
- rewrite_texts.py のバンクとトーンルールを継承し、全イベントを増量・深化する。
  - 部屋系 (195件): 1ノード → 4ノード (導入/展開/クライマックス/余韻) に分割し、
    各拍に新規バンク (APPROACH/DEEPEN/AFTER/ROOM_TAIL) を追加。
  - 捕獲 (13件): 4ノード → 6ノード (包囲の接近 + 抵抗の声を追加、クライマックスを3部構成に)。
  - 孕値段階 (39件): +1ノード (身体変化の地の文)。妊娠/出産後 (各13件): +1ノード。
  - 出産 (13件): 4ノード → 6ノード (陣痛の進行 + 余韻)。
  - 遭遇 (10件): +1ノード (導入の地の文)。派遣帰還 (2件): +1ノード。
  - エンディング (5件): +1ノード (締めの地の文)。導入: +1ノード。
- トーン厳守: ゴブリン側の「王」なし / 人語なし / 言葉での屈服なし (禁止語チェック継続)。
- 前提 (2026-12-30 見直し): ゴブリンは「性欲のままに女を犯すケダモノ」として認知され、
  何をされるか分かっていることが恐怖の核。襲撃は複数体 (取り囲む/押さえる/代わる代わる)。
- whiteFlash は部屋系=クライマックスノード、捕獲=クライマックスノードに維持し総数 208 を保つ。
- 重複本文ゼロを機械検証する。
使い方: python3 tools/enrich_texts.py
"""
import json, re, sys, copy
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from rewrite_texts import (
    CHARS, SETTING, PRESENCE, OPEN, MID, CLIMAX, CLOSE,
    CAP_N0A, CAP_N0B, CAP_N2A, CAP_N2B, HARU, PREG, POST, BIRTH_N0, BIRTH_N2,
    ENC_N1, ENC_N2, TAIL, INTRO_NODES, ENDINGS, HER_BANK,
    STAGE_LABEL, TYPE_OF_ACTION, TYPE_LABEL,
    rng_for, pick, uniq_cat, stage_of,
)

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "content" / "game_data.json"

# ---------------------------------------------------------------- new banks
SETTING_X = [
 "巣穴の奥、獣の匂いと土の匂いが混ざる部屋。{name}の居場所は、壁際の藁の上だけだった。",
 "頭上に土の天井が低く迫る小部屋。外の光は、ここには届かなかった。",
 "巣穴の一角、岩と土で囲まれた窪み。{name}はそこで、夜の訪れを待つしかなかった。",
 "湿った土壁に囲まれた部屋。巣穴の奥から、時折低い唸りが伝わってきた。",
]
PRESENCE_X = [
 "影たちは、{name}の様子を窺うように長く佇んでいた。その視線が何を求めているかは、分かっていた。だからこそ、恐ろしかった。",
 "闇の中で、幾つもの爪が土を引っ掻く音がした。いつ襲い来るのか、その瞬間だけが{name}には分からなかった。",
 "大きな影が幾つも、部屋の入り口を塞ぐように立っていた。逃げ道は、その時点で消えていた。",
 "影たちの呼吸は荒くもなく、静かでもなかった。ただ規則正しく重なり合い、{name}の恐怖を数えるように続いていた。",
]
APPROACH = [
 "足音は一つではなかった。幾つもの重い音が、ゆっくりと、しかし確実に近づいてきた。土を踏む音が、{name}の鼓動と重なっていく。",
 "影たちは音もなく距離を詰めた。気づいた時には、もう周囲に息遣いが聞こえるほど近くにいた。",
 "部屋の空気が、一段重くなった。闇の奥の幾つもの気配が、{name}の方へ傾いでくる。",
 "爪が土壁を引っ掻く音が止んだ。その静けさが、{name}には何より恐ろしかった。",
 "逃げる場所など、最初からなかった。影たちはそれを知った上で、ゆっくりと近づいてくるのだった。",
 "低い呼吸音が、あちこちから少しずつ大きくなっていく。{name}は壁に背を押しつけ、目を逸らすことさえできなかった。",
]
DEEPEN = {
 "force": [
  "押さえ込まれた手首が、土の上で藁を掴んだ。逃げるための力は、もう残っていなかった。",
  "{name}の悲鳴は、巣穴の土壁に吸い込まれて消えた。外の世界に、届くはずもなかった。",
  "身体を揺らされるたび、{trait}が無力に跳ねた。抵抗の形だけが残り、意味は失われていた。",
  "涙が頬を伝っても、影たちの動きは一切変わらなかった。感情のない暴力が、相手を代えてただ続いていく。",
  "息は浅く、途切れがちになった。{name}は天井の闇を見つめ、時が過ぎるのを待つしかなかった。",
 ],
 "pleasure": [
  "逃げようとするたび、身体が先に反応してしまう。その裏切りが、{name}の顔から血の気を奪った。",
  "影たちの手は、{name}の反応の変化を正確に拾っていた。何をされるか分かっている分だけ、その正確さが恐ろしかった。",
  "唇を噛んで声を殺しても、身体の震えは止まらなかった。熱は、意志の届かない場所で育っていく。",
  "恐怖で冷えていたはずの肌が、触れられる場所から熱を持っていく。{name}は自分の身体に怯えた。",
  "繰り返される責めに、息の仕方まで変わっていった。怖い、と頭で繰り返すほど、身体は逆を向いた。",
 ],
 "hara": [
  "{name}は下腹部を庇うように身をよじった。その仕草さえ、影には何の意味も持たなかった。",
  "孕値の刻みは、身体の奥で静かに進んでいく。{name}は、その変化の気配に震えた。",
  "逃げ場のない部屋で、{name}の運命は一夜ごとに形を変えていく。恐怖は、腹の奥の熱と共にあった。",
  "影たちの執着は、{name}の身体の中心に向けられていた。目的の冷たさが、行為の熱と裏腹に際立った。",
  "何度目かの夜だった。{name}の身体は、巣穴の理に沿って変えられていく途中だった。",
 ],
}
AFTER = {
 "default": [
  "影が去ったあとも、長い間、{name}は動けなかった。次の夜が来ることだけが、確かだった。",
  "{name}は震える手で乱れた衣服を整えた。その手つきさえ、恐怖に震えていた。",
  "巣穴の夜は、まだ終わらない。{name}は壁際で膝を抱え、闇の音に耳を澄まし続けた。",
  "残された静けさの中で、{name}は小さく嗚咽を漏らした。誰に聞かせるでもない、恐怖の音だった。",
 ],
 "zeMid": [
  "助けを待つ心が、また少し削れた。{name}はそれでも、遠い故郷の景色を思い浮かべようとした。",
  "{name}の目から、少しずつ光が失われていく。恐怖だけが、色褪せずに残っていた。",
  "夜が明けても、巣穴に朝は来ない。{name}は闇の中で、時間の感覚を失っていった。",
  "希望は、待つたびに小さくなった。それでも恐怖は、待つたびに新しくなった。",
 ],
 "kaiMid": [
  "{name}は熱の残る身体を抱きしめ、自分のものではないような感覚に震えた。",
  "身体が覚えた反応は、眠る時でさえ{name}を裏切った。夢の中でも、熱は追いかけてきた。",
  "{name}は指先の震えを見つめた。恐怖の震えと、別の震えの区別が、もう付かなかった。",
  "怖い、という言葉だけが心の形を保っていた。身体はもう、その言葉に付いてこなかった。",
 ],
 "zeMax": [
  "やがて、{name}の目が何かを映すことはなくなった。呼吸だけが、かろうじて続いていた。",
  "巣穴の闇は、{name}の心の形まで変えてしまった。残ったのは、恐怖の抜け殻だった。",
  "声を出すことさえ、もう遠い昔のことに思えた。{name}はただ、闇の中で小さく震えていた。",
  "終わりのない夜の中で、{name}の感情は静かに摩耗しきっていた。",
 ],
 "kaiMax": [
  "身体が覚えた快楽は、{name}の恐怖を追い越してしまった。その事実が、何より残酷だった。",
  "{name}は自分の身体が、もう自分の意志では止められないことを知っていた。恐怖は、その事実に向けられていた。",
  "熱の引いた身体が、なお微かに震えていた。{name}は目を閉じ、自分の身体から逃げようとした。",
  "心は拒み続けているのに、身体だけが巣穴の夜に変えられていた。その乖離が、{name}を静かに壊していった。",
 ],
}
ROOM_TAIL = {
 "default": ["巣穴の夜は、まだ続いていく。","恐怖は、部屋の空気に染み付いていた。","次の足音が、いつ聞こえるか分からなかった。","闇は、{name}を静かに見守り続けていた。"],
 "zeMid": ["希望は、また少し遠くなった。","{name}の夜は、長くなっていくばかりだった。","絶望は、静かに底へ沈んでいった。","それでも、朝は来なかった。"],
 "kaiMid": ["身体の熱は、なかなか引かなかった。","{name}は、自分の身体が恐ろしかった。","震えは、しばらく止まらなかった。","心と身体の距離は、開いていくばかりだった。"],
 "zeMax": ["静けさだけが、部屋に残った。","{name}は、もう何も言わなかった。","闇が、{name}を包んでいた。","呼吸の音だけが、かすかに聞こえた。"],
 "kaiMax": ["余韻は、長く身体に残った。","{name}の震えは、止まらなかった。","熱は、恐怖と共に残り続けた。","身体は、もう元には戻らなかった。"],
}
CAP_APPROACH = [
 "影は一斉に動いた、というわけではなかった。一つ、また一つと、{name}の周囲の逃げ道が静かに塞がれていった。",
 "振り返った先にも、影がいた。{name}は荷物を落とし、後ずさることしかできなかった。",
 "足音は一つではなかった。{name}を取り囲む輪は、ゆっくりと、しかし確実に狭まっていった。",
 "逃げる方向を変えるたび、先回りするように影が立っていた。{name}の呼吸は、次第に浅くなっていった。",
 "影たちは言葉なく、ただ立ち位置を詰めてきた。その統率の取れた沈黙が、{name}の恐怖を底なしにした。",
]
PEAK = [
 "熱が引くまでの間、{name}の身体は小刻みに震え続けていた。",
 "{name}は荒く息を吐き、内側に残った熱の感覚に怯えた。",
 "行為の頂点が過ぎても、{name}の恐怖は頂点のままだった。",
 "内側に広がる熱の感覚が、{name}から言葉を奪った。",
 "終わりの瞬間、{name}の視界は恐怖で白く弾けた。",
]
CAP_RESIST_TAIL = [
 "その声も、影には届かなかった。",
 "言葉は、闇に吸い込まれて消えた。",
 "叫んでも、影の動きは変わらなかった。",
 "その抵抗も、長くは続かなかった。",
]
CAP_N2C = [
 "終わった時、{name}はその場に崩れ落ちた。日常だった世界は、もう二度と戻らなかった。",
 "{name}は震える手で地面を掴んだ。何をされたのか、頭ではまだ受け止めきれていなかった。",
 "影たちは、役目を終えた獲物を巣穴へ運ぶ支度を始めた。{name}の抵抗は、もう形だけだった。",
 "恐怖と屈辱の中で、{name}は自分の運命が変わったことを、本能で理解していた。",
]
HARU_DEEP = {
 "25": [
  "変化は、まだ目に見えるものではなかった。それでも{name}の身体は、あの夜の熱を確かに覚えていた。",
  "巣穴の食事は粗末だったが、影たちは{name}の腹の様子だけは欠かさず見に来た。その執着が、変化の意味を物語っていた。",
  "眠りの浅い夜が続いた。{name}は腹に手を当て、まだ信じたくないという思いと戦っていた。",
  "身体の違和感は、日に日に輪郭を持っていった。{name}の恐怖は、具体的な形を持ち始めていた。",
 ],
 "50": [
  "腹の膨らみは、もう衣服では隠しきれなかった。{name}は鏡のない巣穴で、触れる感触だけを頼りに変化を知った。",
  "影たちの執着は、{name}の腹に向けられていた。無言の視線が、来るべき日を数えているようだった。",
  "身体の重さは、逃げるという選択肢を静かに奪っていった。{name}はその事実に、震えながら気づいていた。",
  "孕値の刻みは半ばを過ぎ、{name}の夜は長くなった。恐怖は、出産という具体的な形を持ち始めていた。",
 ],
 "75": [
  "大きく膨らんだ腹は、{name}の動きを大きく制限した。逃げるどころか、立ち上がることさえ容易ではなかった。",
  "影たちは、{name}の腹の様子を日に何度も見に来た。その執着の強さが、出産の近さを示していた。",
  "腹の奥では、巣穴の子が確かに動いていた。その感触のたび、{name}の恐怖は新しくなった。",
  "出産の日は、静かに近づいていた。{name}にできるのは、恐怖の中でその日を待つことだけだった。",
 ],
}
PREG_EXTRA = [
 "……お腹に手を当てると……熱いんです。私の中で、確かに育っている……怖い……",
 "……まだ、信じられない……。でも、身体はもう、嘘をつかないんです……",
 "……産む日まで、ここで……。考えるだけで、手が震えます……",
 "……私の身体が、私のものじゃなくなっていくみたいで……怖い……",
 "……誰か……誰か、気づいて……。間に合わなくなる前に……",
 "……帰りたい……。でも、この身体では、もう……",
]
POST_EXTRA = [
 "……子が泣くたび、目が覚めるんです。眠る暇も、ないんです……",
 "……身体はまだ戻らないのに、巣穴の夜は待ってくれなくて……",
 "……この子たちを見ると……複雑で……。でも、私が産んだことには、変わりなくて……",
 "……回復したら、また……。分かっているのに、逃げられないんです……",
 "……足音が聞こえるたび、身体が強張るんです。産んだあとも、恐怖は終わらなくて……",
 "……いつか、慣れてしまうんじゃないかって……それが、一番怖いんです……",
]
BIRTH_N1 = [
 "痛みは波のように押し寄せ、引いては、また強くなって戻ってきた。{name}の悲鳴は、巣穴の土壁に吸い込まれていった。",
 "長い時間が過ぎた。{name}の力は少しずつ奪われ、それでも出産は終わらなかった。",
 "影たちは部屋の隅で、無言のまま様子を見ていた。その沈黙が、苦しみを長く感じさせた。",
 "陣痛の合間に、{name}は浅く息を整えた。次の波が来ることへの恐怖が、休む間を与えなかった。",
 "{name}の握る毛布は、汗で重くなっていた。巣穴の夜は、出産の終わりを急がなかった。",
]
BIRTH_N3 = [
 "巣穴の勢力は、また一つ増えた。{name}の苦しみの対価は、恐怖の循環の拡大だった。",
 "産声はやがて止み、部屋には{name}の浅い呼吸だけが残った。恐怖の日々は、ここからまた続いていく。",
 "新しい子は、影たちに連れられていった。{name}はその後ろ姿を、疲れ果てた目で見送るしかなかった。",
 "{name}の出産は終わった。だが、巣穴での恐怖の日々に、終わりはなかった。",
 "闇の中で、{name}は小さく震えていた。母になった身体と、消えない恐怖を抱えて。",
]
ENC_N0 = [
 "{place}。{name}の前に、影の群れが立ち塞がった。言葉はない。だが何をする気かは、誰もが知っている。性欲のままに女を犯すケダモノの群れ。その事実と力の差だけが伝わってきた。",
 "{place}。気配に気づいた時には、もう遅かった。{name}を取り囲むように、影が闇から滲み出てきた。",
 "{place}。{name}は荷物を握りしめたまま、足を止めた。前方の闇が、不自然に蠢いていた。",
 "{place}。静けさが、急に重くなった。{name}の本能が、逃げろと叫んでいた。",
 "{place}。{name}の日常は、そこで途切れた。闇の中から、言葉を持たない影たちが姿を現したのだった。",
]
ENDING_EXTRA = {
 "event_ending": "巣穴の恐怖は、王国全土に静かに広がっていく。捕らわれた女たちの物語は、ここから先も闇の中で続いていく。",
 "event_ending_all_hara_max": "巣穴の循環は止まらない。恐怖の中で宿し、産み、増えていく。その営みが、闇をさらに深くしていった。",
 "event_ending_domination": "恐怖による支配は完成した。だが巣穴の女たちにとって、終わりのない日々はここからが本番だった。",
 "event_ending_prosperity": "巣穴の繁栄の裏で、女たちの恐怖は続いていく。増え続ける子らが、闇の勢力をさらに押し広げていった。",
 "event_ending_defeat": "解放された女たちが、元の暮らしに戻るまでには、長い時間がかかるだろう。恐怖の記憶は、そう簡単に消えはしない。",
}
INTRO_EXTRA = "そして今夜も、巣穴の闇は新しい獲物を待っている。人間たちの平穏な日々は、音もなく終わりへ近づいていた。"

SETTING_ALL = SETTING + SETTING_X
PRESENCE_ALL = PRESENCE + PRESENCE_X

# ---------------------------------------------------------------- helpers
def make_node(template, node_id, speaker, text, used, flash=False):
    n = copy.deepcopy(template)
    n["id"] = node_id
    n["speaker"] = speaker
    n["text"] = text
    if flash:
        n["whiteFlash"] = True
    elif "whiteFlash" in n:
        del n["whiteFlash"]
    used.add(text)
    return n

def uniq_cat3(rng, bank_a, bank_b, bank_c, used, **kw):
    triples = [(a, b, c) for a in bank_a for b in bank_b for c in bank_c]
    rng.shuffle(triples)
    for a, b, c in triples:
        s = (a.format(**kw) if kw else a) + (b.format(**kw) if kw else b) + (c.format(**kw) if kw else c)
        if s not in used:
            return s
    raise RuntimeError("uniq_cat3 exhausted")

def standalone_line(rng, pool, tails, used):
    """「line」単独ノード用。既出なら地の文テールを付けて一意化する。"""
    cands = list(pool)
    rng.shuffle(cands)
    for line in cands:
        if f"「{line}」" not in used:
            return f"「{line}」"
    for line in cands:
        for tail in tails:
            s = f"「{line}」{tail}"
            if s not in used:
                return s
    raise RuntimeError("standalone_line exhausted")

def room_nodes(rng, ch, typ, stage, used, template):
    kw = dict(name=ch["name"], trait=ch["trait"])
    bank_names = HER_BANK[stage]
    for attempt in range(120):
        r = rng_for(f"enrich|{ch['name']}|{typ}|{stage}|{attempt}")
        intro = pick(r, SETTING_ALL, **kw) + pick(r, PRESENCE_ALL, **kw) + pick(r, APPROACH, **kw)
        line1 = pick(r, ch[r.choice(bank_names)])
        deep_a = pick(r, DEEPEN[typ], **kw)
        deep_b = pick(r, [x for x in DEEPEN[typ] if x != deep_a], **kw)
        develop = f"「{line1}」" + pick(r, OPEN[typ], **kw) + deep_a + deep_b
        if stage == "zeMax":
            frag = pick(r, ch["broken"])
        elif stage == "kaiMax":
            frag = pick(r, ch["fallen"])
        else:
            frag = pick(r, ch[r.choice(bank_names + ["anchor"])])
        climax = pick(r, MID[typ], **kw) + f"「{frag}」" + pick(r, CLIMAX[typ], **kw) + pick(r, PEAK, **kw)
        close = pick(r, CLOSE[stage], **kw) + pick(r, AFTER[stage], **kw) + pick(r, ROOM_TAIL[stage], **kw)
        texts = [intro, develop, climax, close]
        if all(t not in used for t in texts):
            return [
                make_node(template, "node_01", "システム", intro, used),
                make_node(template, "node_02", ch["name"], develop, used),
                make_node(template, "node_03", ch["name"], climax, used, flash=True),
                make_node(template, "node_04", "システム", close, used),
            ]
    raise RuntimeError(f"room_nodes uniqueness exhausted: {ch['name']} {typ} {stage}")

def stats(events):
    nodes = sum(len(e["nodes"]) for e in events)
    chars = sum(len(n.get("text", "")) for e in events for n in e["nodes"])
    return nodes, chars

def main():
    data = json.loads(DATA.read_text(encoding="utf-8"))
    chars = {c["id"]: c for c in data["characters"]}
    before_nodes, before_chars = stats(data["events"])
    used = set()
    flash_count = 0
    rewritten = 0

    for e in data["events"]:
        eid = e["id"]
        cid = e.get("characterId", "")
        if cid not in CHARS and eid.startswith("v4_encounter_"):
            cid = eid[len("v4_encounter_"):]
        ch = CHARS.get(cid)
        old_nodes = e["nodes"]
        rng = rng_for("enrich|" + eid)
        kw = dict(name=ch["name"], trait=ch["trait"], place=ch["place"]) if ch else {}
        tpl_sys = next((n for n in old_nodes if n.get("speaker") == "システム"), old_nodes[0])
        tpl_ch = next((n for n in old_nodes if n.get("speaker") != "システム"), old_nodes[0])

        if eid.startswith("room_"):
            stage = stage_of(eid)
            action = eid.split("_action_")[1].split("_")[0]
            typ = TYPE_OF_ACTION[action]
            e["nodes"] = room_nodes(rng, ch, typ, stage, used, old_nodes[0])
            flash_count += 1
            e["displayName"] = f"{ch['name']}・{TYPE_LABEL[typ]}・{STAGE_LABEL[stage]}"
            rewritten += 1
        elif eid.startswith("capture_"):
            n0 = uniq_cat(rng, CAP_N0A, CAP_N0B, used, **kw)
            n1 = uniq_cat(rng, CAP_APPROACH, CAP_N0B, used, **kw)
            plea = pick(rng, ch["cap_plea"])
            resist = standalone_line(rng, ch["defy"] + ch["fear"], CAP_RESIST_TAIL, used)
            climax = uniq_cat3(rng, CAP_N2A, CAP_N2B, CAP_N2C, used, **kw)
            last = pick(rng, ch["cap_last"])
            e["nodes"] = [
                make_node(tpl_sys, "node_01", "システム", n0, used),
                make_node(tpl_sys, "node_02", "システム", n1, used),
                make_node(tpl_ch, "node_03", ch["name"], f"「{plea}」", used),
                make_node(tpl_ch, "node_04", ch["name"], resist, used),
                make_node(tpl_sys, "node_05", "システム", climax, used, flash=True),
                make_node(tpl_ch, "node_06", ch["name"], f"「{last}」", used),
            ]
            flash_count += 1
            rewritten += 1
        elif eid.startswith("haru_"):
            stage = eid.rsplit("_", 1)[1]
            bank = HARU[stage]
            n0 = f"「{uniq_cat(rng, bank['n0'], TAIL['haru0'], used)}」"
            n1 = uniq_cat(rng, bank["n1"], TAIL["haru1"], used, **kw)
            deep = uniq_cat(rng, HARU_DEEP[stage], TAIL["haru1"], used, **kw)
            n2 = f"「{uniq_cat(rng, bank['n2'], TAIL['haru2'], used)}」"
            nodes = [
                make_node(tpl_ch, "node_01", ch["name"], n0, used),
                make_node(tpl_sys, "node_02", "システム", n1, used),
                make_node(tpl_sys, "node_03", "システム", deep, used),
                make_node(tpl_ch, "node_04", ch["name"], n2, used),
            ]
            if len(old_nodes) > 3:
                extra = None
                for cand in ch["despair"] + ch["anchor"]:
                    if f"「{cand}」" not in used:
                        extra = cand
                        break
                if extra is None:
                    extra = uniq_cat(rng, bank["n2"], TAIL["haru0"], used)
                nodes.append(make_node(tpl_ch, "node_05", ch["name"], f"「{extra}」", used))
            e["nodes"] = nodes
            rewritten += 1
        elif eid.startswith("pregnancy_"):
            n0 = f"「{uniq_cat(rng, PREG['n0'], TAIL['preg0'], used)}」"
            n1 = uniq_cat(rng, PREG["n1"], TAIL["preg1"], used, **kw)
            extra = f"「{uniq_cat(rng, PREG_EXTRA, TAIL['preg2'], used)}」"
            n2 = f"「{uniq_cat(rng, PREG['n2'], TAIL['preg2'], used)}」"
            e["nodes"] = [
                make_node(tpl_ch, "node_01", ch["name"], n0, used),
                make_node(tpl_sys, "node_02", "システム", n1, used),
                make_node(tpl_ch, "node_03", ch["name"], extra, used),
                make_node(tpl_ch, "node_04", ch["name"], n2, used),
            ]
            rewritten += 1
        elif eid.startswith("postbirth_"):
            n0 = f"「{uniq_cat(rng, POST['n0'], TAIL['post0'], used)}」"
            n1 = uniq_cat(rng, POST["n1"], TAIL["post1"], used, **kw)
            extra = f"「{uniq_cat(rng, POST_EXTRA, TAIL['post2'], used)}」"
            n2 = f"「{uniq_cat(rng, POST['n2'], TAIL['post2'], used)}」"
            e["nodes"] = [
                make_node(tpl_ch, "node_01", ch["name"], n0, used),
                make_node(tpl_sys, "node_02", "システム", n1, used),
                make_node(tpl_ch, "node_03", ch["name"], extra, used),
                make_node(tpl_ch, "node_04", ch["name"], n2, used),
            ]
            rewritten += 1
        elif eid.startswith("hara_max_"):
            n0 = uniq_cat(rng, BIRTH_N0, TAIL["birth0"], used, **kw)
            n1 = uniq_cat(rng, BIRTH_N1, TAIL["birth0"], used, **kw)
            cry = next((b for b in ch["birth"] if f"「{b}」" not in used), None)
            if cry is None:
                cry = ch["birth"][0]
                cry_text = f"「{cry}」「{pick(rng, ch['anchor'])}」"
            else:
                cry_text = f"「{cry}」"
            n2 = uniq_cat(rng, BIRTH_N2, TAIL["birth2"], used, **kw)
            n3 = uniq_cat(rng, BIRTH_N3, TAIL["birth2"], used, **kw)
            last = next((b for b in ch["despair"] if f"「{b}」" not in used), None)
            if last is None:
                last_text = f"「{ch['despair'][0]}」「{pick(rng, ch['anchor'])}」"
            else:
                last_text = f"「{last}」"
            e["nodes"] = [
                make_node(tpl_sys, "node_01", "システム", n0, used),
                make_node(tpl_sys, "node_02", "システム", n1, used),
                make_node(tpl_ch, "node_03", ch["name"], cry_text, used),
                make_node(tpl_sys, "node_04", "システム", n2, used),
                make_node(tpl_sys, "node_05", "システム", n3, used),
                make_node(tpl_ch, "node_06", ch["name"], last_text, used),
            ]
            rewritten += 1
        elif eid.startswith("v4_encounter_"):
            n0 = uniq_cat(rng, ENC_N0, TAIL["enc1"], used, **kw)
            line = standalone_line(rng, ch["defy"] + ch["fear"], CAP_RESIST_TAIL, used)
            n2 = uniq_cat(rng, ENC_N1, TAIL["enc1"], used, **kw)
            n3 = uniq_cat(rng, ENC_N2, TAIL["enc2"], used, **kw)
            e["nodes"] = [
                make_node(tpl_sys, "node_01", "システム", n0, used),
                make_node(tpl_ch, "node_02", ch["name"], line, used),
                make_node(tpl_sys, "node_03", "システム", n2, used),
                make_node(tpl_sys, "node_04", "システム", n3, used),
            ]
            rewritten += 1
        elif eid.startswith("event_dispatch_arrival_"):
            if cid == "village_girl_02":
                n0 = "「……戻りました。外の様子は、見てきました。……でも、足が震えて……ここに帰るしか、ないんです……」"
            else:
                n0 = "「……戻りました……。街の噂、聞いてきました。……ねえ、もう外に出さないで……怖かった……」"
            extra = standalone_line(rng, ch["despair"] + ch["anchor"], CAP_RESIST_TAIL, used)
            n1 = f"{ch['name']}は探索から戻った。巣穴の外の情報は得られたが、恐怖から解放されることはなかった。巣穴に戻ることだけが、許された帰路だった。"
            e["nodes"] = [
                make_node(tpl_ch, "node_01", ch["name"], n0, used),
                make_node(tpl_ch, "node_02", ch["name"], extra, used),
                make_node(tpl_sys, "node_03", "システム", n1, used),
            ]
            rewritten += 1
        elif eid == "event_intro":
            nodes = [make_node(old_nodes[i], f"node_{i+1:02d}", sp, tx, used) for i, (sp, tx) in enumerate(INTRO_NODES)]
            nodes.append(make_node(tpl_sys, "node_05", "システム", INTRO_EXTRA, used))
            e["nodes"] = nodes
            rewritten += 1
        elif eid in ENDINGS:
            nodes = [make_node(old_nodes[i], f"node_{i+1:02d}", sp, tx, used) for i, (sp, tx) in enumerate(ENDINGS[eid])]
            nodes.append(make_node(tpl_sys, f"node_{len(nodes)+1:02d}", "システム", ENDING_EXTRA[eid], used))
            e["nodes"] = nodes
            rewritten += 1
        else:
            print("UNHANDLED EVENT:", eid)
            sys.exit(1)

    # characterActions の表示名 (rewrite_texts と同一。再適用は無害)
    for c in data["characters"]:
        for act in c.get("characterActions", []):
            if act["id"] == "action_a": act["displayName"] = "無理矢理"
            elif act["id"] == "action_b": act["displayName"] = "快楽責め"
            elif act["id"] == "action_c": act["displayName"] = "無理矢理・孕ませ"

    # eventScenes: イベントの完全ミラーにする。
    # admin (normalize_character_schema / scene_nodes) はシーンlinesを正として
    # イベントnodesを再構築するため、1行要約のままだと複数ノードのイベントが
    # config表示・保存のたびに1ノードへ潰れてしまう。サーバー自身の
    # reconcile_event_edits と同じ方針で、イベントからシーンを再導出する。
    sys.path.insert(0, str(ROOT / "admin"))
    from server import scene_from_event
    ev_by_id = {e["id"]: e for e in data["events"]}
    scene_count = 0
    for c in data["characters"]:
        for sc in c.get("eventScenes", []):
            ev = ev_by_id[sc["eventId"]]
            adapted = scene_from_event(ev)
            sc["displayName"] = adapted["displayName"]
            sc["eventImageId"] = adapted["eventImageId"]
            sc["lines"] = adapted["lines"]
            scene_count += 1

    # ------------------------------------------------------------ validation
    problems = []
    all_texts = []
    for e in data["events"]:
        for n in e["nodes"]:
            all_texts.append(n["text"])
            if n.get("speaker") == "ゴブリン王":
                problems.append(f"speaker ゴブリン王 remains: {e['id']}")
    seen = {}
    for e in data["events"]:
        for n in e["nodes"]:
            t = n["text"]
            if len(t) > 15:
                if t in seen: problems.append(f"duplicate text in event {e['id']}: {t[:40]}")
                seen[t] = 1
    # シーンはイベントのミラーであること (speaker/text の並びが一致)
    for c in data["characters"]:
        for sc in c.get("eventScenes", []):
            ev = ev_by_id[sc["eventId"]]
            mirror = [(n.get("speaker"), n.get("text")) for n in ev["nodes"]]
            actual = [(ln.get("speaker"), ln.get("text")) for ln in sc["lines"]]
            if mirror != actual:
                problems.append(f"scene not mirroring event: {sc['id']}")
    # admin の正規化を往復してもイベントnodesが保持されること (config保存で潰れない)
    from server import normalize_character_schema
    roundtrip = normalize_character_schema(copy.deepcopy(data))
    rt_by_id = {e["id"]: e for e in roundtrip["events"]}
    for e in data["events"]:
        if rt_by_id[e["id"]].get("nodes") != e.get("nodes"):
            problems.append(f"admin normalize alters nodes: {e['id']}")
    blob = json.dumps(data, ensure_ascii=False)
    for bad in ["ゴブリン王","王様","王さま","ゴブリンさん","従います","降参","ご主人","主人様","お仕え","許して","産みます","言葉で屈服"]:
        n = blob.count(bad)
        if n: problems.append(f"forbidden '{bad}' x{n}")
    stripped = re.sub(r"王国|王城|王女|王族|王冠|王宮|王都", "", blob)
    king_left = stripped.count("王")
    if king_left:
        problems.append(f"goblin-king 王 remains x{king_left}")
    if flash_count != 208:
        problems.append(f"whiteFlash count {flash_count} != 208")
    if len(data["events"]) != 304:
        problems.append(f"event count {len(data['events'])} != 304")
    if problems:
        print("VALIDATION FAILED")
        for p in problems[:30]: print(" -", p)
        sys.exit(1)
    after_nodes, after_chars = stats(data["events"])
    DATA.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"OK: events rewritten={rewritten}, scenes={scene_count}, whiteFlash={flash_count}, duplicates=0")
    print(f"VOLUME: nodes {before_nodes} -> {after_nodes}, chars {before_chars} -> {after_chars}, "
          f"avg chars/event {before_chars//304} -> {after_chars//304}")

if __name__ == "__main__":
    main()
