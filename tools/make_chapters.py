# -*- coding: utf-8 -*-
"""Regenerate the chapter and dialogue JSON for every chapter except ch2."""
import json
import os
from chapter_kit import *
from cipher_kit import build
import chapters_early  # noqa: F401
import chapters_mid  # noqa: F401
import chapters_late  # noqa: F401
import update_ch2  # noqa: F401

g = Dialogue("courier_pla", li_bai="李白")
g.scene("intro",
        N("ch7_01", "辽沈、淮海、平津三大战役从1948年9月12日持续到1949年1月31日。中共中央、中央军委在西柏坡指挥。"),
        N("ch7_02", "中共中央、中央军委在西柏坡通过电报指挥前线作战。战事紧张时，中共中央平均每个月收发电报达140万字。"),
        N("ch7_03", "西柏坡时期，军委三局先驻通家口，后迁至郜家庄，负责通信联络。"),
        N("ch7_03", "中共中央、中央军委与各解放区、野战军的无线电联络，许多都靠三局的电台完成。"),
        C("桌上堆满了各个方向的电报，我得先分清轻重缓急。"))
g.scene("grade",
        N("ch7_04", "从1942年初起，电报的等级和密级用字母“A”统一标示，“AAAA”是特急绝密电报。解放战争时期沿用这一办法。"),
        N("ch7_05", "为防止敌人破译，电台按密级分为绝密电台、半秘密电台和公开电台。"),
        C("标着AAAA的特急绝密电报要最先发出。"))
g.scene("check",
        C("发出之前，再把电文核对一遍。"))
g.scene("done",
        N("ch7_02", "据回忆，周恩来说过：“我们这个指挥部可能是世界上最小的指挥部，"),
        N("ch7_02", "我们一不发人，二不发枪，三不发粮，就是天天发电报，就把国民党打败了！”"),
        C("一份份电报，把西柏坡和前线紧紧连在一起。"))
g.scene("memorial",
        N("ch7_06", "李白原名李华初，1925年入党，参加过长征。1937年10月赴上海从事秘密电台工作。", "li_bai"),
        N("ch7_08", "1939年，党组织安排裘慧英与李白假扮夫妻掩护电台。1940年，两人经组织批准结为夫妻。"),
        N("ch7_07", "1948年12月30日凌晨，李白在上海黄渡路的秘密电台与西柏坡一带的中央情报部电台联络。", "li_bai"),
        N("ch7_07", "被捕前，他发出了“再见”的信号。", "li_bai"),
        N("ch7_06", "1949年5月7日，李白牺牲。", "li_bai"),
        N("ch7_06", "据裘慧英回忆，李白说过：“天快亮了，我们的希望要实现了。”", "li_bai"))

chapter("ch7", "第七章 决胜千里", "1948–1949", "河北西柏坡、上海",
        stage("ch7_xibaipo",
              [char("courier", -3.0, -0.4, "courier_pla"), char("operator", 1.0, -0.5, anim="operate"), char("clerk", 2.0, -0.7, flip=True)],
              [prop("lamp", "oil_lamp", -3.1, 0.3, "flicker"),
               radio("dispatch_radio", -1.9, 0.9, "#4a6a45", 0.5),
               prop("radio2", "dispatch_radio", 1.3, 0.5, "on", depth=0.5, body="#4a6a45"),
               prop("key", "telegraph_key", -0.7, 1.1, "up"),
               prop("urgent", "telegram_urgent", 0.0, 1.05),
               prop("telegram", "telegram", 0.5, 1.1),
               prop("book", "codebook", -0.3, 0.4, "closed"),
               prop("phones", "headphones", 0.4, 0.3)],
              wall="ochre", trim="earth", floor="floor",
              blocks=[block([0.9, 1.6, 0.5], [3.8, 0.8, -1.5], "wood_dark")]),
        [D("intro", sfx="telegram_in"), D("grade", sfx="telegram_urgent"),
         choice("调度电报", "优先处理标有AAAA的急电", [
             rnd("先发哪一份？", [opt("a", "A 东北方向", icon("mail")), opt("b", "AAAA 淮海方向", icon("warning")), opt("c", "AA 华北方向", icon("mail"))], "b", "急电已优先处理"),
             rnd("特急绝密电报应交给哪类电台？", [opt("open", "公开电台", icon("signal")), opt("half", "半秘密电台", icon("signal")), opt("secret", "绝密电台", icon("lock"))], "secret", "已交给绝密电台"),
             rnd("又来了一批电报，先发哪一份？", [opt("a", "AA 淮海方向", icon("mail")), opt("b", "A 华北方向", icon("mail")), opt("c", "AAAA 东北方向", icon("warning"))], "c"),
         ], width=270, picture=eq("telegram_urgent"), sfx="telegram_in", success="急电都已优先安排"),
         mapstep("分送各方向", "dispatch_ch7",
                 [place("hq", "西柏坡", 120, 80, "ally"), place("ne", "东北", 270, 30), place("nc", "华北", 190, 50), place("hh", "淮海", 250, 130)],
                 [("hh", "把第一份急电送往淮海方向"), ("ne", "把第二份急电送往东北方向"), ("nc", "再处理华北方向的电报")],
                 mk="node_on", connect=False, wrong="看看电报的去向", fail="电报多次送错方向", success="各方向电报已分送"),
         tuning("接通前线", "找到淮海前线电台", "淮海前线", 66, 20, [(40, "华北"), (88, "东北")]),
         D("check"),
         build("keyed", "核对电文", "用逐位密钥核对急电内容", "前线各部立即行动", pages=4, per=6, seed=7, key=[1, 3, 2]),
         morse("发出急电", "把急电发往前线", send=["AAAA", "24", "13", "5"], code_table={"A": ".-", "1": "-.", "2": "..", "3": ".-.", "4": "-..", "5": "..-"}, sfx="telegram_urgent"),
         D("done", music=CALM),
         D("memorial", stage="memorial", music=END, ambience="", place="纪念")],
        g, music=TENSE, ambience=amb("night"), table="c", tone=800, stages={"memorial": memorial("li_bai")})

g = Dialogue("courier_pla", wang_zheng="王诤", li_qiang="李强", liu_yin="刘寅", shen_yanbing="沈雁冰（茅盾）",
             cai_wei="蔡威", zeng_xisheng="曾希圣", li_bai="李白")
g.scene("intro",
        N("epilogue_01", "1949年5月30日，以军委三局主要骨干组成的军委会电信总局在北平正式成立。"),
        N("epilogue_01", "王诤任局长，李强、刘寅、王子纲、钟夫翔任副局长。", "wang_zheng"),
        N("epilogue_03", "1949年9月29日通过的《中国人民政治协商会议共同纲领》第三十六条规定，要“改善并发展邮政和电信事业”。"),
        N("epilogue_02", "1949年10月1日，中华人民共和国中央人民政府成立。"),
        N("epilogue_02", "军委三局和军委会电信总局承担了开国大典的通信保障，电信总局还负责扩音设备和电动升旗装置。"))
g.scene("r1", N("prologue_03", "建党初期，沈雁冰（茅盾）每天把外地寄给中央的信件汇总转交。", "shen_yanbing"))
g.scene("r2", N("ch1_02", "李强靠外文书籍自学无线电，研制出党的第一批无线电收发报机。", "li_qiang"))
g.scene("r3", N("ch2_05", "1931年1月6日，王诤、刘寅等人在宁都小布架台。", "liu_yin"))
g.scene("r4", N("ch3_06", "蔡威是红四方面军无线电通信和技术侦察的创始人之一。", "cai_wei"))
g.scene("r5", N("ch4_05", "长征途中，电台器材靠运输员肩挑手抬，电台人员被要求“人在机器在”。"))
g.scene("r6", N("ch5_02", "曾希圣任军委二局局长，带领二局在长征中侦收和破译敌军电报。", "zeng_xisheng"))
g.scene("r7", N("ch6_05", "1940年12月30日，延安新华广播电台在王皮湾开始播音，呼号XNCR。"))
g.scene("r8", N("ch7_06", "李白1937年10月赴上海从事秘密电台工作，1949年5月7日牺牲。", "li_bai"))
g.scene("outro",
        C("从一封信，到一张通信网。夜路上的灯笼，一直亮着。"),
        {"speaker": "narrator", "text": "各章史料的来源可在史料图鉴中查看。游戏中的电码、呼号和地图为游戏化演绎。"},
        {"speaker": "narrator", "text": "《夜路灯笼》 · 《新民主主义革命通信史》课程作业 · 使用 Godot 引擎制作"})

review = [("r1", "prologue_editorial", "double_envelope", None), ("r2", "ch1_shikumen", "transmitter_50w", "on"),
          ("r3", "ch2_ancestral_hall", "half_radio", "on"), ("r4", "ch3_soviet_station", "radio_100w", "on"),
          ("r5", "ch4_mountain_road", "radio_15w", "on"), ("r6", "ch5_night_camp", "lantern", "flicker"),
          ("r7", "ch6_cave", "broadcast_transmitter", "on"), ("r8", "memorial", None, None)]
ep_stages = {}
for key, bg, item, anim in review:
    if item is None:
        ep_stages[key] = memorial("li_bai")
        continue
    ep_stages[key] = vista(bg, [], [prop("item", item, 0, 0.5, anim, ground=True, pixel=0.025, y=0.6)],
                           crop=150, width=22, base=-1.0, floor="night",
                           blocks=[block([2.6, 0.6, 1.2], [0, 0.3, 0.2], "wood_dark")],
                           shots={"wide": {"pos": [0, 1.5, 6.5], "look": [0, 1.5, 0.0]}})

chapter("epilogue", "尾声 电波不息", "1949", "北京",
        vista("epilogue", [char("courier", -1.6, 0.5, "courier_pla"), char("wang_zheng", 0.6, 0.0), char("li_qiang", 1.6, -0.2), char("liu_yin", 2.6, 0.0)],
              [], floor="grass", sky="#222a3a", sun=0.8,
              shots={"wide": {"pos": [0.4, 1.2, 6.5], "look": [0.4, 1.0, 0.0]}}),
        [D("intro")] + [D(r[0], stage=r[0], place="回顾") for r in review] + [D("outro", stage="main")],
        g, music=END, ambience="", stages=ep_stages)

with open(os.path.join(ROOT, "data/chapters/index.json"), encoding="utf-8") as f:
    index = json.load(f)
couriers = {"prologue": "courier_civil", "ch1": "courier_civil", "ch6": "courier_eighth", "ch7": "courier_pla", "epilogue": "courier_pla"}
for e in index["chapters"]:
    e["level"] = "res://data/chapters/%s.json" % e["id"]
    e["courier"] = couriers.get(e["id"], "courier")
    e["short"] = {"prologue": "序章", "epilogue": "尾声"}.get(e["id"], e["id"][2:] + "章")
write("data/chapters/index.json", index)

write("data/stages.json", {
    "splash": vista("title", [char("courier", 1.2, 1.2, anim="walk")],
                    [prop("lantern", "lantern", 0.4, 1.6, "flicker", ground=True, pixel=0.03)],
                    floor="grass_dark", sky="#16141a", sun=0.3, base=-3.0,
                    blocks=[block([1.4, 0.04, 10], [0.2, 0.02, 3.5], "clay")]),
    "menu": vista("title", [char("courier", 1.6, 0.6)],
                  [prop("lantern", "lantern", 0.6, 1.0, "flicker", ground=True, pixel=0.03)],
                  floor="grass_dark", sky="#16141a", sun=0.3,
                  base=-3.0, shots={"wide": {"pos": [0, 1.8, 6.5], "look": [0, 1.8, 0.0]}},
                  blocks=[block([1.4, 0.04, 10], [0.2, 0.02, 3.5], "clay")]),
    "timeline": {"kind": "table", "fov": 40, "sky": "#16141a", "motion": 0.25,
                 "blocks": [block([10.4, 0.3, 6.2], [0, -0.15, 0], "wood_dark"), block([30, 0.2, 20], [0, -2.0, 0], "floor")],
                 "characters": [], "props": [],
                 "shots": {"wide": {"pos": [0, 7.6, 6.4], "look": [0, 0, -0.6]}}},
    "codex": stage("prologue_editorial",
                   [char("courier", -3.0, -0.4, "courier_civil"), char("clerk", 1.5, -0.6)],
                   [prop("lamp", "oil_lamp", -2.8, 0.3, "flicker"), prop("book", "codebook", -1.8, 1.0, "open"),
                    prop("paper", "paper_pencil", -1.0, 1.0)],
                   wall="ochre", trim="wood_dark", floor="wood",
                   shots={"wide": {"pos": [-0.6, 2.4, 5.0], "look": [-0.4, 1.3, 0.0]}}),
})
