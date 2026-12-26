import Foundation
import NaturalLanguage
import Testing
@testable import MLXAudioTTS

/// Tokens with the tags `NLTagger` gives them, so the tests don't depend on its version.
private func tokens(_ words: (String, NLTag, String)...) -> [MToken] {
    let text = words.map { $0.0 + $0.2 }.joined()
    var start = text.startIndex
    return words.map { word, tag, whitespace in
        let end = text.index(start, offsetBy: word.count)
        defer { start = text.index(end, offsetBy: whitespace.count) }
        return MToken(text: word, tokenRange: start..<end, tag: tag, whitespace: whitespace)
    }
}

@Suite("English word class corrections")
struct EnglishTagCorrectionTests {
    private func corrected(_ words: [MToken], at index: Int) -> NLTag? {
        TagCorrection.apply(to: words)
        return words[index].tag
    }

    @Test func nounBeforeAnObjectPronounIsAVerb() {
        #expect(corrected(tokens(("servant", .noun, " "), ("tear", .noun, " "), ("me", .pronoun, "")), at: 1) == .verb)
        #expect(corrected(tokens(("never", .adverb, " "), ("dare", .verb, " "), ("refuse", .noun, "")), at: 2) == .verb)
        #expect(corrected(tokens(("a", .determiner, " "), ("tear", .noun, " "), ("fell", .verb, "")), at: 1) == .noun)
        #expect(corrected(tokens(("the", .determiner, " "), ("present", .noun, " "), ("us", .pronoun, "")), at: 1) == .noun)
    }

    @Test func close() {
        #expect(corrected(tokens(("sat", .verb, " "), ("close", .verb, " "), ("to", .preposition, "")), at: 1) == .adverb)
        #expect(corrected(tokens(("to", .particle, " "), ("close", .verb, " "), ("at", .preposition, "")), at: 1) == .verb)
        #expect(corrected(tokens(("out", .adverb, " "), ("close", .adverb, " "), ("the", .determiner, "")), at: 1) == .verb)
        #expect(corrected(tokens(("so", .adverb, " "), ("close", .adjective, " "), ("a", .determiner, "")), at: 1) == .adjective)
        #expect(corrected(tokens(("its", .determiner, " "), ("close", .adjective, ""), (".", .sentenceTerminator, "")), at: 1) == .noun)
    }
}
