import Foundation

struct ExpressionCatalog: Decodable {
    struct Group: Decodable {
        let label: String
        let name: String
        let items: [String]
    }

    let en: [String: String]
    let es: [String: String]
    let groups: [Group]

    static func load() -> Self {
        guard let url = Bundle.main.url(forResource: "Expressions", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let catalog = try? JSONDecoder().decode(Self.self, from: data) else {
            return Self(en: [:], es: [:], groups: [])
        }
        return catalog
    }

    func match(context: String, word: String, spanish: Bool) -> (text: String, value: String)? {
        guard !word.isEmpty, context.hasSuffix(word) else { return nil }
        let words = spanish ? es : en
        let prefix = context.dropLast(word.count)
        if prefix.last == " " {
            let previous = prefix.dropLast().reversed().prefix { $0.isLetter }
            let phrase = String(previous.reversed()) + " " + word
            if let value = words[phrase.lowercased()] { return (phrase, value) }
        }
        return words[word.lowercased()].map { (word, $0) }
    }
}
