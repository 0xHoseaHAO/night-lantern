# -*- coding: utf-8 -*-
from chapter_kit import *
from cipher_kit import build

g = Dialogue("courier", zeng_xisheng="曾希圣", cao_xiangren="曹祥仁", zou_bizhao="邹毕兆")
g.scene("intro",
        N("ch5_01", "军委二局负责无线电侦察和破译。长征出发时局长曾希圣，副局长钱壮飞。", "zeng_xisheng"),
        N("ch5_03", "曹祥仁任二局破译科科长，邹毕兆任副科长。", "cao_xiangren"),
        N("ch5_03", "两人与曾希圣被研究者称为“破译三杰”。", "zou_bizhao"),
        N("ch5_01", "长征中，侦收人员分成两个梯队，轮流侦收。"),
        C("夜里营地很静，正是侦听的时候。"))
g.scene("lesson",
        N("ch5_05", "1935年1月28日，红军在土城青杠坡与川军激战。战前低估了敌军兵力，战斗未能达到预期目的。"),
        N("ch5_05", "二局在战斗中破译川军密码，军委决定撤出战斗，西渡赤水。"),
        C("情报一定要核实。译出来的电文，我要再复核一遍。"))
g.scene("verify",
        C("另一份电文也提到了敌军兵力。我把两份对照一下。"))
g.scene("chishui",
        N("ch5_06", "四渡赤水期间，二局持续侦译敌军电报，为红军回师黔北、再占遵义等决策提供情报。"),
        N("ch5_08", "中央红军长征经过贵州期间，红四方面军电台侦译敌军电报，把中央红军周围的敌情整理后发给中央红军。"),
        C("我把各路敌军的位置标到地图上，看看包围圈哪里有空隙。"))
g.scene("wujiang",
        N("ch5_07", "1935年3月30日，红军南渡乌江之际，二局侦悉周浑元、吴奇伟两部动向。"),
        N("ch5_07", "曾希圣建议利用掌握的敌军密码和电文格式，冒用蒋介石名义发电，把两部调开。", "zeng_xisheng"),
        C("我按掌握的电文格式来拟这份电报。格式是：收电人、命令内容、署名。"))
g.scene("outro",
        N("ch5_07", "3月30日至31日，红军主力南渡乌江。"),
        N("ch5_04", "毛泽东后来回忆长征时评价军委二局：“没有二局，长征是很难想象的。有了二局，我们就像打着灯笼走夜路。”"),
        C("原来我们手里的电码，就是夜路上的灯笼。"))

chapter("ch5", "第五章 夜路灯笼", "1935", "贵州赤水河、乌江一带",
        stage("ch5_night_camp",
              [char("courier", -3.0, -0.4), char("zeng_xisheng", 0.9, -0.5), char("cao_xiangren", 1.8, -0.7), char("zou_bizhao", 2.6, -0.4, flip=True)],
              [prop("lamp", "lantern", -3.0, 0.3, "flicker"),
               radio("radio_15w", -1.7, 0.9, "#4a6a45"),
               prop("phones", "headphones", -0.6, 0.3),
               prop("key", "telegraph_key", -0.4, 1.05, "up"),
               prop("book", "codebook", 0.4, 0.95, "closed"),
               prop("telegram", "telegram", 1.1, 0.5),
               prop("paper", "paper_pencil", 1.6, 1.05)],
              kind="tent", floor="grass_dark", path="clay", sky="#222a3a", ambient="#7a8aa0", ambient_energy=0.55, sun=0.25, lamp=2.0, trees=6, seed=5),
        [D("intro"), D("lesson"),
         tuning("侦收敌台", "在干扰中找到敌台", "敌台", 58, 8, [(30, "杂台"), (85, "商台")], drift=3, noise=amb("interference")),
         morse("抄收密电", "抄下敌台密电", ["12", "34", "56", "1"], level=7),
         build("grid", "破译密电", "按坐标在密本里找出每个字", "敌军三路来袭", pages=3, per=9, seed=5, offsets=[1, 2, 1]),
         D("verify"),
         choice("复核电文", "对照两份情报，核实敌军兵力", [
             rnd("第一份说敌军四个团，第二份说六个团并有后续部队。应该怎么做？",
                 [opt("a", "直接采用第一份", icon("book")), opt("b", "继续核实，再上报", icon("check")), opt("c", "取个中间数", icon("warning"))],
                 "b", "情报核实无误", "情报不能凭猜测"),
         ], width=270, picture=eq("telegram"), sfx="pencil", success="情报已经核实"),
         D("chishui"),
         mapstep("研判敌情", "tactical_ch5",
                 [place("n", "北路敌军", 160, 25), place("e", "东路敌军", 270, 70), place("w", "西路敌军", 50, 70),
                  dict(place("gap", "南面空隙", 160, 130), mark=marker("ally"))],
                 [("n", "标出北面的敌军"), ("e", "标出东面的敌军"), ("w", "标出西面的敌军"), ("gap", "找出包围圈的空隙")],
                 mk="enemy", connect=False, success="找到了包围圈的空隙"),
         D("wujiang"),
         choice("拟发电报", "按电文格式拟一份电报（虚构）", [
             rnd("格式：收电人、命令内容、署名", [opt("sign", "署名：蒋介石", icon("flag")), opt("to", "收电人：周浑元、吴奇伟部", icon("mail")),
                                               opt("body", "命令：改向另一方向前进", icon("map"))],
                 ["to", "body", "sign"], wrong="格式顺序不对"),
         ], width=280, sfx="pencil", success="电报拟好了"),
         morse("发出电报", "把拟好的电报发出去", send=["26", "13", "45", "2"]),
         D("outro", music=END)],
        g, music=TENSE, ambience=amb("night"), table="a", tone=680)

g = Dialogue("courier_eighth")
g.scene("intro",
        N("ch6_01", "1938年，军委三局在延安盐店子建立通信材料厂，就地取材，自制元器件和电台。"),
        N("ch6_02", "通信材料厂用杜梨木做度盘、牛角做旋钮、飞机残骸铝皮做面板和底板。"),
        N("ch6_02", "他们装配了由电池和手摇发电机供电的小型电台。"),
        C("窑洞里的材料有限，我来配齐一部小型电台。"))
g.scene("test",
        C("电台装好了，摇动手摇发电机，试一试能不能收到信号。"))
g.scene("show",
        N("ch6_03", "1940年7月，军委三局为庆祝通信材料厂建厂两周年举办通信器材展览。"),
        N("ch6_03", "7月7日，毛泽东为通信材料厂题词：“发展创造力，任何困难可以克服，通讯材料的自制就是证明。”"))
g.scene("radio",
        N("ch6_05", "1940年12月30日，延安新华广播电台在王皮湾开始播音，呼号XNCR。这是人民广播事业的开端。"),
        N("ch6_06", "电台使用的第一台发射机，是1940年周恩来从苏联带回的苏制发射机，实际发射功率约300瓦。"),
        N("ch6_07", "延安缺少汽油，技术人员用烧木炭产生的煤气驱动汽车引擎，带动发电机为广播电台供电，但电压不稳。"),
        C("我来盯着电压，保证这段广播顺利播出。"))
g.scene("outro",
        N("ch6_09", "1941年，毛泽东为军委三局创办的《通信战士》题词：“你们是科学的千里眼顺风耳”。"),
        N("ch6_08", "因机器故障、器材缺乏，延安新华广播电台于1943年春停止播音。1945年8月中旬恢复试播，9月正式恢复播音。"),
        N("ch6_04", "到抗战胜利前夕，全军电台约700部，约为抗战初期的20倍。"),
        C("从窑洞里传出的电波，越传越远了。"))

chapter("ch6", "第六章 窑洞电波", "1938–1945", "延安盐店子、王皮湾",
        stage("ch6_cave",
              [char("courier", -3.0, -0.4, "courier_eighth"), char("technician", 1.2, -0.5, anim="operate"), char("operator", 2.2, -0.8)],
              [prop("lamp", "oil_lamp", -3.0, 0.3, "flicker"),
               radio("small_radio", -1.6, 0.9, "#aeb8c0", 0.5),
               prop("hand", "hand_generator", 0.0, 0.5, "crank", pixel=0.02),
               prop("key", "telegraph_key", -0.4, 1.1, "up"),
               prop("battery", "battery", 1.0, 0.9, "level3"),
               prop("crate", "crate", 1.7, 0.4)],
              wall="ochre", trim="earth", beam="clay", floor="earth",
              blocks=[block([1.2, 0.5, 0.8], [3.6, 0.25, -1.3], "earth")]),
        [D("intro", place="盐店子"),
         choice("自制小型电台", "用就地取材的材料配齐电台", [
             rnd("度盘用什么做？", [opt("wood", "杜梨木", part("wood_dial")), opt("coin", "铜钱", part("coin")), opt("lead", "废铅", part("lead"))], "wood", "度盘做好了"),
             rnd("旋钮用什么做？", [opt("pot", "铜壶", part("copper_pot")), opt("horn", "牛角", part("horn")), opt("oil", "油脂", part("oil"))], "horn", "旋钮做好了"),
             rnd("面板和底板用什么做？", [opt("wire", "导线", part("wire")), opt("cells", "电池", part("cells")), opt("plate", "飞机残骸铝皮", part("plate"))], "plate"),
         ], width=270, picture_frames=["equipment_small_radio", "off"], picture_done="on",
            props_start=[["radio", "off"]], props_done=[["radio", "on"]], success_sfx="repair_done", success="小型电台装配完成", place="盐店子"),
         D("test", place="盐店子", sfx="crank"),
         tuning("试机", "用自制电台找到信号", "试机台", 40, 85, [(65, "杂台")], place="盐店子"),
         build("encode", "编写试机电文", "把试机电文编成电码", "新电台试发成功", pages=4, per=6, seed=6, place="盐店子"),
         morse("试发报", "用新电台发出试机电码", send=["31", "52", "46", "13"], place="盐店子"),
         D("show", place="延安"),
         D("radio", stage="wangpiwan", place="王皮湾", music=TENSE),
         {"type": "power", "title": "保障播出", "goal": "稳住电压，让XNCR顺利播出", "duration": 14, "low": 0.36, "high": 0.64,
          "grace": 1.0, "wobble": 1.5, "max_mistakes": 3, "place": "王皮湾"},
         D("outro", music=CALM, place="延安")],
        g, ambience=amb("wind"), table="b", tone=740,
        stages={"wangpiwan": stage("ch6_cave",
                                   [char("courier", -3.0, -0.4, "courier_eighth"), char("announcer", 1.0, -0.5, anim="operate"), char("technician", 2.3, -0.8, flip=True)],
                                   [radio("broadcast_transmitter", -2.2, 0.8, "#4d5d78", 0.6, pixel=0.014),
                                    prop("mic", "microphone", -0.9, 1.0),
                                    prop("paper", "paper_pencil", -0.2, 1.05),
                                    prop("generator", "gas_generator", -4.0, 1.6, "off", ground=True, pixel=0.02, depth=0.6, body="#4d5d78"),
                                    prop("lamp", "oil_lamp", 0.6, 0.3, "flicker")],
                                   wall="clay", trim="earth", beam="wood_dark", floor="earth", ambient_energy=0.65, lamp=1.6)})
