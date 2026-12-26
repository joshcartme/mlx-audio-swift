import Foundation
@preconcurrency import MLX
import MLXAudioCore

/// A word of the text and when it is said, in seconds from the start of the audio.
public struct KokoroWord: Sendable, Equatable {
    public let range: Range<String.Index>
    public let start: Double
    public let end: Double
}

extension KokoroModel {
    /// `generate` for English, plus when each word is said. The model's text processor must be a
    /// `MisakiTextProcessor`.
    public func generateWithWords(
        text: String, voice: String
    ) throws -> (audio: [Float], words: [KokoroWord]) {
        guard let processor = textProcessor as? MisakiTextProcessor else {
            throw AudioGenerationError.modelNotInitialized("Word times need a MisakiTextProcessor")
        }
        let language = KokoroMultilingualProcessor.languageForVoice(voice)
        let (phonemes, tokens) = try processor.phonemize(text: text, language: language)
        let ids = tokenize(phonemes)
        guard !ids.isEmpty else { throw AudioGenerationError.invalidInput("Nothing to say") }
        guard ids.count <= maxTokenCount else {
            throw AudioGenerationError.invalidInput(
                "Input too long: \(ids.count) tokens exceeds max \(maxTokenCount)")
        }
        let style: MLXArray = try loadVoice(named: voice)
        let row = min(ids.count, style.shape[0]) - 1
        let (audio, durations) = self(
            inputIds: MLXArray([0] + ids.map { Int32($0) } + [0]).reshaped([1, -1]),
            refS: style[row..<(row + 1)], speed: speed)
        let samples = audio.reshaped([-1]).asType(.float32)
        eval(samples, durations)
        let words = words(in: text, tokens: tokens, durations: durations.asArray(Int32.self))
        return (samples.asArray(Float.self), words)
    }

    /// Shares the frames out as misaki's `join_timestamps` does: half of a space to the word on
    /// each side of it. Times are counted in half frames, 80 to the second.
    func words(in text: String, tokens: [MToken], durations: [Int32]) -> [KokoroWord] {
        guard durations.count > 2 else { return [] }
        let frames = durations.map(Double.init)
        let last = frames.count - 1
        var left = 2 * max(0, frames[0] - 3), right = left
        var index = 1, cursor = text.startIndex
        var words: [KokoroWord] = []
        for token in tokens {
            guard index < last else { break }
            let range = text.range(of: token.text, range: cursor..<text.endIndex)
            if let range { cursor = range.upperBound }
            guard let phonemes = token.phonemes else {
                if !token.whitespace.isEmpty {
                    index += 1
                    left = right + frames[min(index, last)]
                    right = left + frames[min(index, last)]
                    index += 1
                }
                continue
            }
            let next = index + tokenize(phonemes).count
            guard next <= last else { break }
            let space = token.whitespace.isEmpty ? 0 : frames[next]
            let start = left / 80
            left = right + 2 * frames[index..<next].reduce(0, +) + space
            if let range, token.text.contains(where: { $0.isLetter || $0.isNumber }) {
                words.append(KokoroWord(range: range, start: start, end: left / 80))
            }
            right = left + space
            index = next + (token.whitespace.isEmpty ? 0 : 1)
        }
        return words
    }
}
