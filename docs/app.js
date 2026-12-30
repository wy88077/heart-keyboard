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
    "升温": "tag-warm",
    "行动": "tag-action"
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

  var state = {
    mode: "amb",
    page: 0,
    replies: [],
    debounceTimer: null,
    toastTimer: null
  };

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

    payload.replies.forEach(function (reply, index) {
      var card = document.createElement("article");
      card.className = "reply-card";
      card.style.setProperty("--i", String(index));

      var head = document.createElement("div");
      head.className = "reply-head";

      var tag = document.createElement("span");
      tag.className = "tag " + (TAG_CLASS[reply.tag] || "tag-warm");
      tag.textContent = reply.tag;
      head.appendChild(tag);

      var copyBtn = document.createElement("button");
      copyBtn.type = "button";
      copyBtn.className = "copy-btn";
      copyBtn.setAttribute("aria-label", "复制第 " + (index + 1) + " 条回复");
      copyBtn.appendChild(iconUse("i-copy"));
      var copyLabel = document.createElement("span");
      copyLabel.textContent = "复制";
      copyBtn.appendChild(copyLabel);
      copyBtn.addEventListener("click", function () {
        copyText(reply.text).then(function () {
          copyBtn.classList.add("copied");
          copyLabel.textContent = "已复制";
          copyBtn.setAttribute("aria-label", "已复制第 " + (index + 1) + " 条回复");
          copyBtn.replaceChildren(iconUse("i-check"), copyLabel);
          toast("已复制，回聊天框长按粘贴发送");
          window.setTimeout(function () {
            copyBtn.classList.remove("copied");
            copyLabel.textContent = "复制";
            copyBtn.setAttribute("aria-label", "复制第 " + (index + 1) + " 条回复");
            copyBtn.replaceChildren(iconUse("i-copy"), copyLabel);
          }, 1800);
        }).catch(function () {
          toast("自动复制没成功，请长按文字手动复制");
        });
      });
      head.appendChild(copyBtn);

      var text = document.createElement("p");
      text.className = "reply-text";
      text.textContent = reply.text;

      card.appendChild(head);
      card.appendChild(text);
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
      payload = JSON.parse(engine.generate(text, state.mode, state.page));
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
