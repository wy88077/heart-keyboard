import Foundation
import JavaScriptCore

struct ReplyOption: Decodable {
    let tag: String
    let text: String
}

struct ReplyPayload: Decodable {
    let ok: Bool
    let error: String?
    let analysis: String
    let replies: [ReplyOption]
}

/// 把网页版同一份 engine.js 放进 JavaScriptCore 里执行。
/// 全程本地计算，没有任何联网请求。
final class ReplyEngine {
    private let context: JSContext?

    init() {
        guard
            let url = Bundle.main.url(forResource: "engine", withExtension: "js"),
            let source = try? String(contentsOf: url, encoding: .utf8),
            let context = JSContext()
        else {
            self.context = nil
            return
        }

        context.exceptionHandler = { _, exception in
            if let exception = exception {
                NSLog("ReplyEngine JavaScript error: \(exception.toString() ?? "")")
            }
        }
        context.evaluateScript(source)
        self.context = context
    }

    var isAvailable: Bool {
        context != nil
    }

    func generate(message: String, mode: String, page: Int) -> ReplyPayload? {
        guard
            let context = context,
            let engine = context.objectForKeyedSubscript("HighEQEngine"),
            let result = engine.invokeMethod(
                "generate",
                withArguments: [message, mode, NSNumber(value: page)]
            ),
            let json = result.toString(),
            let data = json.data(using: .utf8)
        else {
            return nil
        }

        return try? JSONDecoder().decode(ReplyPayload.self, from: data)
    }
}
