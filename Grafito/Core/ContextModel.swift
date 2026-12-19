import Foundation

struct ContextModel {
    var counts = [String: Int]()
    var following = [String: [String: Int]]()
    var accents = [String: [String]]()

    init(language: String) {
        guard let url = Bundle.main.url(forResource: "\(language)-counts", withExtension: "tsv"),
              let raw = try? String(contentsOf: url, encoding: .utf8) else { return }
        for line in raw.split(separator: "\n") {
            let fields = line.split(separator: "\t")
            guard let last = fields.last, let n = Int(last) else { continue }
            if fields.count == 2 {
                let word = String(fields[0])
                counts[word] = n
                let plain = Self.plain(word)
                if plain != word { accents[plain, default: []].append(word) }
            } else if fields.count == 3 {
                following[String(fields[0]), default: [:]][String(fields[1])] = n
            }
        }
    }

    static func plain(_ word: String) -> String {
        word.folding(options: .diacriticInsensitive, locale: Locale(identifier: "es_AR")).lowercased()
    }

    static func previous(_ context: String, dropping count: Int) -> String {
        let prefix = context.dropLast(count).reversed().drop(while: { $0 == " " })
        return String(prefix.prefix(while: { $0.isLetter }).reversed()).lowercased()
    }

    func next(_ previous: String) -> [String] {
        (following[previous] ?? [:]).sorted { a,b in
            a.value == b.value ? a.key < b.key : a.value > b.value
        }.prefix(3).map(\.key)
    }

    static func edgeEvidence(word: String, candidate: String, offsets: [Double]) -> Double {
        let a = Array(word), b = Array(candidate)
        guard a.count == b.count, offsets.count == a.count else { return 0 }
        let differences = a.indices.filter { a[$0] != b[$0] }
        guard differences.count == 1, let index = differences.first else { return 0 }
        for row in ["qwertyuiop","asdfghjklñ","zxcvbnm"] {
            let keys = Array(row)
            guard let from = keys.firstIndex(of: a[index]), let to = keys.firstIndex(of: b[index]),
                  abs(from-to) == 1 else { continue }
            return max(0,min(1,offsets[index] * Double(to-from)))
        }
        return 0
    }

    // Only revise an earlier token at a question boundary and in a complete greeting.
    static func greeting(in context: String) -> (original: String, replacement: String)? {
        let boundary = context.lastIndex(where: { ".!?¿¡\n".contains($0) })
        let tail = boundary.map { context[context.index(after: $0)...] } ?? context[...]
        let original = String(tail.drop(while: { $0 == " " }))
        let folded = plain(original)
        let phrase: String
        switch folded {
        case "como estas": phrase = "Cómo estás"
        case "hola como estas", "hola, como estas": phrase = "Hola, ¿cómo estás"
        default: return nil
        }
        let replacement = folded == "como estas" && boundary.map({ context[$0] != "¿" }) != false ? "¿" + phrase : phrase
        return (original, replacement)
    }
}
