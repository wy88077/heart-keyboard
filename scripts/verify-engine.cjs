#!/usr/bin/env node
/*
 * 本地检查回复引擎：
 *   node scripts/verify-engine.cjs
 * 会检查每个场景 × 每种语气 × 6 个批次，是否有占位符没替换、重复标点、
 * 空回复或过长短句，并验证一批常见输入的意图识别。
 */
const path = require("path");
const engine = require(path.join(__dirname, "..", "docs", "engine.js"));

const modes = ["amb", "love", "friend", "soothe"];
const issues = [];

for (const scenario of engine.scenarios) {
  for (const mode of modes) {
    for (let page = 0; page < 6; page += 1) {
      const payload = JSON.parse(engine.generate(`测试 ${scenario.id}`, mode, page));
      if (!payload.ok) {
        issues.push(`${scenario.id}/${mode}/${page}: 返回失败`);
      }
      for (const reply of payload.replies) {
        if (/\{(mode|addr)\}/.test(reply.text)) {
          issues.push(`${scenario.id}/${mode}/${page}: 未替换的占位符 -> ${reply.text}`);
        }
        if (/。。|？？|！！|，。|。，|。？|？。|，！|！，/.test(reply.text)) {
          issues.push(`${scenario.id}/${mode}/${page}: 重复标点 -> ${reply.text}`);
        }
        if (!reply.text || reply.text.length > 100) {
          issues.push(`${scenario.id}/${mode}/${page}: 长度异常 ${reply.text.length} -> ${reply.text}`);
        }
      }
    }
  }
}

const fixtures = [
  ["今天加班好累啊，感觉整个人被掏空了", "tired"],
  ["我真的好难过，想哭", "sad"],
  ["你怎么总是不回我消息", "conflict"],
  ["你怎么总是不理我", "conflict"],
  ["我没事", "withdrawn"],
  ["嗯", "cold"],
  ["对不起，是我不好", "apology"],
  ["我今天升职了！", "happy"],
  ["我有点想你了", "miss"],
  ["你觉得我穿这条裙子好看吗", "looks"],
  ["我睡不着", "sleep"],
  ["我是不是很差劲", "selfdoubt"],
  ["在干嘛", "daily"],
  ["晚安", "goodnight"],
  ["谢谢你这段时间照顾我", "thanks"],
  ["我今天被老板骂了", "work"],
  ["我今天被老板骂了，好委屈", "work"],
  ["今天好冷啊", "weather"],
  ["我饿了", "food"],
  ["早安", "greeting"],
  ["你辛苦了", "cared"],
  ["我想跟你表白", "confession"],
  ["我今天好无聊", "bored"],
  ["行", "agree"],
  ["好", "agree"],
  ["好的", "agree"]
];

const failedFixtures = fixtures.filter(([text, expected]) => engine.analyze(text).id !== expected);

const featureIssues = [];
const newIntents = ["coquettish", "apologize", "invite", "refuse", "makeup", "simp"];
for (const intent of newIntents) {
  for (const mode of modes) {
    for (let page = 0; page < 6; page += 1) {
      const payload = JSON.parse(engine.generate("测试", mode, page, {
        intent,
        length: "triple",
        emoji: true,
        personality: "sensitive"
      }));
      if (!payload.ok || payload.scenario !== intent) {
        featureIssues.push(`${intent}/${mode}/${page}: 场景没有生效`);
        continue;
      }
      for (const reply of payload.replies) {
        if (!Array.isArray(reply.messages) || reply.messages.length < 1) {
          featureIssues.push(`${intent}/${mode}/${page}: 缺少三连发消息数组`);
        }
      }
    }
  }
}

for (const length of ["short", "normal", "triple"]) {
  for (const style of ["restrained", "natural", "direct"]) {
    for (const personality of Object.keys(engine.personalities)) {
      const payload = JSON.parse(engine.generate("今天加班好累啊", "love", 0, {
        length,
        style,
        personality,
        emoji: true
      }));
      if (!payload.ok || payload.replies.length !== 3) {
        featureIssues.push(`${length}/${style}/${personality}: 组合生成失败`);
      }
    }
  }
}

const avoidedPayload = JSON.parse(engine.generate("今天加班好累啊", "amb", 0));
const avoidedText = avoidedPayload.replies[0].text;
const avoidPayload = JSON.parse(engine.generate("今天加班好累啊", "amb", 0, { avoid: [avoidedText] }));
if (avoidPayload.replies[0].text === avoidedText) {
  featureIssues.push("avoid: 最近用过的回复没有被避开");
}

for (const length of ["short", "normal", "triple"]) {
  for (const style of ["restrained", "natural", "direct"]) {
    const six = JSON.parse(engine.generate("今天加班好累啊", "amb", 0, {
      count: 6,
      length,
      style
    }));
    if (!six.ok || six.replies.length !== 6) {
      featureIssues.push(`候选6条/${length}/${style}: 数量不对`);
    }
  }
}

console.log(`场景数量: ${engine.scenarios.length}`);
console.log(`生成检查: ${engine.scenarios.length * modes.length * 6} 组`);
console.log(`结构/标点/长度问题: ${issues.length}`);
console.log(`意图识别用例: ${fixtures.length}，未通过: ${failedFixtures.length}`);
console.log(`扩展功能检查（场景/长度/风格/性格/防重复）: 未通过 ${featureIssues.length}`);

if (issues.length || failedFixtures.length || featureIssues.length) {
  for (const issue of issues) console.error(issue);
  for (const [text, expected] of failedFixtures) {
    console.error(`识别不符: "${text}" -> 期望 ${expected}，实际 ${engine.analyze(text).id}`);
  }
  for (const issue of featureIssues) console.error(issue);
  process.exit(1);
}
console.log("全部通过。");
