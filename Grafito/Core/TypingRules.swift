import Foundation

enum TypingRules {
    static func token(_ before: String) -> String {
        String(before.reversed().prefix { $0.isLetter || $0 == "'" || $0 == "’" }.reversed())
    }

    static func startsSentence(_ before: String) -> Bool {
        if before.isEmpty || before.last == "\n" { return true }
        guard before.last?.isWhitespace == true else { return false }
        return before.last(where: { !$0.isWhitespace }).map { ".!?…".contains($0) } ?? true
    }

    static func canCorrect(before: String, after: String) -> Bool {
        let word = token(before)
        guard (2...36).contains(word.count), word == word.lowercased() || word == word.capitalized,
              after.first?.isLetter != true, after.first?.isNumber != true else { return false }
        let prefix = before.dropLast(word.count)
        return prefix.last.map { $0.isWhitespace || "¿¡(\"“".contains($0) } ?? true
    }

    static func nearby(_ lhs: String, _ rhs: String) -> Bool {
        let a = Array(lhs.lowercased()), b = Array(rhs.lowercased())
        guard !a.isEmpty, !b.isEmpty, abs(a.count-b.count) <= 1 else { return false }
        if a.count == b.count {
            let differences = a.indices.filter { a[$0] != b[$0] }
            if differences.count <= 1 { return true }
            guard differences.count == 2, differences[1] == differences[0]+1 else { return false }
            let i = differences[0]
            return a[i] == b[i+1] && a[i+1] == b[i]
        }
        let (short,long) = a.count < b.count ? (a,b) : (b,a)
        let i = short.indices.first { short[$0] != long[$0] } ?? short.count
        return short[i...] == long[(i+1)...]
    }
}
