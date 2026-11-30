#!/usr/bin/env python3
"""Build the bundled selections from local Project Gutenberg UTF-8 source files."""

import argparse
import codecs
import hashlib
import json
import re
from pathlib import Path

from books_additional_selections import SELECTIONS, quiz

RESOURCES = Path(__file__).resolve().parents[1] / "Packages/ZippCore/Sources/ZippCore/Resources"
LIBRARY = RESOURCES / "reading_library.json"
MANIFEST = RESOURCES / "books_manifest.json"
COPYRIGHT = {
    "editionCutoff": 1930,
    "rightsCheckedOn": "2026-11-30",
    "sources": {
        "CN": "https://wb.flk.npc.gov.cn/flfg/PDF/3d00c03d87cf4863878081a3e1b54638.pdf",
        "US": "https://www.copyright.gov/circs/circ38b.pdf",
        "sourceTerms": "https://www.gutenberg.org/policy/license.html",
    },
}


def questions(entries):
    result = []
    for index, (prompt, choices) in enumerate(entries):
        position = (len(prompt) + index) % 4
        answers = list(choices[1:])
        answers.insert(position, choices[0])
        result.append({"prompt": prompt, "answers": answers, "correctIndex": position})
    return result


# Chapter boundaries are literal headings or unique lines of the original.
# Dates for ancient titles are approximate or based on the oldest known printed edition.
BOOKS = (
    ("austen-pride", "Pride and Prejudice", "Jane Austen", 1817, "1813", 1342, "english", False, None, (
        ("first-chapter", "Chapter I", r"^It is a truth universally acknowledged, that a single man in possession",
         r"^CHAPTER II\.", (
            quiz("Who has rented Netherfield Park?", "Mr. Bingley", "Mr. Darcy", "Mr. Bennet", "Mr. Collins"),
            quiz("Why does Mrs. Bennet want her husband to visit the new tenant?", "She hopes he might marry one of their daughters.", "She wants to sell him their house.", "She needs his advice on the park.", "She wants him to settle a dispute."),
            quiz("Which daughter does Mr. Bennet single out for her quickness?", "Elizabeth", "Lydia", "Mary", "Jane"),
         )),
    )),
    ("doyle-holmes", "The Adventures of Sherlock Holmes", "Arthur Conan Doyle", 1930, "1892", 1661, "english", False, None, (
        ("bohemia", "A Scandal in Bohemia", r"^I\. A SCANDAL IN BOHEMIA[ \t]*$", r"^II\. THE RED-HEADED LEAGUE[ \t]*$", (
            quiz("What does the King of Bohemia want Holmes to recover?", "A photograph of the king and Irene Adler", "A letter from Watson", "A stolen ring", "A copy of a will"),
            quiz("Who calls out good night to Holmes in the guise of a young man?", "Irene Adler", "Watson", "The king", "Godfrey Norton"),
            quiz("What does Irene leave behind with her letter?", "A separate portrait of herself", "A signed treaty", "A book of telegrams", "A duplicate royal ring"),
        )),
    )),
    ("sunzi-giles", "The Art of War", "Sunzi", -496, "ancient original; 1910 English translation", 132, "english", False, ("Lionel Giles", 1958), (
        ("laying-plans", "Laying Plans", r"^Chapter I\. LAYING PLANS[ \t]*$", r"^Chapter II\. WAGING WAR[ \t]*$", (
            quiz("How many constant factors does the chapter list?", "Five", "Three", "Seven", "Nine"),
            quiz("What is one component of the factor called Heaven?", "The succession of the seasons", "The size of the treasury", "The arrangement of troops in ranks", "The ruler's choice of generals"),
            quiz("What does the successful general do before battle?", "Makes many calculations.", "Waits for the opponent's permission.", "Announces every plan publicly.", "Ignores the relative conditions."),
        )),
    )),
    ("aurelius-meditations", "Meditations", "Marcus Aurelius", 180, "ancient original; 1634 English translation", 2680, "english", False, ("Meric Casaubon", 1671), (
        ("first-book", "The First Book", r"^THE FIRST BOOK[ \t]*$", r"^THE SECOND BOOK[ \t]*$", (
            quiz("How is the first book largely organized?", "Around what the author learned from others", "Around the route of a military campaign", "Around the history of the Roman calendar", "Around a debate between two fictional speakers"),
            quiz("What does Marcus say he learned from his grandfather Verus?", "Meekness and an even temper", "How to make public speeches", "The art of navigation", "How to manage a vineyard"),
            quiz("Which quality does Marcus associate with his mother?", "Giving freely", "Winning athletic contests", "Collecting precious objects", "Pursuing public office"),
        )),
    )),
    ("shelley-frankenstein", "Frankenstein", "Mary Wollstonecraft Shelley", 1851, "no later than the 1831 revised edition", 84, "english", False, None, (
        ("first-chapter", "Chapter 1", r"^I am by birth a Genevese", r"^Chapter 2[ \t]*$", (
            quiz("How does Victor identify himself at the start of the chapter?", "As Genevese by birth", "As born in London", "As a native of Paris", "As a farmer from Ireland"),
            quiz("What happens to Beaufort before Victor's father takes Caroline into his care?", "Beaufort falls ill and dies.", "Beaufort becomes a judge.", "Beaufort remarries.", "Beaufort returns to Geneva with a fortune."),
            quiz("Where does Victor's mother encounter the young Elizabeth?", "In the household of an Italian peasant family", "At a school in Geneva", "On a ship crossing the Atlantic", "With relatives in Scotland"),
        )),
    )),
    ("fitzgerald-gatsby", "The Great Gatsby", "F. Scott Fitzgerald", 1940, "1925", 64317, "english", False, None, (
        ("first-chapter", "Chapter I", r"^In my younger and more vulnerable years", r"^[ \t]*II[ \t]*$", (
            quiz("What does Nick's father ask him to remember before criticizing others?", "Other people have not had the same advantages.", "Everyone should move to the East.", "Family stories are always unreliable.", "Money never influences judgment."),
            quiz("Which area does Nick say he lives in?", "West Egg", "East Egg", "Manhattan", "Louisville"),
            quiz("What does Gatsby reach toward at the end?", "A distant green light", "A passing train", "A garden lantern by his feet", "A letter delivered by boat"),
        )),
    )),
    ("dickens-carol", "A Christmas Carol", "Charles Dickens", 1870, "1843", 46, "english", False, None, (
        ("marley", "Marley's Ghost", r"^STAVE I:[ \t]+MARLEY'S GHOST[ \t]*$", r"^STAVE II:[ \t]+THE FIRST OF THE THREE SPIRITS[ \t]*$", (
            quiz("What was Jacob Marley's relationship to Scrooge in life?", "He was Scrooge's business partner.", "He was Scrooge's schoolmaster.", "He was Scrooge's brother.", "He was Scrooge's landlord."),
            quiz("What hangs from Marley's chain?", "Cash-boxes, keys and other things tied to his business", "Frost-covered bells and silver cups", "Feathers, flowers and ribbons", "Tools from a woodworker's shop"),
            quiz("How many spirits does Marley say will visit Scrooge?", "Three", "One", "Two", "Seven"),
        )),
    )),
    ("wells-time", "The Time Machine", "H. G. Wells", 1946, "1895", 35, "english", False, None, (
        ("introduction", "Introduction", r"^The Time Traveller \(for so it will be convenient to speak of him\)", r"^[ \t]*II\.[ \t]*$", (
            quiz("Which dimension does the Time Traveller discuss in addition to the three spatial dimensions?", "Time", "Temperature", "Sound", "Weight"),
            quiz("When explaining the limits of physical drawings, what does the Time Traveller say has no thickness?", "A mathematical line", "A brass machine", "A sheet of paper", "A wall clock"),
            quiz("Where does the Time Traveller invite his guests after discussing the theory?", "His laboratory", "His garden", "A lecture hall", "A railway station"),
        )),
    )),
    ("luxun-dawn", "朝花夕拾", "鲁迅", 1936, "1928", 25271, "chinese", True, None, (
        ("a-chang", "阿长与《山海经》", r"^阿長與山海經[ \t]*$", r"^《二十四孝圖》[ \t]*$", (
            quiz("谁最终给童年的叙述者买来有图的《山海经》？", "阿长", "父亲", "远房叔祖", "邻家的孩子"),
            quiz("为什么这份礼物让叙述者格外惊喜？", "别人未能给他买到，阿长却办到了。", "里面夹着别人遗失的钱。", "这是叙述者所写的书。", "礼物是从未见过的乐器。"),
            quiz("得到这本书后，叙述者对阿长的态度发生什么变化？", "重新生出敬意。", "开始疏远她。", "对她的看法毫无变化。", "只因为书价而责怪她。"),
        )),
        ("preface", "小引", r"^小引[ \t]*$", r"^狗·貓·鼠[ \t]*$", (
            quiz("收入集中的旧稿原先用过什么总题目？", "旧事重提", "故事新编", "且介亭杂文", "花边文学"),
            quiz("作者说自己写这些文字时，境况怎样？", "先后有停顿和变动。", "始终在同一间书房。", "一直在海上旅行。", "全写于同一个下午。"),
            quiz("作者在小引里谈到哪一件事？", "回忆中的旧事受眼前境况影响。", "如何绘制花卉图谱。", "书名来自朋友的一首新诗。", "一组游记如何按路线排次。"),
        )),
    )),
    ("luxun-call", "呐喊", "鲁迅", 1936, "1923", 27166, "chinese", False, None, (
        ("kong-yiji", "孔乙己", r"^[ \t]+孔乙己[ \t]*$", r"^[ \t]*我到現在終[於于]沒有見——大約孔乙己的確死了。[ \t]*$", (
            quiz("孔乙己在酒店里有什么特别之处？", "站着喝酒却穿长衫。", "穿短衣却总在内室。", "每天只喝茶。", "总由老板请客。"),
            quiz("掌柜后来提起孔乙己还欠多少钱？", "十九个钱", "九个钱", "一百个钱", "两吊钱"),
            quiz("叙述者最终如何得知孔乙己的结局？", "久未见到他，根据已有迹象推测。", "亲眼看见了他的葬礼。", "收到家属寄来的信。", "由酒店账簿记载的日期得知。"),
        )),
    )),
    ("three-kingdoms", "三国演义", "罗贯中", 1400, "1522 surviving edition; traditionally attributed", 23950, "chinese", False, None, (
        ("peach-garden", "第一回 宴桃园豪杰三结义", r"^第一回：宴桃園[^\n]*$", r"^第二回：張翼德", (
            quiz("刘备、关羽和张飞在何处结义？", "桃园", "古寺", "军营", "渡口"),
            quiz("结义时三人发愿如何相待？", "同心协力，共救危难。", "各自离乡，互不往来。", "经营同一家酒馆。", "比试武艺，分出高低。"),
            quiz("张世平和苏双给义军筹备提供了什么？", "马匹等资助", "海船", "城池", "印章"),
        )),
    )),
    ("water-margin", "水浒传", "施耐庵", 1365, "Ming dynasty print; traditionally attributed", 23863, "chinese", False, None, (
        ("demons", "楔子 洪太尉误走妖魔", r"^楔子\s+張天師[^\n]*$", r"^第一回\s+王教頭", (
            quiz("朝廷派洪太尉去延请张天师，缘由是什么？", "瘟疫流行", "要给皇子授课", "边境发生叛乱", "道观发生火灾"),
            quiz("洪太尉在伏魔殿中做了什么？", "执意打开封闭之处。", "替住持修缮门窗。", "把天师画像带去京城。", "读完封印后立即离开。"),
            quiz("伏魔殿被打开以后发生了什么？", "被镇封的魔君逃散。", "忽然下起大雪。", "朝廷的军队进殿。", "殿中留下了一批新经书。"),
        )),
    )),
    ("journey-west", "西游记", "吴承恩", 1582, "1592 surviving printed edition; traditionally attributed", 23962, "chinese", False, None, (
        ("stone-monkey", "第一回 灵根育孕源流出", r"^第一回\s+靈根[^\n]*$", r"^第二回\s+悟徹", (
            quiz("第一个进入水帘后洞穴的是谁？", "石猴", "老猿", "樵夫", "东海龙王"),
            quiz("群猴最初对能安全进出瀑布的人作了什么承诺？", "拜他为王", "让他独住在山顶", "为他造一条船", "把采来的果实送到海边"),
            quiz("美猴王为什么决定出海访道？", "担忧衰老和死亡，想寻长生之道。", "想买一支新兵器。", "打算寻找另一处果园。", "替樵夫送信。"),
        )),
    )),
    ("liaozhai", "聊斋志异", "蒲松龄", 1715, "1766 earliest printed edition", 51828, "chinese", False, None, (
        ("city-god", "考城隍", r"^〈考城隍〉[ \t]*$", r"^〈耳中人〉[ \t]*$", (
            quiz("宋公在梦中被请去做什么？", "赴考", "办丧礼", "修城墙", "劝人捐粮"),
            quiz("宋公为何请求推迟到任？", "要奉养老母。", "与张生约好一同远行。", "自己还要赶考。", "想先处理遗产。"),
            quiz("宋公推迟到任期间，由谁暂代？", "张生", "宋公的乡邻", "来访的道士", "书院先生"),
        )),
    )),
    ("historian-records", "史记", "司马迁", -87, "early first century BCE", 24226, "chinese", False, None, (
        ("five-emperors", "五帝本纪", r"^史記 五帝本紀[ \t]*$", r"^史記 夏本紀[ \t]*$", (
            quiz("文中说黄帝名叫什么？", "轩辕", "重华", "放勋", "文命"),
            quiz("尧准备选择继承人时，接受了四岳推荐的谁？", "舜", "鲧", "夔", "伯夷"),
            quiz("舜命谁继续治理水土？", "禹", "放齐", "羲和", "龙"),
        )),
    )),
    ("world-tales", "世说新语", "刘义庆", 444, "fifth century", 24047, "chinese", False, None, (
        ("virtuous-conduct", "德行第一", r"^德行第一[ \t]*$", r"^言語第二[ \t]*$", (
            quiz("陈仲举到豫章后，坚持先拜访谁？", "徐孺子", "黄叔度", "华子鱼", "郭林宗"),
            quiz("郭林宗以万顷深水形容谁的器度？", "黄叔度", "钟士季", "徐孺子", "王长史"),
            quiz("谁说自己久久不见黄叔度，鄙吝之心就会再起？", "周子居", "陈元方", "王安期", "管宁"),
        )),
    )),
    ("red-chamber", "红楼梦", "曹雪芹", 1763, "1791 printed edition; chapter from first 80", 24264, "chinese", False, None, (
        ("first-chapter", "第一回 甄士隐梦幻识通灵", r"^第一回\s+甄士隱[^\n]*$", r"^第二回\s+賈夫人", (
            quiz("开篇的石头最初因何被炼成？", "女娲炼石补天。", "工匠造桥。", "僧人为寺院雕碑。", "皇帝命人修城。"),
            quiz("英莲是在何时走失的？", "元宵看灯时", "上巳踏青时", "端午赛舟时", "清明祭扫时"),
            quiz("后来什么事烧毁了甄家的房屋？", "葫芦庙失火。", "街坊点燃了麦场。", "道人误烧书信。", "雷击烧毁了官仓。"),
        )),
    )),
    ("scholars", "儒林外史", "吴敬梓", 1754, "1803 earliest surviving printed edition", 24032, "chinese", False, None, (
        ("wang-mian", "第一回 说楔子敷陈大义", r"^第一回\s+說楔子[^\n]*$", r"^第十二回\s+名士", (
            quiz("母亲为什么让年幼的王冕出去放牛？", "家里无力继续供他读书。", "他打算承包牛市。", "县官派人征用学堂。", "先生要他练习骑术。"),
            quiz("王冕受到什么景物启发，开始练习画荷花？", "雨后池里的荷叶与荷花", "一幅商人带来的名画", "母亲衣裳上的刺绣", "京城戏台上的布景"),
            quiz("听闻朝廷要征聘他时，王冕去了哪里？", "会稽山", "京城官署", "山东学堂", "海边渔村"),
        )),
    )),
)

BASELINE = {
    "henry-selected": (2776, 1910, "1906", "The Four Million"),
    "alice-selected": (11, 1898, "1865", "Alice's Adventures in Wonderland"),
}


def source_text(path):
    # Several mirrors cap transfers at a byte range. A selected chapter is
    # accepted only if its complete final boundary is present in that range.
    decoder = codecs.getincrementaldecoder("utf-8-sig")()
    data = decoder.decode(path.read_bytes(), final=False)
    return data.replace("\r\n", "\n")


def selection(text, number, key, opening, closing):
    start = re.search(opening, text, re.M)
    if start is None:
        raise ValueError(f"{number}/{key}: missing opening boundary {opening}")
    start_at = start.start() if number in {1342, 84, 64317, 35} and key in {"first-chapter", "introduction"} else start.end()
    end = re.search(closing, text[start.end():], re.M)
    if end is None:
        raise ValueError(f"{number}/{key}: missing final boundary {closing}")
    end_at = start.end() + (end.end() if key == "kong-yiji" else end.start())
    excerpt = text[start_at:end_at]
    if number == 1342:
        excerpt = re.sub(r"(?ms)^\[Illustration(?:[^\[\]]|\[[^\[\]]*\])*\][ \t]*\n?", "", excerpt)
    if number == 132:
        excerpt = re.sub(r"(?ms)^\[[0-9]+\] .*", "", excerpt)
        excerpt = re.sub(r"(?ms)^[ \t]*\[[^\[\]]*\][ \t]*\n", "", excerpt)
    if number == 27166:
        excerpt = re.sub(r"[ぁ-ゖ]", "", excerpt)
        # This edition inserts blank lines between soft wraps.
        excerpt = re.sub(r"(?<=[^\s。！？”」』!?])(?:\n[ \t]*\n)+[ \t]*(?=\S)", "", excerpt)
    if number == 24264:
        excerpt = re.sub(r"(?m)^-{5,}[ \t]*$", "", excerpt)
    if number == 24226:
        excerpt = re.split(r"(?m)^[ \t\u3000]*【索隱述贊】", excerpt)[0]
        # Restore legacy private-use glyphs using the cited printed editions.
        excerpt = excerpt.translate(str.maketrans({"\ue771": "稚", "\ue0f4": "藝", "\ue4d1": "刊", "\ue1ef": "襃"}))
    return excerpt


def normalize(text, language):
    lines = []
    for paragraph in re.split(r"\n[ \t\u3000]*\n", text.strip()):
        if language == "english":
            line = " ".join(paragraph.split())
        else:
            parts = re.split(r"\n(?=[ \t\u3000]+\S)", paragraph)
            line = "\n\n".join("".join(part.splitlines()).strip() for part in parts)
        if line.strip():
            lines.append(line)
    return "\n\n".join(lines)


def digest(text):
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def encode(value):
    return json.dumps(value, ensure_ascii=False, indent=2) + "\n"


def provenance(book, number, death, edition, source_title, translation, boundaries):
    path = "/".join([*str(number)[:-1], str(number), f"{number}-0.txt"])
    return {
        "id": book["id"], "title": book["title"], "author": book["author"],
        "authorDeathYear": death,
        "approximateDeathYear": book["id"] in {
            "sunzi-giles", "three-kingdoms", "water-margin", "journey-west",
            "historian-records", "red-chamber",
        },
        "edition": edition, "sourceTitle": source_title,
        "gutenbergEdition": number,
        "catalog": f"https://www.gutenberg.org/ebooks/{number}",
        "sourceText": f"https://gutenberg.pglaf.org/{path}",
        "sourceMirror": f"https://www.mirrorservice.org/sites/ftp.ibiblio.org/pub/docs/books/gutenberg/{path}",
        "translator": None if translation is None else {
            "name": translation[0], "deathYear": translation[1],
        },
        "chapters": [
            {"id": chapter["id"], "title": chapter["title"],
             "start": bounds[0], "end": bounds[1], "textSHA256": digest(chapter["text"])}
            for chapter, bounds in zip(book["chapters"], boundaries, strict=True)
        ],
    }


def build(source_directory):
    existing = {book["id"]: book for book in json.loads(LIBRARY.read_text())}
    books = []
    sources = []
    for key, (number, death, edition, source_title) in BASELINE.items():
        book = existing[key]
        book.update(language="english", isFreeTier=True)
        books.append(book)
        boundaries = [(chapter["title"], "End of original story or chapter") for chapter in book["chapters"]]
        sources.append(provenance(book, number, death, edition, source_title, None, boundaries))

    for key, title, author, death, edition, number, language, free, translation, selections in BOOKS:
        original = source_text(source_directory / f"pg-{number}.txt")
        chapters = []
        boundaries = []
        for chapter_key, chapter_title, opening, closing, quiz_items in (*selections, *SELECTIONS[key]):
            excerpt = selection(original, number, chapter_key, opening, closing)
            chapter_text = normalize(excerpt, language)
            if len(chapter_text) < 150 or re.search(r"[\ue000-\uf8ff\ufffd]|\bIllustration:|GUTENBERG", chapter_text):
                raise ValueError(f"{number}/{chapter_key}: invalid or contaminated passage")
            attribution = f"{author} · {title}"
            if translation is not None:
                attribution += f" · translated by {translation[0]}"
            chapters.append({"id": f"{key}-{chapter_key}", "title": chapter_title,
                             "attribution": attribution, "text": chapter_text,
                             "questions": questions(quiz_items)})
            boundaries.append((opening, closing))
        book = {"id": key, "title": title, "author": author, "language": language,
                "isFreeTier": free, "chapters": chapters}
        books.append(book)
        sources.append(provenance(book, number, death, edition, title, translation, boundaries))
    serialized = encode(books)
    LIBRARY.write_text(serialized, encoding="utf-8")
    MANIFEST.write_text(encode(dict(COPYRIGHT, librarySHA256=digest(serialized), books=sources)), encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source_directory", type=Path)
    build(parser.parse_args().source_directory)
