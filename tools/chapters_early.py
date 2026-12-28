# -*- coding: utf-8 -*-
from chapter_kit import *
from cipher_kit import build

g = Dialogue("courier_civil", shen_yanbing="沈雁冰（茅盾）")
g.scene("intro",
        N("prologue_01", "中国的新民主主义革命从1919年五四运动开始。1949年中华人民共和国成立，标志着新民主主义革命基本胜利。"),
        N("prologue_02", "1921年7月23日，中国共产党第一次全国代表大会在上海开幕。"),
        N("prologue_02", "建党初期，党的文件和刊物主要靠邮局寄送，常遭当局检查。"),
        C("我是一名年轻的通信员。今天要帮着分拣这一叠来信。"))
g.scene("shen",
        N("prologue_03", "沈雁冰（茅盾）在商务印书馆编辑《小说月报》时，被派为直属中央的联络员。", "shen_yanbing"),
        N("prologue_03", "他每天把外地寄给中央的信件汇总转交，并接待来上海找中央的人。", "shen_yanbing"),
        N("prologue_05", "寄送文件时常在信封里再套一个信封。外封写公开的地址和受托人姓名，内封写实际收信人，有时也用代号。"),
        N("prologue_04", "据茅盾回忆，外地寄给中央的信件都寄给他，外封面写他的名字，内封写“钟英”。“钟英”是“中央”的谐音。"),
        C("记住了：外封写沈雁冰，内封写“钟英”的，就是要转交中央的信。"))
g.scene("office",
        N("prologue_06", "1925年中共四大之后，中央组织部设立交通处。"),
        N("prologue_06", "同年4月，中央发出第二十八号通告，要求建立健全党内交通，并把传播党的印刷物比作人身上的血脉。"),
        N("prologue_07", "1927年8月7日，八七会议决定建立全国的秘密交通机关。"),
        N("prologue_07", "8月21日，中央发出第三号通告，部署中央通省、省通县、县通乡的全国交通网。"),
        N("prologue_09", "秘密交通线沿途设有中转或接头的交通站，常以药店、杂货店等店铺作掩护，也有以家庭作掩护的。"),
        C("路上有检查。我得沿着交通站走，绕开检查站。"))
g.scene("lines",
        N("prologue_08", "到1928年底，连接中央与地方的秘密交通线初步形成。"),
        N("prologue_08", "上海至天津、北平是北方线，上海至汉口是长江线，上海至广州是南方线。"),
        C("我来把这几封信分到各自的交通线上。"))
g.scene("outro",
        C("一封封信件，把各地的同志连在了一起。"),
        C("要是消息能传得更快、更远就好了。"))

lines3 = [opt("north", "北方线", icon("map")), opt("river", "长江线", icon("map")), opt("south", "南方线", icon("map"))]
chapter("prologue", "序章 红色血脉", "1921–1928", "上海",
        stage("prologue_editorial",
              [char("courier", -3.0, -0.4, "courier_civil"), char("shen_yanbing", 1.2, -0.5), char("clerk", 2.3, -0.8, flip=True)],
              [prop("lamp", "oil_lamp", -2.9, 0.3, "flicker"),
               prop("outer", "envelope_outer", -2.1, 1.0),
               prop("inner", "envelope_inner", -1.5, 0.5),
               prop("double", "double_envelope", -0.7, 1.0),
               prop("paper", "paper_pencil", 0.2, 1.0),
               prop("book", "codebook", 0.9, 0.4, "closed"),
               prop("outer2", "envelope_outer", 1.5, 1.0)],
              wall="ochre", trim="wood_dark", floor="wood",
              blocks=[block([0.9, 1.8, 0.5], [3.8, 0.9, -1.5], "wood_dark"), block([0.7, 0.6, 0.7], [-4.1, 0.3, 0.2], "wood")]),
        [D("intro"), D("shen", sfx="paper"),
         choice("分拣信件", "找出要转交中央的信", [
             rnd("先找出外封写着沈雁冰的信", [opt("a", "外封：李先生", icon("mail")), opt("b", "外封：沈雁冰", icon("mail")), opt("c", "外封：王编辑", icon("mail"))], "b", "打开外封，里面还有一个内封"),
             rnd("再找出写着代号的内封", [opt("a", "内封：编辑部", icon("mail")), opt("b", "内封：投稿", icon("mail")), opt("c", "内封：钟英", icon("mail"))], "c"),
         ], picture=eq("double_envelope"), sfx="paper", success="找到了转交中央的信"),
         D("office"),
         mapstep("选择交通路线", "route_prologue",
                 [place("start", "上海", 280, 90), place("drug", "药店交通站", 210, 40), place("check", "检查站", 160, 85, "checkpoint"),
                  place("shop", "杂货店交通站", 120, 125), place("check2", "关卡", 60, 50, "checkpoint"), place("end", "汉口", 40, 120)],
                 [("start", "从上海出发"), ("drug", "绕开检查站，到下一个交通站"), ("shop", "继续沿交通站前进"), ("end", "送到汉口")],
                 wrong="要沿交通站走，避开检查", fail="路线暴露，信件没能送出", success="信件安全送达",
                 help="点击地点或用方向键加 Enter 选择路线，避开检查。地图为示意。"),
         D("lines"),
         choice("分发到交通线", "把信件分到对应的秘密交通线", [
             rnd("寄往广州的信", lines3, "south", "南方线通往广州"),
             rnd("寄往天津的信", lines3, "north", "北方线通往天津、北平"),
             rnd("寄往汉口的信", lines3, "river"),
         ], picture=eq("secret_station"), sfx="paper", success="三条交通线都已分发完毕"),
         D("outro")],
        g, ambience=amb("rain"))

g = Dialogue("courier_civil", li_qiang="李强", zhang_shenchuan="张沈川", huang_shangying="黄尚英")
g.scene("intro",
        N("ch1_01", "1928年秋，周恩来安排李强学习无线电机务、张沈川学习报务，为建立党的秘密电台做准备。"),
        N("ch1_02", "李强原名曾培洪，学过土木工程。他靠外文书籍自学无线电，自己加工零件。", "li_qiang"),
        N("ch1_03", "张沈川化名张燕铭进入上海无线电学校学习，成为党的第一位无线电报务员。", "zhang_shenchuan"),
        N("ch1_06", "据张沈川回忆，1929年他离开国民党电台后，按照李强绘制的线路图，先制成了一台收报机。", "zhang_shenchuan"),
        C("我来帮忙递零件。线路图上的顺序是：电子管、线圈、电容器，最后接上导线。"))
g.scene("station",
        N("ch1_04", "1929年，李强和张沈川在上海建立党的第一座地下电台。"),
        N("ch1_04", "台址设在福康里9号，李强负责机务，张沈川负责报务。"),
        N("ch1_05", "李强、张沈川等人自制的第一套收发报机功率只有50瓦，机器笨重，灵敏度也不高。"),
        N("ch1_09", "为防止暴露，秘密电台的天线要隐蔽架设。"),
        N("ch1_09", "报务员多在邻居入睡后的深夜收发报，以免发报引起电灯闪跳而引人注意。"),
        C("天黑了，邻居们都睡了。我先把天线藏好。"))
g.scene("hk",
        N("ch1_07", "1929年12月，李强和黄尚英携带电台到香港建台。", "huang_shangying"),
        N("ch1_07", "1930年1月，上海台与香港台按约定的波长、呼号和时间准备首次通报。"),
        C("约定的时间到了。我来找香港台的呼号。"))
g.scene("send",
        C("找到了！先抄下对方的电码，再回发过去。"),
        C("发报不能一直不停，要分段发，免得引起注意。"))
g.scene("done",
        N("ch1_07", "1930年1月，上海台与香港台首次通报。上海台报务员是张沈川，香港台报务员是黄尚英。"),
        C("上海和香港，就这样被电波连起来了！"))
g.scene("memorial",
        N("ch1_08", "黄尚英是香港台的报务员。1930年5月他因肺病调回上海，后到杭州治疗，同年病逝，年仅20岁。", "huang_shangying"))
g.scene("outro",
        N("ch1_03", "1930年12月，张沈川在训练班被捕，始终没有暴露身份。", "zhang_shenchuan"),
        N("ch1_02", "李强研制出党的第一批无线电收发报机，1955年当选中国科学院学部委员。", "li_qiang"))

chapter("ch1", "第一章 沪港电波", "1929–1930", "上海、香港",
        stage("ch1_shikumen",
              [char("courier", -3.0, -0.4, "courier_civil"), char("li_qiang", 1.1, -0.5), char("zhang_shenchuan", 2.1, -0.7)],
              [prop("antenna", "antenna", -3.1, 0.2),
               prop("receiver", "receiver_3tube", -2.4, 0.9, "off", depth=0.4, body="#83563a", pixel=0.012),
               radio("transmitter_50w", -1.0, 0.9, "#83563a"),
               prop("phones", "headphones", 0.2, 0.3),
               prop("key", "telegraph_key", 0.3, 1.05, "up"),
               prop("paper", "paper_pencil", 1.1, 1.0),
               prop("lamp", "oil_lamp", 1.6, 0.3, "flicker")],
              wall="blue_wall", trim="brick", floor="wood_dark", ambient="#7a8aa0", ambient_energy=0.6, sun=0.3, lamp=1.8,
              blocks=[block([0.8, 0.7, 0.8], [3.6, 0.35, -1.2], "wood_dark")]),
        [D("intro"),
         choice("组装收报机", "按线路图顺序装上零件", [
             rnd("顺序：电子管、线圈、电容器、导线", [opt("coil", "线圈", part("coil")), opt("tube", "电子管", part("tube")),
                                                opt("wire", "导线", part("wire")), opt("cap", "电容器", part("capacitor"))],
                 ["tube", "coil", "cap", "wire"], wrong="顺序不对，再看看线路图"),
         ], columns=2, width=260, picture_frames=["equipment_receiver_3tube", "off"], picture_done="on",
            props_start=[["receiver", "off"]], props_done=[["receiver", "on"]], success_sfx="repair_done", success="收报机组装完成"),
         D("station"),
         choice("隐蔽架台", "做好隐蔽准备", [
             rnd("天线应该怎样架设？", [opt("a", "架在屋顶最高处，十分显眼", icon("signal")), opt("b", "隐蔽架设，不引人注意", icon("eye"))], "b", "天线藏好了"),
             rnd("什么时候收发报最安全？", [opt("a", "白天邻居都在家时", icon("clock")), opt("b", "邻居入睡后的深夜", icon("clock"))], "b"),
         ], width=270, picture=eq("antenna"), sfx="switch", success="电台准备就绪"),
         D("hk", music=TENSE),
         tuning("寻找香港台", "按约定波长找到香港台", "香港台", 55, 10, [(25, "商台"), (82, "杂台")]),
         D("send"),
         morse("沪港通报", "抄收香港台电码并回发", ["12"], ["2", "3", "5"], level=1, stealth=True),
         build("lookup", "译出回电", "翻阅密本译出香港台的回电", "已收到", pages=2, per=4, seed=1),
         D("done", music=CALM),
         D("memorial", stage="memorial", music=END, ambience="", place="纪念"),
         D("outro", stage="main", music=CALM, ambience=amb("night"))],
        g, ambience=amb("night"), table="b", tone=650, stages={"memorial": memorial("huang_shangying")})
