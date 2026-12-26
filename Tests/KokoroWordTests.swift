import Foundation
import NaturalLanguage
import Testing
@testable import MLXAudioTTS

@Suite("Kokoro word times")
struct KokoroWordTests {
    private func model() throws -> KokoroModel {
        try KokoroModel.testInit(config: makeKokoroConfig())
    }

    private func token(_ text: String, _ phonemes: String?, _ whitespace: String = "") -> MToken {
        MToken(text: text, tokenRange: text.startIndex..<text.endIndex, whitespace: whitespace, phonemes: phonemes)
    }

    @Test func wordsShareTheSpaceBetweenThem() throws {
        let model = try model()
        let sound = String(try #require(model.config.vocab.keys.filter { $0 != " " }.min()))
        let text = "Oh no."
        let tokens = [token("Oh", sound, " "), token("no", sound), token(".", sound)]
        let words = model.words(in: text, tokens: tokens, durations: [13, 10, 4, 20, 6, 5])
        #expect(words.map { String(text[$0.range]) } == ["Oh", "no"])
        // Twenty half frames of lead, twenty of the first word, then half of the space's eight.
        #expect(words.map(\.start) == [0.25, 0.55])
        #expect(words.map(\.end) == [0.55, 1.1])
    }

    @Test func repeatedWordsKeepTheirOwnPlaces() throws {
        let model = try model()
        let sound = String(try #require(model.config.vocab.keys.filter { $0 != " " }.min()))
        let text = "no no"
        let words = model.words(
            in: text, tokens: [token("no", sound, " "), token("no", sound)], durations: [3, 5, 5, 5, 3])
        #expect(words.map { text.distance(from: text.startIndex, to: $0.range.lowerBound) } == [0, 3])
    }

    @Test func tooFewDurationsGiveNoWords() throws {
        #expect(try model().words(in: "no", tokens: [token("no", "n")], durations: [3, 3]).isEmpty)
    }
}
