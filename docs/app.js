(function () {
  "use strict";

  var MODE_INFO = {
    amb: "有分寸地升温，适合还在试探的阶段。",
    love: "亲密、心疼，适合已经在一起的你们。",
    friend: "自然、有支持感，适合朋友或还没确定关系。",
    soothe: "先接住情绪，适合闹别扭、生气、冷战的时候。"
  };

  var TAG_CLASS = {
    "接住": "tag-empathy",
    "认错": "tag-empathy",
    "表态": "tag-empathy",
    "示弱": "tag-empathy",
    "升温": "tag-warm",
    "逗她": "tag-warm",
    "共情": "tag-warm",
    "试探": "tag-warm",
    "邀约": "tag-warm",
    "解释": "tag-warm",
    "确认": "tag-empathy",
    "落定": "tag-warm",
    "猛夸": "tag-warm",
    "彩虹屁": "tag-warm",
    "贴心": "tag-action",
    "行动": "tag-action",
    "保证": "tag-action",
    "替代": "tag-action"
  };

  var engine = window.HighEQEngine;
  var input = document.getElementById("message");
  var generateBtn = document.getElementById("generate");
  var pasteBtn = document.getElementById("paste");
  var clearBtn = document.getElementById("clear");
  var againBtn = document.getElementById("again");
  var modeHint = document.getElementById("modeHint");
  var modeChips = Array.prototype.slice.call(document.querySelectorAll(".mode-chip"));
  var output = document.getElementById("output");
  var empty = document.getElementById("empty");
  var replies = document.getElementById("replies");
  var analysisText = document.getElementById("analysisText");
  var samples = document.getElementById("samples");
  var toastEl = document.getElementById("toast");
  var installLine = document.querySelector(".install-line");
  var intentChips = Array.prototype.slice.call(document.querySelectorAll(".intent-chip"));
  var lengthChips = Array.prototype.slice.call(document.querySelectorAll(".option-chip[data-length]"));
  var styleChips = Array.prototype.slice.call(document.querySelectorAll(".option-chip[data-style]"));
  var countChips = Array.prototype.slice.call(document.querySelectorAll(".option-chip[data-count]"));
  var personalitySelect = document.getElementById("personalitySelect");
  var emojiToggle = document.getElementById("emojiToggle");

  var state = {
    mode: "amb",
    page: 0,
    replies: [],
    debounceTimer: null,
    toastTimer: null,
    settings: {
      intent: "auto",
      length: "normal",
      style: "natural",
      personality: "default",
      emoji: false,
      count: 6
    },
    recent: []
  };

  var SETTINGS_KEY = "heart-keyboard-settings-v2";

  function readStoredMode() {
    try {
      var stored = window.localStorage.getItem("heart-keyboard-mode");
      return MODE_INFO[stored] ? stored : "amb";
    } catch (error) {
      return "amb";
    }
  }

  function storeMode(mode) {
    try {
      window.localStorage.setItem("heart-keyboard-mode", mode);
    } catch (error) {
      /* 隐私模式下忽略存储失败 */
    }
  }

  function setMode(mode, persist) {
    state.mode = MODE_INFO[mode] ? mode : "amb";
    modeChips.forEach(function (chip) {
      var active = chip.getAttribute("data-mode") === state.mode;
      chip.classList.toggle("active", active);
      chip.setAttribute("aria-pressed", active ? "true" : "false");
    });
    modeHint.textContent = MODE_INFO[state.mode];
    if (persist) {
      storeMode(state.mode);
    }
  }

  function loadStoredSettings() {
    var defaults = {
      settings: {
        intent: "auto",
        length: "normal",
        style: "natural",
        personality: "default",
        emoji: false,
        count: 6
      },
      recent: []
    };
    var intents = ["auto", "coquettish", "apologize", "invite", "refuse", "makeup", "simp"];
    var lengths = ["short", "normal", "triple"];
    var styles = ["restrained", "natural", "direct"];
    var counts = [3, 6];
    var personalities = ["default", "sensitive", "slow", "lively", "direct", "independent", "clingy", "tough"];

    try {
      var parsed = JSON.parse(window.localStorage.getItem(SETTINGS_KEY) || "null");
      if (!parsed || typeof parsed !== "object") {
        return defaults;
      }
      var settings = parsed.settings || {};
      if (intents.indexOf(settings.intent) !== -1) {
        defaults.settings.intent = settings.intent;
      }
      if (lengths.indexOf(settings.length) !== -1) {
        defaults.settings.length = settings.length;
      }
      if (styles.indexOf(settings.style) !== -1) {
        defaults.settings.style = settings.style;
      }
      if (personalities.indexOf(settings.personality) !== -1) {
        defaults.settings.personality = settings.personality;
      }
      defaults.settings.emoji = settings.emoji === true;
      if (counts.indexOf(Number(settings.count)) !== -1) {
        defaults.settings.count = Number(settings.count);
      }
      if (Array.isArray(parsed.recent)) {
        defaults.recent = parsed.recent.filter(function (item) {
          return typeof item === "string" && item.length > 0;
        }).slice(0, 20);
      }
    } catch (error) {
      return defaults;
    }
    return defaults;
  }

  function persistSettings() {
    try {
      window.localStorage.setItem(SETTINGS_KEY, JSON.stringify({
        settings: state.settings,
        recent: state.recent
      }));
    } catch (error) {
      /* 隐私模式下忽略存储失败 */
    }
  }

  function syncSettingsUI() {
    intentChips.forEach(function (chip) {
      var active = chip.getAttribute("data-intent") === state.settings.intent;
      chip.classList.toggle("active", active);
      chip.setAttribute("aria-pressed", active ? "true" : "false");
    });
    lengthChips.forEach(function (chip) {
      var active = chip.getAttribute("data-length") === state.settings.length;
      chip.classList.toggle("active", active);
      chip.setAttribute("aria-pressed", active ? "true" : "false");
    });
    styleChips.forEach(function (chip) {
      var active = chip.getAttribute("data-style") === state.settings.style;
      chip.classList.toggle("active", active);
      chip.setAttribute("aria-pressed", active ? "true" : "false");
    });
    countChips.forEach(function (chip) {
      var active = Number(chip.getAttribute("data-count")) === state.settings.count;
      chip.classList.toggle("active", active);
      chip.setAttribute("aria-pressed", active ? "true" : "false");
    });
    personalitySelect.value = state.settings.personality;
    emojiToggle.checked = state.settings.emoji;
  }

  function settingChanged() {
    persistSettings();
    syncSettingsUI();
    if (input.value.trim()) {
      window.clearTimeout(state.debounceTimer);
      generate({ resetPage: true, scroll: false });
    }
  }

  function engineOptions() {
    var options = {
      intent: state.settings.intent,
      length: state.settings.length,
      style: state.settings.style,
      personality: state.settings.personality,
      emoji: state.settings.emoji,
      count: state.settings.count
    };
    if (state.recent.length) {
      options.avoid = state.recent.slice(0, 20);
    }
    return options;
  }

  function rememberUsed(reply) {
    if (!reply || typeof reply.text !== "string" || !reply.text) {
      return;
    }
    state.recent = [reply.text].concat(state.recent.filter(function (item) {
      return item !== reply.text;
    })).slice(0, 20);
    persistSettings();
  }

  function toast(message) {
    window.clearTimeout(state.toastTimer);
    toastEl.textContent = message;
    toastEl.classList.add("show");
    state.toastTimer = window.setTimeout(function () {
      toastEl.classList.remove("show");
    }, 2200);
  }

  function iconUse(id) {
    var svg = document.createElementNS("http://www.w3.org/2000/svg", "svg");
    svg.setAttribute("class", "icon");
    svg.setAttribute("aria-hidden", "true");
    var use = document.createElementNS("http://www.w3.org/2000/svg", "use");
    use.setAttribute("href", "#" + id);
    svg.appendChild(use);
    return svg;
  }

  function copyText(text) {
    if (navigator.clipboard && navigator.clipboard.writeText) {
      return navigator.clipboard.writeText(text).catch(function () {
        return fallbackCopy(text);
      });
    }
    return fallbackCopy(text);
  }

  function fallbackCopy(text) {
    return new Promise(function (resolve, reject) {
      var helper = document.createElement("textarea");
      helper.value = text;
      helper.setAttribute("readonly", "");
      helper.style.position = "fixed";
      helper.style.top = "-1000px";
      helper.style.opacity = "0";
      document.body.appendChild(helper);
      helper.select();
      helper.setSelectionRange(0, helper.value.length);
      var ok = false;
      try {
        ok = document.execCommand("copy");
      } catch (error) {
        ok = false;
      }
      document.body.removeChild(helper);
      if (ok) {
        resolve();
      } else {
        reject(new Error("copy failed"));
      }
    });
  }

  function scrollToOutput() {
    var smoothed = !window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    try {
      output.scrollIntoView({ behavior: smoothed ? "smooth" : "auto", block: "nearest" });
    } catch (error) {
      output.scrollIntoView();
    }
  }

  function showEmptyState() {
    state.replies = [];
    replies.textContent = "";
    output.hidden = true;
    empty.hidden = false;
  }

  function renderReplies(payload) {
    replies.textContent = "";
    state.replies = payload.replies;
    analysisText.textContent = payload.analysis;

    function makeCopyButton(copyValue, ariaLabel, onCopied) {
      var button = document.createElement("button");
      button.type = "button";
      button.className = "copy-btn";
      button.setAttribute("aria-label", ariaLabel);
      button.appendChild(iconUse("i-copy"));
      var label = document.createElement("span");
      label.textContent = "复制";
      button.appendChild(label);
      button.addEventListener("click", function () {
        copyText(copyValue).then(function () {
          onCopied();
          button.classList.add("copied");
          label.textContent = "已复制";
          button.setAttribute("aria-label", "已复制");
          button.replaceChildren(iconUse("i-check"), label);
          window.setTimeout(function () {
            button.classList.remove("copied");
            label.textContent = "复制";
            button.setAttribute("aria-label", ariaLabel);
            button.replaceChildren(iconUse("i-copy"), label);
          }, 1800);
        }).catch(function () {
          toast("自动复制没成功，请长按文字手动复制");
        });
      });
      return button;
    }

    payload.replies.forEach(function (reply, index) {
      var card = document.createElement("article");
      card.className = "reply-card";
      card.style.setProperty("--i", String(index));

      var messages = Array.isArray(reply.messages) && reply.messages.length > 0
        ? reply.messages
        : [reply.text];
      var isTriple = messages.length > 1;

      var head = document.createElement("div");
      head.className = "reply-head";

      var tag = document.createElement("span");
      tag.className = "tag " + (TAG_CLASS[reply.tag] || "tag-warm");
      tag.textContent = reply.tag;
      head.appendChild(tag);

      if (isTriple) {
        var splitBadge = document.createElement("span");
        splitBadge.className = "split-badge";
        splitBadge.textContent = "分 " + messages.length + " 条发";
        head.appendChild(splitBadge);
      } else {
        var copyBtn = makeCopyButton(
          reply.text,
          "复制第 " + (index + 1) + " 条回复",
          function () {
            rememberUsed(reply);
            toast("已复制，回聊天框长按粘贴发送");
          }
        );
        head.appendChild(copyBtn);
      }

      card.appendChild(head);

      if (isTriple) {
        var bubbles = document.createElement("div");
        bubbles.className = "reply-bubbles";
        messages.forEach(function (message, messageIndex) {
          var bubble = document.createElement("div");
          bubble.className = "reply-bubble";

          var bubbleText = document.createElement("p");
          bubbleText.className = "bubble-text";
          bubbleText.textContent = message;

          var bubbleCopy = makeCopyButton(
            message,
            "复制第 " + (messageIndex + 1) + " 条消息",
            function () {
              rememberUsed(reply);
              toast("已复制第 " + (messageIndex + 1) + " 条，发完再复制下一条");
            }
          );
          bubbleCopy.classList.add("bubble-copy");

          bubble.appendChild(bubbleText);
          bubble.appendChild(bubbleCopy);
          bubbles.appendChild(bubble);
        });
        card.appendChild(bubbles);
      } else {
        var text = document.createElement("p");
        text.className = "reply-text";
        text.textContent = reply.text;
        card.appendChild(text);
      }

      replies.appendChild(card);
    });

    empty.hidden = true;
    output.hidden = false;
  }

  function generate(options) {
    var opts = options || {};
    var text = input.value.trim();
    if (!text) {
      if (opts.notifyEmpty) {
        toast("先复制她的话，或直接在输入框里输入");
      }
      showEmptyState();
      return false;
    }

    if (opts.resetPage) {
      state.page = 0;
    }

    var payload;
    try {
      payload = JSON.parse(engine.generate(text, state.mode, state.page, engineOptions()));
    } catch (error) {
      toast("生成出了点问题，请再试一次");
      return false;
    }

    if (!payload || !payload.ok) {
      toast((payload && payload.error) || "没有生成出回复");
      return false;
    }

    renderReplies(payload);
    if (opts.scroll) {
      scrollToOutput();
    }
    return true;
  }

  async function pasteAndGenerate() {
    if (!navigator.clipboard || !navigator.clipboard.readText) {
      input.focus();
      toast("请长按输入框，手动粘贴她的话");
      return;
    }
    try {
      var text = await navigator.clipboard.readText();
      text = String(text || "").trim().slice(0, 1000);
      if (!text) {
        toast("剪贴板里没有文字，换一条复制试试");
        return;
      }
      input.value = text;
      generate({ resetPage: true, scroll: true });
    } catch (error) {
      input.focus();
      toast("没读到剪贴板，请长按输入框手动粘贴");
    }
  }

  function clearAll() {
    window.clearTimeout(state.debounceTimer);
    input.value = "";
    showEmptyState();
    input.focus();
    toast("已清空");
  }

  function regenerateBatch() {
    if (!input.value.trim()) {
      toast("先粘贴她的话，再换一批");
      input.focus();
      return;
    }
    state.page = (state.page + 1) % 6;
    generate({ scroll: false });
  }

  function applySample(text) {
    input.value = text;
    generate({ resetPage: true, scroll: true });
  }

  input.addEventListener("input", function () {
    window.clearTimeout(state.debounceTimer);
    var text = input.value.trim();
    if (!text) {
      showEmptyState();
      return;
    }
    state.debounceTimer = window.setTimeout(function () {
      generate({ resetPage: true, scroll: false });
    }, 420);
  });

  input.addEventListener("keydown", function (event) {
    if ((event.metaKey || event.ctrlKey) && event.key === "Enter") {
      event.preventDefault();
      window.clearTimeout(state.debounceTimer);
      generate({ resetPage: true, scroll: true, notifyEmpty: true });
    }
  });

  generateBtn.addEventListener("click", function () {
    window.clearTimeout(state.debounceTimer);
    generate({ resetPage: true, scroll: true, notifyEmpty: true });
  });

  pasteBtn.addEventListener("click", pasteAndGenerate);
  clearBtn.addEventListener("click", clearAll);
  againBtn.addEventListener("click", regenerateBatch);

  modeChips.forEach(function (chip) {
    chip.addEventListener("click", function () {
      setMode(chip.getAttribute("data-mode"), true);
      if (input.value.trim()) {
        window.clearTimeout(state.debounceTimer);
        generate({ resetPage: true, scroll: false });
      }
    });
  });

  intentChips.forEach(function (chip) {
    chip.addEventListener("click", function () {
      state.settings.intent = chip.getAttribute("data-intent") || "auto";
      settingChanged();
    });
  });

  lengthChips.forEach(function (chip) {
    chip.addEventListener("click", function () {
      state.settings.length = chip.getAttribute("data-length") || "normal";
      settingChanged();
    });
  });

  styleChips.forEach(function (chip) {
    chip.addEventListener("click", function () {
      state.settings.style = chip.getAttribute("data-style") || "natural";
      settingChanged();
    });
  });

  countChips.forEach(function (chip) {
    chip.addEventListener("click", function () {
      state.settings.count = Number(chip.getAttribute("data-count")) === 3 ? 3 : 6;
      settingChanged();
    });
  });

  personalitySelect.addEventListener("change", function () {
    state.settings.personality = personalitySelect.value;
    settingChanged();
  });

  emojiToggle.addEventListener("change", function () {
    state.settings.emoji = emojiToggle.checked;
    settingChanged();
  });

  samples.addEventListener("click", function (event) {
    var target = event.target.closest(".sample-chip");
    if (!target) {
      return;
    }
    applySample(target.getAttribute("data-text") || target.textContent.trim());
  });

  function isStandalone() {
    return (window.matchMedia && window.matchMedia("(display-mode: standalone)").matches) ||
      window.navigator.standalone === true;
  }

  function init() {
    var storedSettings = loadStoredSettings();
    state.settings = storedSettings.settings;
    state.recent = storedSettings.recent;
    syncSettingsUI();
    setMode(readStoredMode(), false);
    if (isStandalone() && installLine) {
      installLine.hidden = true;
    }

    if (input.value.trim()) {
      generate({ scroll: false });
    }

    if ("serviceWorker" in navigator) {
      window.addEventListener("load", function () {
        navigator.serviceWorker.register("./sw.js").catch(function () {
          /* 本地文件或离线预览时注册失败不影响使用 */
        });
      });
    }
  }

  init();
})();
