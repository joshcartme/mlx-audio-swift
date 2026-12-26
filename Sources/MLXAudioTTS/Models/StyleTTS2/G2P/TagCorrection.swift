import NaturalLanguage

/// Corrects word classes `NLTagger` gets wrong where the words around leave no doubt. Many
/// words are said differently as a verb, such as "tear", "close" and "object".
enum TagCorrection {
  private static let modals: Set<String> = [
    "will", "would", "shall", "should", "can", "could", "may", "might", "must", "cannot", "dare", "'ll", "’ll",
  ]
  /// Pronouns that are only ever objects.
  private static let objects: Set<String> = ["me", "him", "them", "us"]
  /// As in "so close a race".
  private static let degrees: Set<String> = ["so", "as", "too", "how", "very"]
  private static let afterClose: Set<String> = ["to", "by", "upon", "beside", "behind", "before", "under", "about", "together", "at", "against"]

  static func apply(to tokens: [MToken]) {
    for (index, token) in tokens.enumerated() {
      let before = index > 0 ? tokens[index - 1] : nil
      let next = index + 1 < tokens.count ? tokens[index + 1].text.lowercased() : ""
      if token.text.lowercased() == "close", !isInfinitive(before) {
        if afterClose.contains(next) {
          token.tag = .adverb
        } else if before?.tag == .determiner {
          // As in "it drew to its close".
          if ["", ".", ";", ":", "!", "?", "of"].contains(next) { token.tag = .noun }
        } else if index + 1 < tokens.count, tokens[index + 1].tag == .determiner,
                  !degrees.contains(before?.text.lowercased() ?? "") {
          token.tag = .verb
        }
      } else if token.tag == .noun || token.tag == .adjective, token.text.first?.isLowercase == true {
        let afterDescription = [.determiner, .number, .preposition].contains(before?.tag)
        if isInfinitive(before) || (objects.contains(next) && !afterDescription) { token.tag = .verb }
      }
    }
  }

  private static func isInfinitive(_ before: MToken?) -> Bool {
    guard let before else { return false }
    let word = before.text.lowercased()
    return (word == "to" && before.tag == .particle) || (modals.contains(word) && before.tag == .verb)
  }
}
