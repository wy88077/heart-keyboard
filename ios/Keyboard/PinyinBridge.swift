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
            globalThis.__wyPinyinSnapshot = function () {
              var e = globalThis.__wyPinyin;
              var list = [];
              try { list = e.list().map(function (c) { return c.w; }); } catch (e2) {}
              return {
                preedit: String(e.preedit || ""),
                display: String(e.displayPreedit || ""),
                candidates: list.slice(0, 5),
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
