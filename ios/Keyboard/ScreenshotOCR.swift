import UIKit
import Vision

enum ScreenshotOCRError: LocalizedError {
    case noText
    case failed(String)

    var errorDescription: String? {
        switch self {
        case .noText:
            return "截图里没认出文字"
        case .failed(let message):
            return "识别失败：\(message)"
        }
    }
}

enum ScreenshotOCR {
    private struct Line {
        let text: String
        let minX: CGFloat
        let minY: CGFloat
        let maxY: CGFloat
        let hasCJK: Bool
    }

    static func extractLatestIncomingMessage(from image: UIImage, completion: @escaping (Result<String, Error>) -> Void) {
        guard let cgImage = image.cgImage else {
            completion(.failure(ScreenshotOCRError.failed("图片读不出来")))
            return
        }

        DispatchQueue.global(qos: .userInitiated).async {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["zh-Hans", "en-US"]
            request.usesLanguageCorrection = true

            do {
                let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
                try handler.perform([request])
            } catch {
                DispatchQueue.main.async {
                    completion(.failure(ScreenshotOCRError.failed(error.localizedDescription)))
                }
                return
            }

            let observations = request.results ?? []
            var lines: [Line] = []
            for observation in observations {
                guard let candidate = observation.topCandidates(1).first else { continue }
                let text = candidate.string.trimmingCharacters(in: .whitespacesAndNewlines)
                if text.isEmpty { continue }
                let box = observation.boundingBox
                if Self.isInterfaceChrome(text) { continue }
                let hasCJK = text.unicodeScalars.contains { scalar in
                    (0x4E00...0x9FFF).contains(Int(scalar.value))
                }
                lines.append(Line(
                    text: text,
                    minX: box.minX,
                    minY: box.minY,
                    maxY: box.maxY,
                    hasCJK: hasCJK
                ))
            }

            let eligible = lines.filter { line in
                line.minX < 0.38 && line.minY > 0.18 && line.minY < 0.92
            }
            let cjkEligible = eligible.filter { $0.hasCJK }
            let pool = cjkEligible.isEmpty ? eligible : cjkEligible
            let fallback = lines.sorted { $0.minY < $1.minY }
            let poolSorted = pool.sorted { $0.minY < $1.minY }
            guard let chosen = poolSorted.first ?? fallback.first else {
                DispatchQueue.main.async {
                    completion(.failure(ScreenshotOCRError.noText))
                }
                return
            }

            // If the message wrapped over several lines, include the lines immediately above it.
            var parts = [chosen.text]
            var lastY = chosen.maxY
            for line in fallback where line.minY > lastY && line.minY - lastY < 0.055 && line.minX < 0.38 {
                if !parts.contains(line.text), parts.count < 3 {
                    parts.insert(line.text, at: 0)
                    lastY = line.maxY
                }
            }
            let extracted = parts.joined(separator: " ")
            DispatchQueue.main.async {
                completion(.success(extracted))
            }
        }
    }

    private static func isInterfaceChrome(_ text: String) -> Bool {
        let compact = text.replacingOccurrences(of: " ", with: "")
        if compact.range(of: #"^\d{1,2}:\d{2}$"#, options: .regularExpression) != nil {
            return true
        }
        let exact = [
            "微信", "返回", "更多", "发送", "发送消息", "按住说话", "按住 说话",
            "语音", "表情", "键盘", "换行", "空格", "清空", "只看文字", "搜索"
        ]
        return exact.contains(compact)
    }
}
