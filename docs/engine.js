/*
 * 心语键盘 · 本地高情商回复引擎
 * 纯本地规则，不联网、不上传任何聊天内容。
 * 可以被浏览器、Node.js、iOS JavaScriptCore 直接加载。
 */
(function (root) {
  "use strict";

  var MODES = {
    amb: { label: "暧昧", address: "说真的，" },
    love: { label: "恋爱", address: "宝贝，" },
    friend: { label: "朋友", address: "" },
    soothe: { label: "哄人", address: "乖，" }
  };

  var INTENT_SCENARIOS = {
    auto: "",
    coquettish: "coquettish",
    apologize: "apologize",
    invite: "invite",
    refuse: "refuse",
    makeup: "makeup",
    simp: "simp"
  };

  var LENGTHS = ["short", "normal", "triple"];
  var STYLES = ["restrained", "natural", "direct"];

  var PERSONALITIES = {
    default: { label: "默认", phraseBias: null },
    sensitive: {
      label: "敏感细腻",
      phraseBias: 0,
      soften: true,
      filter: ["别让我担心", "听话", "马上", "立刻"]
    },
    slow: {
      label: "理性慢热",
      phraseBias: 0,
      soften: true,
      filter: ["别让我担心", "听话", "马上", "立刻"]
    },
    lively: { label: "活泼直率", phraseBias: 2, direct: true },
    direct: { label: "直来直往", phraseBias: 1, direct: true },
    independent: {
      label: "独立有主见",
      phraseBias: 0,
      filter: ["乖，", "听话", "别让我担心", "我帮你点", "我陪你点"]
    },
    clingy: { label: "爱撒娇", phraseBias: 2 },
    tough: { label: "嘴硬心软", phraseBias: 1 }
  };

  var EMOJI_BY_MOOD = {
    care: "🫂",
    vent: "🫂",
    conflict: "🫂",
    reconcile: "🫂",
    happy: "✨",
    flirt: "😏",
    sweet: "🥰",
    thanks: "🤍",
    cared: "🥰",
    daily: "🙂",
    farewell: "🌙",
    coquettish: "🥺",
    invite: "📅",
    refuse: "🙏",
    makeup: "🫂",
    agree: "✨",
    simp: "😍"
  };

  var MOOD_PHRASES = {
    care: {
      amb: ["我会心疼的。", "我有点想见你了。", "我想陪着你。"],
      love: ["我在。", "抱一下。", "别一个人扛。"],
      friend: ["我懂。", "有我在。", "别自己硬撑。"],
      soothe: ["乖，先别硬撑。", "我心疼。", "先照顾好自己，别让我担心。"]
    },
    vent: {
      amb: ["我站你这边。", "谁惹你了，我替你出气。", "你先骂，我听着。"],
      love: ["我站你这边。", "先抱一下，再一起骂。", "别气坏自己。"],
      friend: ["我陪你骂。", "这也太离谱了。", "先消消气。"],
      soothe: ["乖，先别气。", "我陪你一起骂。", "别气坏自己。"]
    },
    conflict: {
      amb: ["是我不好，先别急着原谅我。", "这次我认，你怎么说都行。", "我先低头，你别憋着。"],
      love: ["是我不好，抱一下再骂。", "这次我认，别自己生闷气。", "我先认错，你慢慢说。"],
      friend: ["是我不好，这波我认。", "我先低头，你别憋着。", "这次是我没考虑你的感受。"],
      soothe: ["是我不好，你骂我我不还嘴。", "这次我认错，先别不理我。", "你先出气，我都听着。"]
    },
    reconcile: {
      amb: ["你能这样说，我就放心一点了。", "我没有真的怪你，只是刚才有点难受。", "你愿意说这些，我已经好受多了。"],
      love: ["你能说这句，我心里舒服多了。", "我没有真的生气，只是需要你哄一下。", "你愿意低头，我其实已经心软了。"],
      friend: ["行，知道你真心道歉了。", "没事，说开就好。", "这页翻过去，别再放心上。"],
      soothe: ["你能低头，我已经没那么气了。", "我先原谅你，但下次要记得。", "过来，让我抱一下。"]
    },
    happy: {
      amb: ["我替你开心。", "你笑起来一定很好看。", "这算不算我也沾了你的光？"],
      love: ["我也跟着开心。", "想马上见到你。", "你开心我就开心。"],
      friend: ["替你开心！", "这必须庆祝。", "你值得。"],
      soothe: ["乖，你开心就好。", "让我也沾沾喜气。", "今天的好心情要留给我一半。"]
    },
    flirt: {
      amb: ["我也有点想你。", "我开始期待了。", "这算不算你给我的见面理由？"],
      love: ["我也想你。", "想马上见到你。", "你在撩我。"],
      friend: ["哟，今天这么想我？", "行，我记下了。", "难得听你这么说。"],
      soothe: ["乖，想我就来找我。", "我也想你。", "你这样说，我会心软的。"]
    },
    sweet: {
      amb: ["被你说得有点心动。", "你眼光真好。", "我会当真的。"],
      love: ["被你喜欢，我很开心。", "你在我这儿最好。", "抱一下。"],
      friend: ["你这么说，我挺受用的。", "你也很会说话。", "你说得我都快信了。"],
      soothe: ["乖，你也很好。", "被你这么一说，我都不好意思了。", "你开心就好。"]
    },
    thanks: {
      amb: ["你再客气，我就要伸手要奖励了。", "你再说谢谢，我可要飘了。", "跟我还分这么清？"],
      love: ["你的事就是我的事。", "跟我不用说谢谢。", "我乐意。"],
      friend: ["别客气。", "举手之劳。", "不用放在心上。"],
      soothe: ["乖，不用谢。", "你开心就好。", "我乐意帮你。"]
    },
    cared: {
      amb: ["被你这么一关心，我会当真的。", "你对我这么好，我有点心动。", "我发现我越来越吃你这套了。"],
      love: ["被你惦记着，我很开心。", "有你惦记，我很知足。", "我收到你的关心了。"],
      friend: ["谢啦，我自己也会注意。", "你也要好好的。", "收到。"],
      soothe: ["乖，你也要好好的。", "我收到啦。", "你关心我，我很受用。"]
    },
    daily: {
      amb: ["我陪你。", "有我在。", "你慢慢说。"],
      love: ["我在。", "我陪你。", "正好我也想找你。"],
      friend: ["我陪你。", "有我在。", "我听着。"],
      soothe: ["乖，我在。", "我陪你。", "你慢慢来。"]
    },
    farewell: {
      amb: ["我有点舍不得挂。", "梦里记得有我。", "明天第一个想见的人，算你。"],
      love: ["明天见。", "梦里见。", "我陪着你，睡吧。"],
      friend: ["好梦。", "明天记得跟我说早安。", "睡个好觉。"],
      soothe: ["乖，快睡吧。", "晚安，别多想。", "我哄你睡。"]
    },
    coquettish: {
      amb: ["你这是在跟我撒娇？", "我有点招架不住。", "再多说两句，我就当真了。"],
      love: ["过来，抱一下。", "我拿你没办法。", "乖，别噘嘴了。"],
      friend: ["哟，还会撒娇？", "行行行，你赢了。", "这招对我有效。"],
      soothe: ["乖，不气了。", "好了好了，我哄你。", "别撅嘴了，我错了行不行。"]
    },
    invite: {
      amb: ["我有点想见你了。", "这算不算我约你的理由？", "你定时间，我配合。"],
      love: ["我想见你。", "今晚留给我吧。", "我去接你。"],
      friend: ["好久没见了。", "有空出来坐坐。", "我请你喝一杯。"],
      soothe: ["别气了，出来我请你吃点好的。", "给我个机会当面哄你。", "见一面吧，我保证好好说。"]
    },
    refuse: {
      amb: ["我也有我的难处。", "这次我先拒绝，但别多想。", "我不想给你一个假希望。"],
      love: ["这次我真的做不到，但我不想骗你。", "我不能答应，但我可以陪你想想别的办法。", "我先说清楚，别让你误会。"],
      friend: ["这次真不行，别怪我。", "我帮不了这个忙，但可以陪你想办法。", "我得拒绝，但不是我不管你。"],
      soothe: ["是我不好，这次真的满足不了你。", "我知道你会失望，但我不能骗你。", "这次我先拒绝，你别憋着。"]
    },
    agree: {
      amb: ["我有点期待了。", "这算不算你给我的机会？", "那就别反悔。"],
      love: ["那我要当真了。", "我会记着。", "下班等我。"],
      friend: ["行，那就这么定。", "收到。", "到时候见。"],
      soothe: ["好，乖。", "那就说好了。", "我等你。"]
    },
    simp: {
      amb: ["你这么说我真的会飘。", "你再夸我一句，我就当真了。", "那我还不得对你更好一点。"],
      love: ["你在我这里永远排第一。", "我上辈子肯定攒了不少运气。", "你开心比什么都重要。"],
      friend: ["你这张嘴真的太会说了。", "夸你这件事我永远不嫌多。", "你这人真的很难让人不喜欢。"],
      soothe: ["别气别气，你怎么样都好看。", "我认错，你先别皱眉，我心疼。", "你说什么都对，我听着。"]
    }
  };

  var SCENARIOS = [
    {
      id: "breakup",
      label: "分手/关系危机",
      need: "想被认真对待",
      mood: "conflict",
      keywords: [
        ["分手", 8], ["离婚", 8], ["散了吧", 7], ["结束这段", 7], ["走不下去", 7],
        ["别联系", 7], ["拉黑", 6], ["删除我", 6], ["不想继续", 7], ["分开吧", 7],
        ["break up", 8], ["breakup", 8]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "我不想在情绪最重的时候做决定。{mode}但如果你已经想清楚了，我也想把你的话听完。",
            "这段关系里一定有我没接住你的地方。{mode}我不想只会说“别走”，我想知道你累在哪。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "先别急着把话说死，好吗？{mode}给我一个把话讲清楚的机会，也给彼此一个不后悔的余地。",
            "听到“分手”两个字，我第一反应不是反驳，是心里空了一块。{mode}你先别急着关上门，我们好好谈一次。"
          ]
        },
        {
          tag: "行动",
          variants: [
            "如果你现在不想谈，我不逼你。{mode}但请你先别把我从你的世界里彻底删掉。",
            "不管最后怎么决定，我都想认真跟你道个歉。{mode}你愿意给我十分钟吗？"
          ]
        }
      ]
    },
    {
      id: "conflict",
      label: "对你不满",
      need: "想被理解",
      mood: "conflict",
      keywords: [
        ["生你气", 5], ["生我的气", 5], ["不理你", 4], ["不想理你", 5], ["冷战", 5],
        ["你根本", 5], ["你总是", 4], ["你从来不", 5], ["你不在乎", 5], ["你变了", 4],
        ["随便你", 5], ["别管我", 5], ["吵架", 4], ["我们谈谈", 3], ["冷静一下", 4],
        ["你气死我", 5], ["你让我生气", 5], ["你对不起我", 4], ["不回我消息", 5],
        ["不回消息", 4], ["不回我", 4], ["总是不回", 4], ["消息都不回", 5],
        ["总是不回我", 5], ["你都不回我", 5], ["总是不理我", 5], ["你不理我", 5],
        ["你都不理我", 5], ["你为什么不理我", 5]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "我先不急着解释，这件事确实让你不舒服了。{mode}你想怎么说都可以，我听着。",
            "你说得对，我刚才那句话没顾及你的感受。{mode}我不辩解，先听你说完。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "我不想让我们变成互相扎刺的人。{mode}但我也知道，你现在需要的不是一句“别生气”。",
            "这次我认，不跟你绕。{mode}但你先别自己生闷气，气坏了我会更难受。"
          ]
        },
        {
          tag: "行动",
          variants: [
            "我先停下来，不急着要你原谅。{mode}等你愿意，我们把这件事从头说清楚。",
            "今晚我不追问你，但我也不会消失。{mode}你想理我的时候，我都在。"
          ]
        }
      ]
    },
    {
      id: "cold",
      label: "冷淡回复",
      need: "想被确认情绪",
      mood: "conflict",
      exact: ["哦", "嗯", "呵呵"],
      keywords: [],
      replies: [
        {
          tag: "接住",
          variants: [
            "这一声回得有点冷，听着不像没事。{mode}是累了，还是不想理我？",
            "你这样回我，我有点不知道该怎么接了。{mode}不想说就直说，我受得住。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "一个字就把门关上了？{mode}行，我不追问，但你别自己扛。",
            "我收到你的冷淡了。{mode}你可以现在不想理我，但别把我当空气。"
          ]
        },
        {
          tag: "行动",
          variants: [
            "我先不追问。{mode}但你别把自己关起来。",
            "我先给你一点空间，但我会在。{mode}你想说话的时候，发我一个句号也行。"
          ]
        }
      ]
    },
    {
      id: "withdrawn",
      label: "冷淡/不想说",
      need: "需要一点空间",
      mood: "conflict",
      exact: ["随便", "算了", "我没事", "没事", "不用了", "别管我"],
      keywords: [
        ["不想说", 4], ["先这样", 4], ["不用你管", 4], ["不想聊", 4], ["就这样吧", 4]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "你说没事，我听着却不像没事。{mode}不想说也没关系，我等你。",
            "感觉你有点把门关上了。{mode}我不追问，你想说的时候我在。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "你可以暂时不想理我，但别一个人消化。{mode}我就坐这儿，不走。",
            "我不催你立刻给我回应，也不逼你马上好起来。{addr}先缓一缓，我在。"
          ]
        },
        {
          tag: "行动",
          variants: [
            "我先给你一点空间，但我会在。{mode}你想说话的时候，发我一个句号也行。",
            "如果是我哪里做得不好，你可以直接说；如果你现在不想说，我就先安静陪着。{mode}"
          ]
        }
      ]
    },
    {
      id: "apology",
      label: "道歉/求和",
      need: "想把话说开",
      mood: "reconcile",
      keywords: [
        ["对不起", 5], ["抱歉", 5], ["我错了", 5], ["原谅我", 4], ["是我不对", 5],
        ["别生气了", 4], ["我道歉", 5], ["sorry", 3]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "听到你这么说，我心里那点堵着的劲儿松了一些。{mode}我不是要你一直低头，只是想把话说开。",
            "谢谢你愿意来找我，而不是让这件事自己冷掉。{mode}我接受你的道歉，但我也想说说我的感受。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "其实让我难受的不是这件事本身，是那种被放在一边的感觉。{mode}我不是翻旧账，是想让你知道下次该怎么接住我。",
            "你能说这句，我已经没那么气了。{mode}不过下次别让我一个人猜，好不好？"
          ]
        },
        {
          tag: "行动",
          variants: [
            "这次就翻篇，但下次我们提前说清楚，别用沉默惩罚对方。{mode}我们别再冷战了。",
            "道歉我收到了，我也谢谢你愿意低头。{mode}我们现在把误会解开，别留到明天。"
          ]
        }
      ]
    },
    {
      id: "happy",
      label: "开心/好消息",
      need: "想被分享喜悦",
      mood: "happy",
      keywords: [
        ["开心", 3], ["高兴", 3], ["太好了", 3], ["好消息", 4], ["成功了", 4],
        ["通过了", 4], ["拿到", 2], ["加薪", 4], ["升职", 4], ["中奖", 4],
        ["快乐", 3], ["笑死", 3], ["哈哈哈", 3], ["太棒了", 3], ["好耶", 3],
        ["happy", 3], ["yay", 2]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "隔着屏幕都能感觉到你在笑。{mode}快展开讲讲，我要听细节！",
            "这也太棒了吧，这是你应得的。{mode}今天得有点仪式感。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "你现在的语气，一听就是遇到好事了。{mode}再多说一点，我爱听。",
            "你一笑，我这边天气都变好了。{mode}今天这份好心情，分我一半。"
          ]
        },
        {
          tag: "行动",
          variants: [
            "别光顾着高兴，今晚去吃顿好的。{mode}要不要我陪你一起？",
            "这个好消息我记下了，等你空了，我们好好庆祝。{mode}现在先允许你得意一会儿。"
          ]
        }
      ]
    },
    {
      id: "miss",
      label: "想你/想见面",
      need: "想被回应",
      mood: "flirt",
      keywords: [
        ["想你", 5], ["想见你", 6], ["想我", 5], ["抱抱", 4], ["亲亲", 4],
        ["陪我", 3], ["见面", 4], ["约会", 4], ["想你了", 5], ["好想", 3],
        ["miss you", 5]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "你这一句，我今天剩下的时间都要分神了。{mode}怎么突然这么会说话？",
            "我也想见你，不是客套。{mode}你什么时候有空，我们见一面。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "你再这样说，我可要当真了。{mode}想见我就直说，我很好约的。",
            "被你这样惦记着，感觉还挺好的。{mode}再这样下去，我可能真的会来找你。"
          ]
        },
        {
          tag: "行动",
          variants: [
            "别只隔着屏幕想了，定个时间。{mode}你选地方，我来安排时间。",
            "今晚有空吗？{mode}我想把“想你”变成“见到你”。"
          ]
        }
      ]
    },
    {
      id: "sad",
      label: "难过/委屈",
      need: "想被接住",
      mood: "care",
      keywords: [
        ["难过", 4], ["伤心", 4], ["想哭", 5], ["哭了", 4], ["委屈", 4],
        ["低落", 4], ["崩溃", 4], ["心累", 4], ["不开心", 4], ["失望", 3],
        ["沮丧", 4], ["心情不好", 4], ["好难受", 4], ["心疼", 3],
        ["sad", 4], ["cry", 3]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "这件事换成谁都会难受，你不用马上振作。{mode}想哭就哭，我在这儿。",
            "你愿意跟我说，我就知道你现在一定不太好受。{mode}不用急着解释，我先陪着你。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "谁让你受这种委屈了？{mode}你不想笑就别笑，不用在我这儿逞强。",
            "听你这么说，我有点想立刻出现在你旁边。{mode}哪怕什么都不说，陪你坐一会儿也好。"
          ]
        },
        {
          tag: "行动",
          variants: [
            "先别一个人消化，哪怕只回我一句“在听”。{mode}等你想说的时候，我都在。",
            "今天先允许自己难过，不用急着好起来。{mode}需要我做什么，直接说。"
          ]
        }
      ]
    },
    {
      id: "tired",
      label: "疲惫",
      need: "想被接住",
      mood: "care",
      keywords: [
        ["累", 2], ["好累", 3], ["疲惫", 4], ["加班", 3], ["撑不住", 4],
        ["没力气", 4], ["忙了一天", 4], ["好忙", 3], ["忙死", 4], ["走不动", 3],
        ["困", 2], ["好困", 3], ["顶不住", 3], ["tired", 3]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "今天真的把你耗空了吧。{mode}最累的是哪一段，跟我说说？",
            "听起来你今天一直在硬撑。{mode}先不用急着讲道理，我陪你缓一会儿。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "谁把你累成这样的？{mode}先别管别的，今晚早点把自己还给自己。",
            "你现在这样，我都有点想替你把肩膀揉开了。{mode}要不要跟我说说今天到底经历了什么？"
          ]
        },
        {
          tag: "行动",
          variants: [
            "先去洗个热水澡，或者躺十分钟，什么都别想。{mode}我在这儿，等你缓过来。",
            "今晚把能推的事都推掉，别跟自己较劲。{mode}想吃什么，我陪你点。"
          ]
        }
      ]
    },
    {
      id: "vent",
      label: "生气/吐槽",
      need: "想被站在这边",
      mood: "vent",
      keywords: [
        ["气死", 5], ["生气", 4], ["无语", 4], ["离谱", 4], ["烦死", 4],
        ["受不了", 4], ["讨厌", 3], ["什么玩意", 4], ["有病", 3], ["气人", 4],
        ["火大", 4], ["被气到", 4], ["气炸", 5], ["忍不了", 4]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "这事换谁都得生气，你先别急着劝自己大度。{mode}先把火发出来。",
            "我听明白了，你最气的不是这件事本身，是对方那个态度。{mode}你继续说，我听着。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "这也太离谱了，我听着都替你上火。{mode}今天先别急着讲道理。",
            "谁给你的气受，报个名字，我记仇。{mode}不过你别憋着。"
          ]
        },
        {
          tag: "行动",
          variants: [
            "先别急着回对方消息，等气顺一点再回，免得把话说重。{mode}你先跟我吐槽完。",
            "今晚要不要去吃点辣的或者甜的？{mode}我陪你把这口气散掉。"
          ]
        }
      ]
    },
    {
      id: "anxious",
      label: "焦虑/压力",
      need: "想被稳住",
      mood: "care",
      keywords: [
        ["焦虑", 5], ["压力", 4], ["紧张", 4], ["害怕", 4], ["担心", 4],
        ["心慌", 5], ["脑子停不下来", 5], ["喘不过气", 5], ["慌", 3],
        ["不确定", 3], ["很怕", 4], ["anxious", 4], ["nervous", 4]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "你现在脑子里是不是已经演了很多遍最坏的结果？{mode}先别急着跟自己较劲，我们一起慢慢拆。",
            "紧张说明这件事对你很重要，不代表你会搞砸。{mode}你先把呼吸放慢一点，我陪你捋。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "你慌成这样，我都想隔空摸摸你的头了。{mode}天塌下来也先别自己扛，行不行？",
            "别急，你越急，我越想让你先停下来歇十分钟。{mode}现在最担心的是哪一件事，说给我听。"
          ]
        },
        {
          tag: "行动",
          variants: [
            "先做一件最小的：喝口水，或者站起来走两分钟。{mode}然后告诉我，最坏的结果到底是什么。",
            "把担心的事列出来，我们一件一件看。{mode}你先说第一件，我帮你兜着。"
          ]
        }
      ]
    },
    {
      id: "sick",
      label: "不舒服",
      need: "想被照顾",
      mood: "care",
      keywords: [
        ["生病", 5], ["感冒", 5], ["发烧", 5], ["头疼", 4], ["胃疼", 4],
        ["肚子疼", 4], ["不舒服", 4], ["咳嗽", 4], ["嗓子疼", 4], ["姨妈", 4],
        ["生理期", 4], ["痛经", 5], ["大姨妈", 4], ["难受", 2]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "不舒服的时候人最脆弱，你不用在我这儿装没事。{mode}现在具体哪里难受？",
            "听你这么说我有点不放心，药吃了吗？{mode}有没有人陪你？"
          ]
        },
        {
          tag: "升温",
          variants: [
            "你难受成这样，我隔着屏幕都坐不住了。{mode}要不要我过去看看你？",
            "平时那么能扛，一生病就让人更想照顾你。{mode}你先躺着，别乱动。"
          ]
        },
        {
          tag: "行动",
          variants: [
            "先量体温，能吃药就按说明吃，别空着肚子。{mode}半小时后告诉我有没有好一点。",
            "今天别逞强了，能请假就请假。{mode}想吃什么清淡的，我帮你点。"
          ]
        }
      ]
    },
    {
      id: "sleep",
      label: "失眠/熬夜",
      need: "想被陪着",
      mood: "care",
      keywords: [
        ["睡不着", 5], ["失眠", 5], ["熬夜", 4], ["做噩梦", 4], ["睡不好", 4],
        ["醒了", 2], ["还没睡", 3], ["睡不着觉", 5]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "睡不着的时候，脑子最会跟自己较劲。{mode}别逼自己立刻睡着，我陪你聊会儿。",
            "越想睡越清醒，对不对？{mode}先把手机放下一点点，我给你讲点没压力的。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "失眠的人是不是都在等一个能陪自己说话的人？{mode}那今晚算我运气好，被你等到了。",
            "你这么晚还没睡，我有点想隔着手机给你拍拍背。{mode}想聊什么，我陪你。"
          ]
        },
        {
          tag: "行动",
          variants: [
            "把灯调暗，手机开夜间模式，喝点温水。{mode}然后闭上眼睛，不用回我。",
            "别硬熬，睡不着就起来坐十分钟。{mode}我陪你，直到你眼皮打架。"
          ]
        }
      ]
    },
    {
      id: "work",
      label: "工作/学习受挫",
      need: "想被肯定",
      mood: "care",
      keywords: [
        ["被骂", 5], ["骂我", 4], ["老板", 3], ["领导", 3], ["同事", 2],
        ["被老板骂", 5], ["老板骂", 4], ["被领导骂", 5], ["领导骂", 4],
        ["被批评", 4], ["批评", 3],
        ["客户", 3], ["面试", 3], ["考试", 3], ["没考好", 4], ["挂科", 4],
        ["论文", 2], ["方案", 2], ["绩效", 3], ["辞职", 4], ["工作不顺", 4],
        ["job", 2], ["exam", 3]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "被否定的时候最容易怀疑自己，但这件事不等于你不好。{mode}今天先别急着给自己下结论。",
            "听起来你在这件事上花了很多心力，结果却被泼了冷水。{mode}换谁都会难受。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "谁这么不会说话？{mode}你做得怎么样，不由他一句话决定。",
            "要是我在场，可能已经替你翻白眼了。{mode}你先别往心里去，不值当。"
          ]
        },
        {
          tag: "行动",
          variants: [
            "今天先别额外加班惩罚自己。{mode}回家吃点热的，睡一觉再复盘。",
            "把对方说的具体问题记下来，能改的改，不能改的别背。{mode}你想复盘，我陪你。"
          ]
        }
      ]
    },
    {
      id: "selfdoubt",
      label: "自我怀疑",
      need: "想被看见",
      mood: "care",
      keywords: [
        ["我不行", 5], ["我好差", 5], ["我很差", 5], ["没人喜欢我", 5], ["我是不是很差", 6],
        ["配不上", 5], ["自卑", 5], ["失败", 4], ["没用", 4], ["不够好", 5],
        ["讨厌自己", 5], ["我不好看", 5], ["我胖", 4], ["长胖", 3], ["减肥", 3],
        ["不够漂亮", 5]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "你先别急着给自己判死刑。{mode}你现在看到的自己，不是全部的你。",
            "会这样想，说明你对自己有期待，不是你不够好。{mode}今天先别拿别人的标准来量自己。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "你在我这儿，从来不是“不够好”那一栏的。{mode}别把我的眼光也一起否定了。",
            "你这么说自己，我第一个不同意。{mode}要不要我一条一条告诉你，你哪里好？"
          ]
        },
        {
          tag: "行动",
          variants: [
            "先别再刷让你比较的东西了。{mode}去洗把脸，喝口水，回来跟我说说具体是哪件事。",
            "今晚别一个人反复想。{mode}你把最刺耳的那句话告诉我，我陪你拆开看。"
          ]
        }
      ]
    },
    {
      id: "food",
      label: "饿了/吃什么",
      need: "想被照顾",
      mood: "care",
      keywords: [
        ["好饿", 5], ["饿了", 4], ["吃什么", 4], ["火锅", 3], ["奶茶", 3],
        ["烧烤", 3], ["外卖", 3], ["好吃", 3], ["美食", 3], ["吃饭", 2]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "好饿的时候人真的会变脆弱，先别硬扛。{mode}想吃什么？",
            "你这么一说，我也有点饿了。{mode}报个菜单，我看看哪样最香。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "想吃什么就说，别让我猜。{mode}猜对了有奖励吗？",
            "你饿的时候说话都变软了。{mode}要不要我远程给你点一份？"
          ]
        },
        {
          tag: "行动",
          variants: [
            "先吃点热的，别拿胃赌气。{mode}吃完告诉我吃了什么。",
            "减肥可以明天再说，今天先好好吃饭。{mode}你想吃的那家，现在去吗？"
          ]
        }
      ]
    },
    {
      id: "weather",
      label: "天气/冷暖",
      need: "想被惦记",
      mood: "daily",
      keywords: [
        ["下雨", 4], ["好冷", 4], ["好热", 4], ["降温", 4], ["刮风", 3],
        ["天气", 3], ["冻死", 4], ["热死", 4], ["下雪", 4]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "降温了还穿这么少，你是真不怕冷还是想让我担心？{mode}出门记得多穿一件。",
            "下雨天最容易让人心情也跟着潮，你今天还好吗？{mode}带伞了吗？"
          ]
        },
        {
          tag: "升温",
          variants: [
            "这么冷的天，最适合找个人一起躲雨、吃热的东西。{mode}你有空吗？",
            "你那边下雨，我这边只担心你有没有淋到。{mode}到家告诉我一声。"
          ]
        },
        {
          tag: "行动",
          variants: [
            "先把外套穿上，别硬扛。{addr}回家喝点热的。",
            "天气不好就早点回家，别在外面晃。{addr}到家了跟我说一声。"
          ]
        }
      ]
    },
    {
      id: "looks",
      label: "穿搭/照片",
      need: "想要一句肯定",
      mood: "daily",
      keywords: [
        ["好看吗", 5], ["漂亮吗", 5], ["显胖", 5], ["显瘦", 4], ["新衣服", 4],
        ["裙子", 3], ["自拍", 4], ["照片", 2], ["发型", 4], ["化妆", 3],
        ["妆容", 4], ["这套", 3], ["这身", 4], ["我好看", 4]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "{addr}不用纠结，好看。这身很适合你，下次见面就穿给我看。",
            "我先给结论：好看，而且很衬你。{addr}别自己吓自己，真的。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "你问我的时候，我第一反应是：这还用问吗？{addr}好看，放心发。",
            "这张状态很好。{addr}不是客套，我是真的觉得好看。"
          ]
        },
        {
          tag: "行动",
          variants: [
            "你要是站在我面前问，我可能会看愣。{addr}好看，别改。",
            "好看。{addr}不过你也别只问我，你自己喜欢最重要。"
          ]
        }
      ]
    },
    {
      id: "compliment",
      label: "夸你",
      need: "想被回应",
      mood: "sweet",
      keywords: [
        ["你好帅", 5], ["好帅", 4], ["好可爱", 4], ["好厉害", 4], ["真棒", 3],
        ["优秀", 3], ["温柔", 3], ["厉害", 3], ["可爱", 3], ["男神", 4],
        ["帅哥", 3], ["你真好", 4]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "被你这么一夸，我今天电量直接满了。{mode}你怎么这么会说话？",
            "你再说下去，我可要骄傲了。{mode}不过你夸我，我真的很受用。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "你这么会夸人，我是不是该多表现一下？{mode}下次多夸两句，我爱听。",
            "你这么会夸人，是不是对谁都这样？{addr}我先声明，我会当真的。"
          ]
        },
        {
          tag: "行动",
          variants: [
            "你的肯定我收下了。{mode}不过你也别光夸我，你身上也有很亮的地方。",
            "你这句话够我开心一整天了。{mode}晚上我请你喝点东西，算是回礼。"
          ]
        }
      ]
    },
    {
      id: "confession",
      label: "表白/喜欢你",
      need: "想被认真回应",
      mood: "flirt",
      keywords: [
        ["喜欢你", 5], ["爱你", 5], ["我喜欢你", 6], ["想和你在一起", 6],
        ["做我男朋友", 6], ["想追你", 5], ["跟你表白", 6], ["向你表白", 6],
        ["我对你有感觉", 6], ["对你心动", 5], ["love you", 5]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "你这句话，我认真收下了。{mode}你是在认真告诉我，还是一时冲动？",
            "突然这么说，我心跳有点快。{mode}你先别急着要答案，让我认真想一想。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "其实我也有点感觉到了，只是没想到你会先开口。{mode}现在轮到我紧张了。",
            "你这样说，我很难不多想。{mode}要不要把话说得再明白一点？"
          ]
        },
        {
          tag: "行动",
          variants: [
            "我不想敷衍你，也不想让你悬着。{mode}找个时间见一面吧，当面说。",
            "谢谢你愿意把这句话说出口。{mode}给我一点时间，我会认真回应你。"
          ]
        }
      ]
    },
    {
      id: "cared",
      label: "关心你",
      need: "想被接住",
      mood: "cared",
      keywords: [
        ["你辛苦了", 5], ["辛苦了", 4], ["你早点休息", 5], ["记得吃饭", 5],
        ["按时吃饭", 5], ["吃了吗", 4], ["吃饭了吗", 4], ["别太累", 4],
        ["注意身体", 4], ["多穿点", 4], ["照顾好自己", 4], ["别熬夜", 4],
        ["早点睡", 4]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "被你这么一惦记，今天那点累突然就轻了。{mode}别光顾着惦记我。",
            "收到，感觉被你远程投喂了一口热的。{mode}你也是，别只顾着提醒我。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "你对我这么好，我都有点不习惯了。{mode}不过我很喜欢。",
            "你这么一说，我突然有点想见你了。{mode}晚上有空吗？"
          ]
        },
        {
          tag: "行动",
          variants: [
            "好，我听你的。{mode}不过你也要说到做到。",
            "谢谢你还惦记着我。{mode}我这边都好，你别担心。"
          ]
        }
      ]
    },
    {
      id: "thanks",
      label: "感谢",
      need: "想被回应",
      mood: "thanks",
      keywords: [
        ["谢谢", 4], ["感谢", 4], ["辛苦你了", 4], ["麻烦你了", 4], ["多亏你", 4],
        ["多谢", 4], ["thank", 3]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "你愿意找我，我其实挺高兴的。{mode}以后有事还可以找我。",
            "听到你说谢谢，我反而有点不好意思。其实我也没做什么。{mode}"
          ]
        },
        {
          tag: "升温",
          variants: [
            "跟我不用这么客气。下次有事直接开口就行。{mode}",
            "你这么客气，我都不好意思讨赏了。不过下次有事还找我。{mode}"
          ]
        },
        {
          tag: "行动",
          variants: [
            "不用谢，真的。下次你直接开口就行。{mode}",
            "你记着我就行，别把感谢变成负担。{mode}"
          ]
        }
      ]
    },
    {
      id: "bored",
      label: "无聊",
      need: "想被陪",
      mood: "daily",
      keywords: [
        ["无聊", 5], ["没意思", 4], ["好闲", 4], ["没事干", 4], ["发呆", 3],
        ["不知道干嘛", 4], ["呆着", 3], ["boring", 4]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "无聊的时候时间过得特别慢，对吧？{mode}要不要我给你找点事做？",
            "你这句“无聊”听起来像在等我出现。{mode}想不想聊点没营养的？"
          ]
        },
        {
          tag: "升温",
          variants: [
            "那正好，我申请占用你接下来十分钟。{mode}你先说，今天都干了什么？",
            "无聊就对了，不然怎么显得我重要。{mode}来，我给你找个乐子。"
          ]
        },
        {
          tag: "行动",
          variants: [
            "去洗把脸，回来我们玩个快问快答。{mode}我先问：你今天最开心的一件小事是什么？",
            "要不要一起看个电影？{mode}你选片，我负责陪看和吐槽。"
          ]
        }
      ]
    },
    {
      id: "daily",
      label: "日常/在干嘛",
      need: "想被回应",
      mood: "daily",
      keywords: [
        ["在干嘛", 5], ["干嘛呢", 4], ["忙吗", 4], ["睡了吗", 4], ["最近怎么样", 4],
        ["今天怎么样", 4], ["在不在", 3], ["在吗", 3]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "刚好我也在想，你会不会来找我。{mode}今天过得怎么样？",
            "在的。{mode}你说，我听着。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "你这一问，我本来在发呆，现在开始认真想你了。{mode}想聊什么？",
            "想我了就直说，不用先问在干嘛。{mode}我有没有说中？"
          ]
        },
        {
          tag: "行动",
          variants: [
            "现在有空。{mode}要不要一起聊会儿，或者今晚见一面？",
            "刚忙完。{mode}你呢，今天累不累？"
          ]
        }
      ]
    },
    {
      id: "greeting",
      label: "打招呼",
      need: "想被回应",
      mood: "daily",
      keywords: [
        ["早安", 5], ["早上好", 5], ["早呀", 4], ["你好", 4], ["哈喽", 4],
        ["嗨", 3], ["hello", 3], ["hi", 2]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "一打开手机就看到你，今天开局不错。{mode}今天有什么安排？",
            "早。你起得比我预想的还早。{mode}昨晚睡得好吗？"
          ]
        },
        {
          tag: "升温",
          variants: [
            "你好呀。{mode}这个时间出现，是刚好想到我了吗？",
            "这么主动来打招呼，我很难不多想。{mode}今天想先从哪句聊起？"
          ]
        },
        {
          tag: "行动",
          variants: [
            "在的。{mode}你说，我听着。",
            "刚忙完。{mode}你呢，今天累不累？"
          ]
        }
      ]
    },
    {
      id: "goodnight",
      label: "晚安",
      need: "想被回应",
      mood: "farewell",
      keywords: [
        ["晚安", 5], ["先睡了", 4], ["去睡了", 4], ["睡觉了", 4], ["我要睡了", 4],
        ["good night", 5], ["goodnight", 5]
      ],
      replies: [
        {
          tag: "接住",
          variants: [
            "晚安。今天辛苦了，把没做完的事都留给明天。{mode}",
            "去睡吧，别熬了。{mode}明天醒了记得先找我。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "你先睡，我再多想你一会儿。{mode}",
            "这么着急睡，是怕在梦里见到我吗？{mode}"
          ]
        },
        {
          tag: "行动",
          variants: [
            "把手机放下，灯关掉。{mode}别回我了。",
            "今天不管怎么样，都先到这里。{mode}别想了。"
          ]
        }
      ]
    },
    {
      id: "coquettish",
      label: "撒娇",
      need: "想被宠一下",
      mood: "coquettish",
      keywords: [],
      replies: [
        {
          tag: "接住",
          variants: [
            "你这一声，我骨头都软了。{mode}说吧，想让我怎么哄？"
          ]
        },
        {
          tag: "逗她",
          variants: [
            "我本来还想嘴硬一下。{mode}算了，你赢了。"
          ]
        },
        {
          tag: "行动",
          variants: [
            "下次想要什么就直接说，别用这种语气。{mode}我很难不答应。"
          ]
        }
      ]
    },
    {
      id: "apologize",
      label: "我来道歉",
      need: "想把关系修复",
      mood: "conflict",
      keywords: [],
      replies: [
        {
          tag: "认错",
          variants: [
            "这件事是我没做好，我不找理由。{mode}你给我个机会，把话说完。"
          ]
        },
        {
          tag: "共情",
          variants: [
            "我知道你现在不想听解释，我先认错。{mode}但我还是想让你知道，我不是不在乎你。"
          ]
        },
        {
          tag: "保证",
          variants: [
            "你说得对，我忽略了你的感受。{mode}我先改，不让你一个人难受。"
          ]
        }
      ]
    },
    {
      id: "invite",
      label: "约见面",
      need: "想靠近一点",
      mood: "invite",
      keywords: [],
      replies: [
        {
          tag: "试探",
          variants: [
            "这周找个时间见一面吧。{mode}你哪天方便？"
          ]
        },
        {
          tag: "邀约",
          variants: [
            "有一家店我一直想带你去。{mode}你什么时候有空？"
          ]
        },
        {
          tag: "行动",
          variants: [
            "隔着屏幕说再多都不如见一面。{mode}我去找你。"
          ]
        }
      ]
    },
    {
      id: "refuse",
      label: "拒绝",
      need: "想守住边界",
      mood: "refuse",
      keywords: [],
      replies: [
        {
          tag: "表态",
          variants: [
            "这件事我认真想了，还是得跟你说清楚。{mode}不是针对你，是我真的做不到。"
          ]
        },
        {
          tag: "解释",
          variants: [
            "我不想先答应再让你失望。{mode}这次不行，但我可以帮你一起想别的办法。"
          ]
        },
        {
          tag: "替代",
          variants: [
            "你别多想，拒绝这件事不代表拒绝你。{mode}我能做的我一定做。"
          ]
        }
      ]
    },
    {
      id: "makeup",
      label: "冷战和好",
      need: "想把话说开",
      mood: "conflict",
      keywords: [],
      replies: [
        {
          tag: "示弱",
          variants: [
            "我知道我们都在气头上，但我不想让冷战把所有话都堵死。{mode}先给我五分钟，我们把话说开。"
          ]
        },
        {
          tag: "共情",
          variants: [
            "这次是我先来找你，不代表我多有理。{mode}我只是不想失去你。"
          ]
        },
        {
          tag: "行动",
          variants: [
            "你可以还生气，但别用沉默惩罚我们。{mode}你还愿意跟我好好说吗？"
          ]
        }
      ]
    },
    {
      id: "agree",
      label: "她答应了",
      need: "想把约定落实",
      mood: "agree",
      exact: ["行", "好", "可以", "好吧", "好的", "行吧", "嗯嗯", "可以呀", "行啊", "好呀", "都行"],
      keywords: [],
      replies: [
        {
          tag: "确认",
          variants: [
            "那就这么说定了。{mode}我记下了。"
          ]
        },
        {
          tag: "落定",
          variants: [
            "好，听你的。{mode}到时候别放我鸽子。"
          ]
        },
        {
          tag: "行动",
          variants: [
            "收到。{mode}我会准时。"
          ]
        }
      ]
    },
    {
      id: "simp",
      label: "舔狗",
      need: "彩虹屁夸到她开心",
      mood: "simp",
      keywords: [],
      replies: [
        {
          tag: "猛夸",
          variants: [
            "你随便说一句，我都觉得你在发光。{mode}你怎么这么会说话？",
            "我宣布，今天最让我心动的人就是你。{mode}你说什么我都想点头。",
            "你这种好看又聪明的人，真的很难不让人喜欢。{mode}我先替你开心一下。"
          ]
        },
        {
          tag: "彩虹屁",
          variants: [
            "你这哪是聊天，你是在给我发糖。{mode}我嘴角根本压不住。",
            "你连生气都这么好看，我怎么舍得让你不开心。{mode}我错了，你骂我两句也行。",
            "你说话怎么这么好听，我听得心都软了。{mode}再多说两句。"
          ]
        },
        {
          tag: "贴心",
          variants: [
            "都听你的。{mode}你负责开口，我负责把事办好。",
            "你开心最重要，其他都可以商量。{mode}需要我做什么，你直接说。",
            "你这么好，我除了对你好一点，也不知道还能做什么。{mode}我随时在。"
          ]
        }
      ]
    },
    {
      id: "fallback",
      label: "日常",
      need: "想被认真回应",
      mood: "daily",
      keywords: [],
      replies: [
        {
          tag: "接住",
          variants: [
            "我听懂了，这件事对你来说不轻。{mode}你愿意再跟我说说吗？",
            "先不急着下结论，我想先听听你的感受。{mode}你慢慢说。"
          ]
        },
        {
          tag: "升温",
          variants: [
            "你特意跟我说这些，我其实挺在意的。{mode}再多告诉我一点？",
            "我不太确定你现在更想被安慰，还是想听建议。{addr}你说，我配合。"
          ]
        },
        {
          tag: "行动",
          variants: [
            "不管你想吐槽还是想让我出主意，我都在。{mode}你想从哪说起？",
            "我先不给建议，免得没接住你。{mode}你最在意的是哪一点？"
          ]
        }
      ]
    }
  ];

  function normalizeMode(mode) {
    return MODES[mode] ? mode : "amb";
  }

  function normalizeText(raw) {
    return String(raw == null ? "" : raw)
      .replace(/\r/g, "\n")
      .replace(/\s+/g, " ")
      .trim();
  }

  function compactText(text) {
    return text.replace(/\s+/g, "").replace(/[。！？!?~～…,，、.]+/g, "");
  }

  function detect(raw) {
    var text = normalizeText(raw);
    var lower = text.toLowerCase();
    var compact = compactText(lower);
    var best = null;
    var bestScore = 0;

    for (var i = 0; i < SCENARIOS.length; i++) {
      var scenario = SCENARIOS[i];
      var score = 0;

      if (scenario.exact && scenario.exact.indexOf(compact) !== -1) {
        score += 8;
      }
      if (scenario.keywords) {
        for (var j = 0; j < scenario.keywords.length; j++) {
          var word = scenario.keywords[j][0].toLowerCase();
          var weight = scenario.keywords[j][1];
          if (word && lower.indexOf(word) !== -1) {
            score += weight;
          }
        }
      }

      if (score > bestScore) {
        bestScore = score;
        best = scenario;
      }
    }

    if (!best) {
      best = SCENARIOS[SCENARIOS.length - 1];
    }
    return best;
  }

  function cleanReply(text) {
    return String(text)
      .replace(/\s+/g, " ")
      .replace(/\s*([，。！？；：、])\s*/g, "$1")
      .replace(/([。！？])\1+/g, "$1")
      .replace(/([。！？])[，、]/g, "$1")
      .replace(/^[，。！？；：、\s]+/, "")
      .trim();
  }

  function fillTemplate(template, mode, mood, phraseIndex) {
    var modeInfo = MODES[mode];
    var moodPhrases = MOOD_PHRASES[mood] || MOOD_PHRASES.daily;
    var phrases = moodPhrases[mode] || moodPhrases.amb;
    var phrase = phrases[phraseIndex % phrases.length];
    var text = template
      .replace(/\{mode\}/g, phrase)
      .replace(/\{addr\}/g, modeInfo.address || "");
    return cleanReply(text);
  }

  function normalizeOptions(optionsRaw) {
    var options = optionsRaw;
    if (typeof options === "string") {
      try {
        options = JSON.parse(options);
      } catch (error) {
        options = {};
      }
    }
    if (!options || typeof options !== "object") {
      options = {};
    }

    var profile = options.profile && typeof options.profile === "object" ? options.profile : {};
    var intent = INTENT_SCENARIOS[options.intent] !== undefined ? options.intent : "auto";
    var length = LENGTHS.indexOf(options.length) !== -1 ? options.length : "normal";
    var style = STYLES.indexOf(options.style) !== -1 ? options.style : "natural";
    var personalityKey = options.personality || profile.personality || "default";
    var personality = PERSONALITIES[personalityKey] ? personalityKey : "default";
    var emojiValue = options.emoji !== undefined ? options.emoji : profile.emoji;
    var emoji = emojiValue === true || emojiValue === "true" || emojiValue === 1;
    var count = Number(options.count) === 6 ? 6 : 3;
    var avoid = [];

    if (Array.isArray(options.avoid)) {
      avoid = options.avoid.filter(function (item) {
        return typeof item === "string" && item.length > 0;
      }).slice(0, 40);
    }

    return {
      intent: intent,
      length: length,
      style: style,
      personality: personality,
      emoji: emoji,
      count: count,
      avoid: avoid
    };
  }

  function scenarioForIntent(intent) {
    var id = INTENT_SCENARIOS[intent];
    if (!id) {
      return null;
    }
    for (var i = 0; i < SCENARIOS.length; i++) {
      if (SCENARIOS[i].id === id) {
        return SCENARIOS[i];
      }
    }
    return null;
  }

  function choosePhraseIndex(style, personality, page, tagIndex) {
    if (style === "restrained") {
      return (page + tagIndex) % 2;
    }
    if (style === "direct") {
      return 1 + ((page + tagIndex) % 2);
    }
    if (personality && personality.phraseBias !== null && personality.phraseBias !== undefined) {
      return (personality.phraseBias + page + tagIndex) % 3;
    }
    return page + tagIndex;
  }

  function blockedByPersonality(text, personality) {
    if (!personality || !personality.filter) {
      return false;
    }
    for (var i = 0; i < personality.filter.length; i++) {
      if (text.indexOf(personality.filter[i]) !== -1) {
        return true;
      }
    }
    return false;
  }

  function applyStyle(text, style) {
    var result = String(text);
    if (style === "restrained") {
      result = result
        .replace(/！/g, "。")
        .replace(/～/g, "。");
    } else if (style === "direct") {
      result = result
        .replace(/我有点/g, "我")
        .replace(/有点/g, "")
        .replace(/其实/g, "")
        .replace(/可能/g, "")
        .replace(/也许/g, "")
        .replace(/大概/g, "");
    }
    return cleanReply(result);
  }

  function splitSentences(text) {
    var matches = String(text).match(/[^。！？!?]+[。！？!?]?/g);
    if (!matches) {
      return [text];
    }
    return matches.map(function (part) {
      return part.trim();
    }).filter(function (part) {
      return part.length > 0;
    });
  }

  function applyLength(text, length) {
    var parts = splitSentences(text);
    if (length === "short") {
      if (parts.length <= 2) {
        var two = parts.join("");
        return { text: two, messages: [two] };
      }
      var shortText = parts[0] + parts[parts.length - 1];
      return { text: shortText, messages: [shortText] };
    }
    if (length === "triple") {
      if (parts.length > 3) {
        parts = [
          parts.slice(0, parts.length - 2).join(""),
          parts[parts.length - 2],
          parts[parts.length - 1]
        ];
      }
      return { text: parts.join(""), messages: parts };
    }
    return { text: text, messages: [text] };
  }

  function appendEmojiToResult(result, emoji) {
    if (!emoji) {
      return result;
    }
    if (result.messages.length > 1) {
      result.messages[result.messages.length - 1] = result.messages[result.messages.length - 1] + " " + emoji;
      result.text = result.messages.join("");
    } else {
      result.text = result.text + " " + emoji;
      result.messages = [result.text];
    }
    return result;
  }

  function buildCandidate(scenario, mode, group, page, tagIndex, options, personality, effectiveStyle) {
    var variants = group.variants;
    var emoji = "";
    if (options.emoji && options.style !== "restrained" && scenario.id !== "breakup") {
      emoji = EMOJI_BY_MOOD[scenario.mood] || "";
    }

    var fallback = null;
    for (var attempt = 0; attempt < 6; attempt++) {
      var variant = variants[(page + attempt) % variants.length];
      var phraseIndex = choosePhraseIndex(effectiveStyle, personality, page + attempt, tagIndex);
      var rawText = fillTemplate(variant, mode, scenario.mood, phraseIndex);
      if (blockedByPersonality(rawText, personality)) {
        continue;
      }

      var styledText = applyStyle(rawText, effectiveStyle);
      var result = applyLength(styledText, options.length);
      result = appendEmojiToResult(result, emoji);

      if (options.avoid.indexOf(result.text) === -1) {
        return result;
      }
      if (!fallback) {
        fallback = result;
      }
    }

    if (fallback) {
      return fallback;
    }

    var fallbackRaw = fillTemplate(
      variants[page % variants.length],
      mode,
      scenario.mood,
      choosePhraseIndex(effectiveStyle, personality, page, tagIndex)
    );
    var fallbackStyled = applyStyle(fallbackRaw, effectiveStyle);
    var fallbackResult = applyLength(fallbackStyled, options.length);
    return appendEmojiToResult(fallbackResult, emoji);
  }

  function analyze(raw, optionsRaw) {
    var options = normalizeOptions(optionsRaw);
    var scenario = scenarioForIntent(options.intent) || detect(raw);
    return {
      id: scenario.id,
      label: scenario.label,
      need: scenario.need,
      mood: scenario.mood
    };
  }

  function generate(rawMessage, modeId, page, optionsRaw) {
    var text = normalizeText(rawMessage);
    var mode = normalizeMode(modeId);
    var options = normalizeOptions(optionsRaw);
    var manualScenario = scenarioForIntent(options.intent);
    var scenario = manualScenario || detect(text);
    var p = Number(page) || 0;
    p = ((Math.floor(p) % 6) + 6) % 6;

    if (!text && !manualScenario) {
      return JSON.stringify({
        ok: false,
        error: "请先复制对方说的话，再读取或生成。",
        analysis: "",
        scenario: "",
        mode: mode,
        page: p,
        replies: []
      });
    }

    var personality = PERSONALITIES[options.personality] || PERSONALITIES.default;
    var effectiveStyle = options.style;
    if (effectiveStyle === "natural") {
      if (personality.direct) {
        effectiveStyle = "direct";
      } else if (personality.soften) {
        effectiveStyle = "restrained";
      }
    }

    var replyCount = options.count;
    var replies = [];
    var localAvoid = options.avoid.slice();
    for (var i = 0; i < replyCount; i++) {
      var groupIndex = replyCount === 6 ? Math.floor(i / 2) : i;
      var round = replyCount === 6 ? i % 2 : 0;
      var group = scenario.replies[groupIndex];
      var localOptions = {
        intent: options.intent,
        length: options.length,
        style: options.style,
        personality: options.personality,
        emoji: options.emoji,
        count: replyCount,
        avoid: localAvoid
      };
      var result = buildCandidate(
        scenario,
        mode,
        group,
        (p + round) % 6,
        groupIndex,
        localOptions,
        personality,
        effectiveStyle
      );
      replies.push({
        tag: group.tag,
        text: result.text,
        messages: result.messages
      });
      localAvoid.push(result.text);
    }

    return JSON.stringify({
      ok: true,
      analysis: scenario.label + " · " + scenario.need,
      scenario: scenario.id,
      mode: mode,
      page: p,
      intent: options.intent,
      length: options.length,
      style: effectiveStyle,
      personality: options.personality,
      emoji: options.emoji,
      count: options.count,
      replies: replies
    });
  }

  var HighEQEngine = {
    generate: generate,
    analyze: analyze,
    detect: detect,
    modes: MODES,
    scenarios: SCENARIOS,
    intents: INTENT_SCENARIOS,
    lengths: LENGTHS,
    styles: STYLES,
    personalities: PERSONALITIES
  };

  root.HighEQEngine = HighEQEngine;

  if (typeof module !== "undefined" && module.exports) {
    module.exports = HighEQEngine;
  }
})(typeof globalThis !== "undefined" ? globalThis : this);
