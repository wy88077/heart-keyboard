import Foundation
import JavaScriptCore

struct PinyinResult: Decodable {
    let type: String
    let text: String?
}

struct PinyinState: Decodable {
    let preedit: String
    let display: String
    let candidates: [String]
    let page: Int
    let pageCount: Int
    let allCandidates: [String]
    let syllables: [String]
    let activeSyllable: String?
}

struct PinyinActionResult: Decodable {
    let result: PinyinResult
    let state: PinyinState
}

/// MIT-licensed offline Pinyin engine (`@startsi/pinyin-core`) running inside JavaScriptCore.
final class PinyinBridge {
    private let context: JSContext?
    private let ready: Bool

    init() {
        guard
            let url = Bundle.main.url(forResource: "pinyin", withExtension: "js"),
            let source = try? String(contentsOf: url, encoding: .utf8),
            let context = JSContext()
        else {
            self.context = nil
            self.ready = false
            return
        }

        context.exceptionHandler = { _, exception in
            if let exception = exception {
                NSLog("%@", "PinyinBridge JavaScript error: \(exception.toString() ?? "")")
            }
        }
        context.evaluateScript(source)
        context.evaluateScript("""
        (function () {
          try {
            if (!globalThis.WanYiPinyin) { throw new Error("WanYiPinyin not loaded"); }
            if (globalThis.WanYiPinyin.preloadLexicon) {
              try { globalThis.WanYiPinyin.preloadLexicon(); } catch (e) {}
            }
            globalThis.__wyPinyin = new globalThis.WanYiPinyin.PinyinEngine({
              mode: "pinyin",
              useLm: false,
              pageSize: 5,
              fuzzy: true,
              enableInitials: true,
              enableNames: true
            });
            globalThis.__wyPinyinToDigits = function (pinyin) {
              var map = { a: "2", b: "2", c: "2", d: "3", e: "3", f: "3", g: "4", h: "4", i: "4", j: "5", k: "5", l: "5", m: "6", n: "6", o: "6", p: "7", q: "7", r: "7", s: "7", t: "8", u: "8", v: "8", w: "9", x: "9", y: "9", z: "9" };
              var out = "";
              for (var i = 0; i < pinyin.length; i++) {
                var digit = map[pinyin.charAt(i)];
                if (!digit) return "";
                out += digit;
              }
              return out;
            };
            globalThis.__wyPinyinSnapshot = function () {
              var e = globalThis.__wyPinyin;
              var list = [];
              var all = [];
              var syllables = [];
              var active = "";
              try { list = e.list().map(function (c) { return c.w; }); } catch (e2) {}
              try { all = e.all().map(function (c) { return c.w; }); } catch (e3) {}
              try {
                syllables = e.syllableOptions(20) || [];
                var preeditLength = String(e.preedit || "").length;
                syllables.sort(function (a, b) {
                  var aComplete = globalThis.__wyPinyinToDigits(a).length === preeditLength ? 0 : 1;
                  var bComplete = globalThis.__wyPinyinToDigits(b).length === preeditLength ? 0 : 1;
                  return aComplete - bComplete;
                });
              } catch (e4) {}
              try { active = e.activeSyllable || ""; } catch (e5) {}
              var displayText = "";
              try { displayText = String(active || e.displayPreedit || ""); } catch (e6) {}
              if (String(e.inputMode || "") === "t9" && displayText) {
                try {
                  if (globalThis.WanYiPinyin && globalThis.WanYiPinyin.splitSyllables) {
                    var parts = globalThis.WanYiPinyin.splitSyllables(displayText);
                    if (parts && parts.length > 1) displayText = parts.join("'");
                  }
                } catch (e7) {}
              }
              return {
                preedit: String(e.preedit || ""),
                display: displayText,
                candidates: list.slice(0, 5),
                allCandidates: all,
                syllables: syllables,
                activeSyllable: active,
                page: Number(e.page || 0),
                pageCount: Math.max(1, Number(e.pageCount || 1))
              };
            };
            globalThis.__wyPinyinDo = function (key) {
              var e = globalThis.__wyPinyin;
              var result;
              try { result = e.press(key); } catch (e2) { result = { type: "error", message: String(e2) }; }
              return JSON.stringify({ result: result, state: globalThis.__wyPinyinSnapshot() });
            };
            globalThis.__wyPinyinChar = function (ch) {
              return globalThis.__wyPinyinDo({ t: "char", v: String(ch) });
            };
            globalThis.__wyPinyinSelect = function (i) {
              return globalThis.__wyPinyinDo({ t: "select", i: Number(i) });
            };
            globalThis.__wyPinyinSelectAbs = function (index) {
              var e = globalThis.__wyPinyin;
              var size = Math.max(1, Number(e.pageSize) || 5);
              var idx = Math.max(0, Math.floor(Number(index) || 0));
              var all = [];
              try { all = e.all(); } catch (e2) {}
              if (idx >= all.length) {
                return JSON.stringify({ result: { type: "unhandled" }, state: globalThis.__wyPinyinSnapshot() });
              }
              e.page = Math.floor(idx / size);
              var result;
              try { result = e.select(idx % size); } catch (e3) { result = { type: "error", message: String(e3) }; }
              return JSON.stringify({ result: result, state: globalThis.__wyPinyinSnapshot() });
            };
            globalThis.__wyPinyinSetSyllable = function (pinyin) {
              var e = globalThis.__wyPinyin;
              try { e.setSyllableFilter(pinyin ? String(pinyin) : null); } catch (e2) {}
              e.page = 0;
              return JSON.stringify(globalThis.__wyPinyinSnapshot());
            };
            globalThis.__wyPinyinKey = function (t) {
              return globalThis.__wyPinyinDo({ t: String(t) });
            };
            globalThis.__wyPinyinSetMode = function (mode) {
              var e = globalThis.__wyPinyin;
              if (mode === "t9" && globalThis.WanYiPinyin.preloadT9) {
                try { globalThis.WanYiPinyin.preloadT9(); } catch (e2) {}
              }
              e.setOptions({
                mode: mode,
                useLm: false,
                pageSize: 5,
                fuzzy: true,
                enableInitials: true,
                enableNames: true
              });
              e.reset();
              return JSON.stringify(globalThis.__wyPinyinSnapshot());
            };
            globalThis.__wyPinyinReset = function () {
              globalThis.__wyPinyin.reset();
              return JSON.stringify(globalThis.__wyPinyinSnapshot());
            };
            globalThis.__wyPinyinContext = function (text) {
              try { globalThis.__wyPinyin.setContext(String(text || "")); } catch (e) {}
            };
            globalThis.__wyPinyinCommitted = function (word) {
              try { globalThis.__wyPinyin.notifyCommitted(String(word || "")); } catch (e) {}
            };
            globalThis.__wyPinyinReady = true;
          } catch (error) {
            globalThis.__wyPinyinReady = false;
            globalThis.__wyPinyinLoadError = String(error);
          }
        })();
        """)
        self.context = context
        self.ready = context.objectForKeyedSubscript("__wyPinyinReady")?.toBool() ?? false
        if !self.ready, let err = context.objectForKeyedSubscript("__wyPinyinLoadError")?.toString() {
            NSLog("%@", "PinyinBridge failed to initialize: \(err)")
        }
    }

    var isAvailable: Bool {
        ready
    }

    func setMode(_ mode: String) -> PinyinState? {
        decodeState(invoke("__wyPinyinSetMode", [mode]))
    }

    func char(_ character: String) -> PinyinActionResult? {
        decodeAction(invoke("__wyPinyinChar", [character]))
    }

    func select(_ index: Int) -> PinyinActionResult? {
        decodeAction(invoke("__wyPinyinSelect", [index]))
    }

    func selectAbsolute(_ index: Int) -> PinyinActionResult? {
        decodeAction(invoke("__wyPinyinSelectAbs", [index]))
    }

    func setSyllableFilter(_ syllable: String?) -> PinyinState? {
        decodeState(invoke("__wyPinyinSetSyllable", [syllable ?? ""]))
    }

    func key(_ type: String) -> PinyinActionResult? {
        decodeAction(invoke("__wyPinyinKey", [type]))
    }

    func reset() -> PinyinState? {
        decodeState(invoke("__wyPinyinReset"))
    }

    func setContext(_ text: String) {
        _ = invoke("__wyPinyinContext", [String(text.suffix(300))])
    }

    func committed(_ word: String) {
        _ = invoke("__wyPinyinCommitted", [word])
    }

    private func invoke(_ name: String, _ arguments: [Any] = []) -> String? {
        guard let context = context, ready else {
            return nil
        }
        guard let function = context.objectForKeyedSubscript(name), !function.isUndefined else {
            return nil
        }
        return function.call(withArguments: arguments)?.toString()
    }

    private func decodeAction(_ json: String?) -> PinyinActionResult? {
        guard let json = json, let data = json.data(using: .utf8) else {
            return nil
        }
        return try? JSONDecoder().decode(PinyinActionResult.self, from: data)
    }

    private func decodeState(_ json: String?) -> PinyinState? {
        guard let json = json, let data = json.data(using: .utf8) else {
            return nil
        }
        return try? JSONDecoder().decode(PinyinState.self, from: data)
    }
}
