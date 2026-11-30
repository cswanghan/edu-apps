"""Additional original-chapter boundaries and app-authored comprehension questions."""


def quiz(prompt, correct, *distractors):
    return prompt, (correct, *distractors)


SELECTIONS = {
    "austen-pride": (
        ("chapter-2", "Chapter II", r"^CHAPTER II\.[ \t]*$", r"^CHAPTER III\.", (
            quiz("What had Mr. Bennet already done by the time he tells his family?", "Visited Mr. Bingley", "Written to Mr. Darcy", "Sold his carriage", "Sent for a doctor"),
            quiz("Which daughter is scolded for coughing?", "Kitty", "Jane", "Elizabeth", "Mary"),
            quiz("How does Lydia distinguish herself among her sisters?", "She is the youngest and the tallest.", "She is the oldest and the shortest.", "She is the first to marry.", "She is the only one who will attend the next ball."),
        )),
        ("chapter-3", "Chapter III", r"^CHAPTER III\.[ \t]*$", r"^CHAPTER IV\.", (
            quiz("How is Bingley received at the assembly?", "The company finds him friendly and agreeable.", "The company shuns him for being quiet.", "He is turned away from the assembly.", "Guests mistake him for a servant."),
            quiz("With whom does Mr. Bingley dance twice?", "Jane Bennet", "Lydia Bennet", "Mrs. Bennet", "Charlotte Lucas"),
            quiz("How does Darcy react when Bingley suggests dancing with Elizabeth?", "He refuses to ask her.", "He immediately asks her for the next dance.", "He answers by inviting her to dinner.", "He says he already promised Elizabeth the next dance."),
        )),
    ),
    "doyle-holmes": (
        ("red-headed-league", "The Red-Headed League", r"^II\. THE RED-HEADED LEAGUE[ \t]*$", r"^III\. A CASE OF IDENTITY[ \t]*$", (
            quiz("What is Jabez Wilson paid to copy?", "An encyclopedia", "A bank ledger", "The minutes of a club", "A railway timetable"),
            quiz("What allows the criminals to dig undisturbed?", "Wilson is away from the pawnshop at the League.", "The bank manager joins them.", "The police close off the street.", "The building is abandoned."),
            quiz("What place do the criminals mean to break into?", "A bank vault", "A museum storeroom", "Wilson's apartment", "Watson's surgery"),
        )),
        ("case-of-identity", "A Case of Identity", r"^III\. A CASE OF IDENTITY[ \t]*$", r"^IV\. THE BOSCOMBE VALLEY MYSTERY[ \t]*$", (
            quiz("Who asks Holmes to find Hosmer Angel?", "Mary Sutherland", "Irene Adler", "Mrs. Hudson", "Lestrade"),
            quiz("Where does Hosmer Angel disappear on the wedding day?", "From the carriage headed for the church", "From the railway platform", "From a restaurant table", "From the bride's drawing room"),
            quiz("Whom does Holmes identify as the man pretending to be Hosmer Angel?", "James Windibank", "John Clay", "Godfrey Norton", "Dr. Watson"),
        )),
    ),
    "sunzi-giles": (
        ("waging-war", "Waging War", r"^Chapter II\. WAGING WAR[ \t]*$", r"^Chapter III\. ATTACK BY STRATAGEM[ \t]*$", (
            quiz("What happens to a state's resources when a war drags on?", "They become strained.", "They consistently increase.", "They become unnecessary.", "They are immediately replenished by merchants."),
            quiz("Whose provisions does the wise general make use of?", "The enemy's provisions", "Only supplies sent from the capital", "Only supplies raised by allied merchants", "None during a campaign"),
            quiz("How should captured soldiers be treated?", "Kindly", "As diplomats", "As rival commanders", "As though they had not surrendered"),
        )),
        ("attack-by-stratagem", "Attack by Stratagem", r"^Chapter III\. ATTACK BY STRATAGEM[ \t]*$", r"^Chapter IV\. TACTICAL DISPOSITIONS[ \t]*$", (
            quiz("What does Sunzi consider the highest skill?", "Subduing the enemy without fighting", "Winning the most individual duels", "Taking the most volunteers", "Building the longest siege wall"),
            quiz("Which course does he reserve as a last resort?", "Besieging walled cities", "Frustrating the opponent's plans", "Separating the enemy's allies", "Knowing when to fight"),
            quiz("Who need not fear the result of many battles, according to the closing advice?", "Someone who knows both the enemy and themselves", "Someone who knows only themselves", "Someone with no knowledge of either side", "Someone who avoids learning about the enemy"),
        )),
    ),
    "aurelius-meditations": (
        ("second-book", "The Second Book", r"^THE SECOND BOOK[ \t]*$", r"^THE THIRD BOOK[ \t]*$", (
            quiz("What does the opening reflection say Marcus has received from the gods and put off using?", "An appointed opportunity", "A ceremonial gift", "A place in the senate", "A hidden treasure"),
            quiz("What image describes the life of man toward the end of the book?", "A warfare and a stranger's pilgrimage", "An uninterrupted holiday", "An eternal banquet", "A statue left unfinished"),
            quiz("What does the final reflection present as a guide through life?", "Philosophy", "Luxury", "Public spectacle", "Physical strength"),
        )),
        ("third-book", "The Third Book", r"^THE THIRD BOOK[ \t]*$", r"^THE FOURTH BOOK[ \t]*$", (
            quiz("Why should a person act promptly besides having less life left each day?", "The ability to understand and judge may fail before death.", "The seasons are getting shorter.", "Other people will decide what they may read.", "Public offices all end at a fixed age."),
            quiz("Which familiar natural process illustrates beauty that accompanies change?", "Ripe figs opening", "A potter glazing a jar", "A gull building a nest", "A tree struck by lightning"),
            quiz("Which physician is named as someone who treated others and eventually died himself?", "Hippocrates", "Heraclitus", "Democritus", "Socrates"),
        )),
    ),
    "shelley-frankenstein": (
        ("chapter-2", "Chapter 2", r"^Chapter 2[ \t]*$", r"^Chapter 3[ \t]*$", (
            quiz("Who is Victor's school friend and companion?", "Henry Clerval", "Robert Walton", "Alphonse Frankenstein", "Ernest Frankenstein"),
            quiz("Whose book does Victor discover while confined indoors by the weather?", "Cornelius Agrippa's", "Milton's", "Shakespeare's", "Newton's"),
            quiz("What does a lightning strike destroy before Victor's eyes?", "An oak tree", "A stone bridge", "The kitchen", "A carriage"),
        )),
        ("chapter-3", "Chapter 3", r"^Chapter 3[ \t]*$", r"^Chapter 4[ \t]*$", (
            quiz("Which illness does Victor's mother contract after attending Elizabeth?", "Scarlet fever", "Smallpox", "Influenza", "Cholera"),
            quiz("Where does Victor go to study?", "Ingolstadt", "Paris", "Oxford", "London"),
            quiz("Who encourages Victor to pursue modern chemistry?", "Professor Waldman", "Henry Clerval", "Robert Walton", "Ernest Frankenstein"),
        )),
    ),
    "fitzgerald-gatsby": (
        ("chapter-2", "Chapter II", r"^[ \t]*II[ \t]*$\n(?:[ \t]*\n)+(?=About halfway)", r"^[ \t]*III[ \t]*$", (
            quiz("What looks out over the valley of ashes?", "Eyes painted on a billboard", "A lighthouse", "A clock tower", "A row of stained-glass windows"),
            quiz("Who is Myrtle's husband?", "George Wilson", "Tom Buchanan", "Nick Carraway", "Jay Gatsby"),
            quiz("What does Tom do after Myrtle repeatedly says Daisy's name?", "He strikes Myrtle and breaks her nose.", "He reads an address aloud.", "He asks Nick to drive them home.", "He leaves the room without speaking."),
        )),
        ("chapter-3", "Chapter III", r"^[ \t]*III[ \t]*$\n(?:[ \t]*\n)+(?=There was music)", r"^[ \t]*IV[ \t]*$", (
            quiz("How does Nick come to attend Gatsby's party?", "Gatsby sends him an invitation.", "Jordan fetches him from East Egg.", "Tom gives him a ticket.", "He is asked to deliver supplies."),
            quiz("What surprises the man in Gatsby's library?", "The books are real.", "The walls are covered in maps.", "The shelves are empty.", "The books are written by Gatsby."),
            quiz("How does Nick learn he has been speaking to Gatsby?", "The man introduces himself during their conversation.", "The orchestra identifies Gatsby before the dance.", "Jordan introduces him an hour later.", "A servant reads Gatsby's name off an envelope."),
        )),
    ),
    "dickens-carol": (
        ("past", "The First of the Three Spirits", r"^STAVE II:[^\n]*$", r"^STAVE III:", (
            quiz("Who was Scrooge's employer in his youth?", "Fezziwig", "Bob Cratchit", "Marley", "Fred"),
            quiz("Who comes to take young Scrooge home from school?", "His sister Fan", "His uncle", "His neighbor", "His future partner"),
            quiz("Why does Belle say she releases Scrooge from their engagement?", "Money has displaced her in his affections.", "Her family is moving abroad.", "Scrooge is leaving to join the army.", "She found out he is already married."),
        )),
        ("present", "The Second of the Three Spirits", r"^STAVE III:[^\n]*$", r"^STAVE IV:", (
            quiz("Whose Christmas dinner does Scrooge see in a modest home?", "The Cratchit family's", "Fezziwig's family's", "Belle's family's", "Marley's family's"),
            quiz("Who uses a little crutch at the Cratchits' home?", "Tiny Tim", "Peter Cratchit", "Bob Cratchit", "Martha Cratchit"),
            quiz("What are the names of the two children revealed by the Spirit?", "Ignorance and Want", "Pride and Envy", "Hope and Fear", "Peace and Plenty"),
        )),
    ),
    "wells-time": (
        ("chapter-2", "The Machine", r"^[ \t]*II\.[ \t]*$", r"^[ \t]*III\.[ \t]*$", (
            quiz("What does the Time Traveller show the group after the model demonstration?", "The larger machine in his laboratory", "A diary from the future", "A room full of interchangeable models", "A method for making photographs move"),
            quiz("Which object does the Psychologist use to start the model?", "A lever", "A watch", "A switch on the wall", "A hammer"),
            quiz("What happens to the small experimental model?", "It vanishes from view.", "It begins to smoke.", "It bursts into pieces.", "It counts backward aloud."),
        )),
        ("chapter-3", "The Time Traveller Returns", r"^[ \t]*III\.[ \t]*$", r"^[ \t]*IV\.[ \t]*$", (
            quiz("What is the Time Traveller like when he appears at the next dinner?", "Dirty, pale and limping", "Formally dressed and relaxed", "Disguised as a stranger", "Already seated with a plate of food"),
            quiz("What does he ask for before telling his story?", "Something to eat", "A working clock", "A copy of the newspaper", "A carriage to the station"),
            quiz("What does he say about his theory before telling them his story?", "That he intends to tell the story without arguing about it.", "That he only wants to tell the story to Filby.", "That he will show the machine instead of speaking.", "That he will only offer a few minutes of notes."),
        )),
    ),
    "luxun-dawn": (
        ("five-festivities", "五猖会", r"^五猖會[ \t]*$", r"^無常[ \t]*$", (
            quiz("出发看会前，父亲给孩子出了什么任务？", "背《鉴略》", "临一幅书法", "打一桶水", "给亲戚写信"),
            quiz("孩子完成父亲交代的事后，父亲怎么说？", "可以去看会了。", "明天才能去。", "要把书带去会上。", "把背好的书交给先生。"),
            quiz("背书之后，叙述者看会的心情发生什么变化？", "兴致减退。", "比原来更兴奋。", "兴致毫无变化。", "决定今后主持这样的会。"),
        )),
    ),
    "luxun-call": (
        ("small-incident", "一件小事", r"^[ \t]*一件小事[ \t]*$", r"^[ \t]*一九二[○〇]年七月。", (
            quiz("当老妇人被带倒后，叙述者原先想怎么办？", "催车夫继续赶路。", "马上请医生来看。", "让老妇人上车同行。", "请车夫回去取药。"),
            quiz("车夫怎样处置这件事？", "扶老妇人走向巡警分驻所。", "先把乘客送到目的地。", "叫别的车夫赶走她。", "把她交给商贩。"),
            quiz("回忆这件事，叙述者得到怎样的感受？", "惭愧，并受到自省的激励。", "后悔没有多乘一段路。", "认为自己当时处理得很完美。", "认定此事早已毫无意义。"),
        )),
        ("comedy-of-ducks", "鸭的喜剧", r"^[ \t]*鴨的喜劇[ \t]*$", r"^[ \t]*一九二[二三]年[一二三四五六七八九十]+月[^\n]*", (
            quiz("故事中的爱罗先珂对当地春天有什么感受？", "太寂寞，缺少熟悉的蛙声。", "太热，听不见鸟鸣。", "日照过长，常常不能入睡。", "雨太多，无法出门。"),
            quiz("养在池里的蝌蚪后来怎么了？", "被小鸭吃了。", "都长成青蛙叫了起来。", "被猫带到屋里。", "从水道游到河中。"),
            quiz("题目中的喜剧主要属于谁？", "吃到蝌蚪的小鸭", "盼着蛙声的客人", "卖蝌蚪的商人", "管理花园的园丁"),
        )),
    ),
    "three-kingdoms": (
        ("chapter-2", "第二回 张翼德怒鞭督邮", r"^第二回：張翼德[^\n]*$", r"^第三回：議溫明", (
            quiz("督邮到安喜县时，刘备在任什么职？", "县尉", "太守", "皇帝", "尚书"),
            quiz("谁把督邮捆住鞭打？", "张飞", "关羽", "刘备", "袁绍"),
            quiz("谁想征召外镇军队入京对付宦官？", "何进", "孙坚", "张角", "陶谦"),
        )),
        ("chapter-3", "第三回 馈金珠李肃说吕布", r"^第三回：議溫明[^\n]*$", r"^第四回：廢漢帝", (
            quiz("谁先在席间反对董卓的废立主张？", "丁原", "吕布", "李肃", "袁术"),
            quiz("董卓派谁去招揽吕布？", "李肃", "曹操", "孙坚", "王允"),
            quiz("在送给吕布的礼物中，有哪一匹名马？", "赤兔马", "的卢马", "白龙马", "乌骓马"),
        )),
    ),
    "water-margin": (
        ("chapter-1", "第一回 王教头私走延安府", r"^第一回\s+王教頭[^\n]*$", r"^第二回\s+史大郎", (
            quiz("谁因善踢蹴鞠受到贵人的赏识？", "高俅", "王进", "史进", "朱武"),
            quiz("新任高太尉寻衅后，王进和谁一同逃走？", "母亲", "兄长", "妻子", "史太公"),
            quiz("王进在史家庄教谁练习武艺？", "史进", "高俅", "杨春", "陈达"),
        )),
        ("chapter-2", "第二回 鲁提辖拳打镇关西", r"^第二回\s+史大郎[^\n]*$", r"^第三回\s+趙員外", (
            quiz("鲁提辖听见谁诉说遭郑屠欺负？", "金翠莲父女", "史进一家", "寺庙的住持", "马市的商人"),
            quiz("鲁提辖为谁争取时间离开当地？", "金翠莲父女", "郑屠的徒弟", "府衙的衙役", "路过的货郎"),
            quiz("鲁提辖打死的郑屠有什么绰号？", "镇关西", "九纹龙", "小霸王", "病大虫"),
        )),
    ),
    "journey-west": (
        ("chapter-2", "第二回 悟彻菩提真妙理", r"^第二回\s+悟徹[^\n]*$", r"^第三回\s+四海", (
            quiz("悟空如何理解祖师打他三下、背手走开的暗示？", "三更时从后门前去。", "三日后从正门告别。", "去练三招棍法。", "先帮其他弟子担三桶水。"),
            quiz("悟空学的是几般地煞变化？", "七十二般", "三十六般", "一百零八般", "十八般"),
            quiz("回到花果山后，悟空与哪个侵扰猴群的对手交战？", "混世魔王", "东海龙王", "太白金星", "哪吒"),
        )),
        ("chapter-3", "第三回 四海千山皆拱伏", r"^第三回\s+四海[^\n]*$", r"^第四回\s+官封", (
            quiz("悟空到东海龙宫想求什么？", "称手的兵器", "填饱猴群的粮食", "一艘大船", "驾云的办法"),
            quiz("悟空从龙宫拿到的兵器是什么？", "如意金箍棒", "九齿钉耙", "三尖两刃刀", "芭蕉扇"),
            quiz("悟空在幽冥界做了什么？", "从生死簿上勾去猴属姓名。", "请龙王回龙宫。", "借来风袋去灭火。", "在当地选了一名师父。"),
        )),
    ),
    "liaozhai": (
        ("ear-man", "耳中人", r"^〈耳中人〉[ \t]*$", r"^〈屍變〉[ \t]*$", (
            quiz("谭晋玄从哪里听到细小的说话声？", "耳中", "窗外", "地下井中", "灯后"),
            quiz("耳中出来的东西有多大？", "大约像三寸小人", "几乎和谭晋玄一般高", "像一只山羊", "足足有一丈"),
            quiz("小人后来为什么惊走？", "邻人敲门，打断了谭晋玄的凝视。", "谭晋玄把小人放入盒子。", "一阵雨浇灭了炉火。", "野猫跳进了他的怀里。"),
        )),
        ("painted-wall", "画壁", r"^〈畫壁〉[ \t]*$", r"^〈山魈〉[ \t]*$", (
            quiz("朱孝廉在寺院里专注观看什么？", "墙上的壁画", "井底的倒影", "新刻的匾额", "僧人手中的经书"),
            quiz("朱孝廉如何进入画中境地？", "凝望壁画时恍然神游。", "由孟龙潭领进密道。", "乘舟经过一条长河。", "先画了一幅自己的像。"),
            quiz("朱孝廉重新出现在寺中后，画上女子有何变化？", "头发已改梳成髻。", "手中的花变成金色。", "身边多了一只鹿。", "衣服从白色变成黑色。"),
        )),
    ),
    "historian-records": (
        ("xia", "夏本纪", r"^史記 夏本紀[ \t]*$", r"^史記 殷本紀[ \t]*$", (
            quiz("治水时，禹在水上用什么方式行进？", "乘舟", "乘车", "乘橇", "骑马"),
            quiz("禹治水划定的区域通常称作什么？", "九州", "七国", "十二郡", "三川"),
            quiz("夏桀最终被谁击败？", "汤", "尧", "启", "皋陶"),
        )),
        ("yin", "殷本纪", r"^史記 殷本紀[ \t]*$", r"^史記 周本紀[ \t]*$", (
            quiz("成汤征伐末代夏王时，对方是谁？", "桀", "启", "太康", "禹"),
            quiz("谁劝纣王无效、后来被杀？", "比干", "周公", "伊尹", "盘庚"),
            quiz("纣王兵败后在哪里自焚？", "鹿台", "牧野营帐", "殷墟城门", "朝歌街市"),
        )),
    ),
    "world-tales": (
        ("speech", "言语第二", r"^言語第二[ \t]*$", r"^政事第三[ \t]*$", (
            quiz("孔融小时候去拜访哪一位名士？", "李元礼", "黄叔度", "徐孺子", "王导"),
            quiz("面对“小时了了，大未必佳”，孔融的回答怎样反问对方？", "推说对方小时必定很聪明。", "问对方可曾读过《诗经》。", "说自己从没有读过书。", "请对方说自己的祖籍。"),
            quiz("谢道韫用什么来比拟纷纷扬扬的白雪？", "因风而起的柳絮", "翻腾的麦浪", "暗夜里的星辰", "雨后的青苔"),
        )),
        ("governing", "政事第三", r"^政事第三[ \t]*$", r"^文學第四[ \t]*$", (
            quiz("陈仲弓任太丘长时，属吏谎称母亲生病，想达到什么目的？", "请假", "领赏", "升任主簿", "迁居外地"),
            quiz("除雪后地面仍湿，陶侃命人怎样用木屑？", "把木屑铺在潮湿地面上。", "把木屑扔进河里。", "把木屑拿去做饭。", "把木屑埋在院外。"),
            quiz("收存的竹头后来用在哪件事上？", "制钉装船", "搭建谷仓", "编织粮袋", "围起田地"),
        )),
    ),
    "red-chamber": (
        ("chapter-2", "第二回 冷子兴演说荣国府", r"^第二回\s+賈夫人[^\n]*$", r"^第三回[ \t]*$", (
            quiz("第二回里，贾雨村给谁做过老师？", "林黛玉", "贾宝玉", "王熙凤", "薛宝钗"),
            quiz("谁向贾雨村谈起贾府诸人和家事？", "冷子兴", "甄士隐", "封肃", "林如海"),
            quiz("贾宝玉出生时，口中衔着什么？", "玉", "珍珠", "铜钱", "金锁"),
        )),
        ("chapter-3", "第三回 林黛玉入贾府", r"^第三回[ \t]*$", r"^第四回[ \t]*$", (
            quiz("黛玉初到贾府时，谁搂着她哭了起来？", "外祖母贾母", "贾雨村", "林如海", "薛姨妈"),
            quiz("初次见黛玉，宝玉发现她没有什么，便摔了自己的？", "玉", "折扇", "香囊", "墨锭"),
            quiz("谁是那位未见其人，先听见笑声的亲眷？", "王熙凤", "林黛玉", "贾探春", "贾惜春"),
        )),
    ),
    "scholars": (
        ("chapter-12", "第十二回 侠客虚设人头会", r"^第十二回\s+名士[^\n]*$", r"第十三回\s+蘧駪夫", (
            quiz("这一回中，来到两位婁公子处的杨先生叫什么？", "杨执中", "杨志", "杨雄", "杨修"),
            quiz("自称侠客的是谁？", "张铁臂", "马纯上", "王冕", "周进"),
            quiz("张铁臂拿着一个革囊进来，说里面是什么？", "一颗人头", "一锭银子", "一本秘籍", "一卷画像"),
        )),
        ("chapter-13", "第十三回 马纯上仗义疏财", r"第十三回\s+蘧駪夫求賢問業\s+馬純上仗義疏財", r"第十四回\s+蘧公孫", (
            quiz("接续上一回，娄府公子已经送了那位侠客多少钱？", "五百两银子", "五两银子", "十吊钱", "二十两金子"),
            quiz("这一回题目中，谁仗义疏财？", "马纯上", "张铁臂", "王冕", "迟衡山"),
            quiz("蘧公孙惹上麻烦，案中牵连到什么器物？", "枕箱", "马鞍", "铜镜", "砚台"),
        )),
    ),
}
