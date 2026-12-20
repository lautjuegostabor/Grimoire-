import Foundation
import SQLite3

// The build converts the Gboard es_AR FST into these read-only word and context tables.
// Lower costs are more likely. Missing arcs back off to progressively shorter histories.
final class SpanishPrediction {
    struct Match {
        let word: String
        let cost: Int
        let contextual: Bool
    }
    struct Suggestions {
        var repairs = [Match]()
        var completions = [String]()
        var literal: Match?
    }
    private struct History {
        var costs = [Int: Int]()
        var top = [Int]()
        var penalty = 0
    }

    private let db: OpaquePointer
    private var cachedTokens: [String]?
    private var histories = [History]()
    private static let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    init?(url: URL?) {
        guard let path = url?.path else { return nil }
        var handle: OpaquePointer?
        guard sqlite3_open_v2(path, &handle, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let connection = handle else {
            sqlite3_close(handle)
            return nil
        }
        db = connection
    }

    deinit { sqlite3_close(db) }

    private func rows(_ sql: String, _ bindings: [String], visit: (OpaquePointer) -> Void) {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, let statement else { return }
        defer { sqlite3_finalize(statement) }
        for (i, value) in bindings.enumerated() {
            sqlite3_bind_text(statement, Int32(i + 1), value, -1, Self.transient)
        }
        while sqlite3_step(statement) == SQLITE_ROW { visit(statement) }
    }

    static func historyTokens(_ prefix: Substring) -> [String] {
        var rest = prefix
        var tokens = [String]()
        while tokens.count < 2 {
            while let c = rest.last, c.isWhitespace && !c.isNewline { rest = rest.dropLast() }
            let reversed = rest.reversed().prefix(while: { $0.isLetter })
            guard !reversed.isEmpty else { break }
            tokens.append(String(reversed.reversed()))
            rest = rest.dropLast(reversed.count)
        }
        return tokens
    }

    private func loadHistory(_ tokens: [String]) {
        guard tokens != cachedTokens else { return }
        cachedTokens = tokens
        histories = []
        var ids = [Int]()
        for token in tokens {
            var id: Int?
            rows("SELECT id FROM words WHERE word IN (?,?) ORDER BY cost LIMIT 1", [token, token.lowercased()]) {
                id = Int(sqlite3_column_int($0, 0))
            }
            guard let id else { break }
            ids.append(id)
        }
        guard let recent = ids.first else { return }
        for older in (ids.count == 2 ? [ids[1], 0] : [0]) {
            rows("SELECT penalty,arcs FROM history WHERE older=? AND recent=?", [String(older), String(recent)]) { row in
                var history = History()
                history.penalty = Int(sqlite3_column_int(row, 0))
                if let buffer = sqlite3_column_blob(row, 1)?.assumingMemoryBound(to: UInt8.self) {
                    let length = Int(sqlite3_column_bytes(row, 1))
                    for i in stride(from: 0, to: length, by: 3) {
                        let id = Int(buffer[i]) | Int(buffer[i + 1]) << 8
                        history.costs[id] = Int(buffer[i + 2])
                        if history.top.count < 32 { history.top.append(id) }
                    }
                }
                histories.append(history)
            }
        }
    }

    func suggest(before prefix: Substring, word: String, guesses: [String] = []) -> Suggestions {
        loadHistory(Self.historyTokens(prefix))
        var matches = [String: Match]()
        func collect(_ row: OpaquePointer) {
            let id = Int(sqlite3_column_int(row, 0))
            let text = String(cString: sqlite3_column_text(row, 1))
            var penalty = 0
            var cost = Int(sqlite3_column_int(row, 2))
            var contextual = false
            for history in histories {
                if let value = history.costs[id] {
                    cost = value
                    contextual = true
                    break
                }
                penalty += history.penalty
            }
            matches[text] = Match(word: text, cost: cost + penalty, contextual: contextual)
        }
        func lookup(_ column: String, _ values: [String]) {
            guard !values.isEmpty else { return }
            let placeholders = Array(repeating: "?", count: values.count).joined(separator: ",")
            rows("SELECT id,word,cost FROM words WHERE " + column + " IN (" + placeholders + ")", values, visit: collect)
        }
        let top = Set(histories.flatMap { $0.top })
        lookup("id", top.map { String($0) })
        let literal = word.lowercased()
        let folded = ContextModel.plain(literal)
        if !word.isEmpty {
            lookup("word", Array(Set(guesses.prefix(48).map { $0.lowercased() } + [word, literal])))
            lookup("folded", [folded])
            if folded.count >= 2 && folded.count <= 36 {
                rows("SELECT id,word,cost FROM words WHERE folded>=? AND folded<? ORDER BY cost,id LIMIT 20",
                     [folded, folded + "\u{10FFFF}"], visit: collect)
            }
            if (3...22).contains(folded.count) {
                let chars = Array(folded)
                var keys: Set<String> = [folded]
                for index in chars.indices {
                    var shorter = chars
                    shorter.remove(at: index)
                    keys.insert(String(shorter))
                }
                let placeholders = Array(repeating: "?", count: keys.count).joined(separator: ",")
                rows("SELECT id,word,cost FROM words WHERE id IN (SELECT id FROM edits WHERE form IN (" +
                     placeholders + ")) ORDER BY cost,id LIMIT 96", Array(keys), visit: collect)
            }
        }
        let sorted = matches.values.sorted { a, b in a.cost == b.cost ? a.word < b.word : a.cost < b.cost }
        var result = Suggestions()
        result.literal = matches[literal] ?? matches[word]
        if word.isEmpty {
            result.completions = Array(sorted.prefix(3).map { $0.word })
        } else {
            result.repairs = Array(sorted.lazy.filter {
                $0.word != literal && $0.word == $0.word.lowercased() &&
                (TypingRules.nearby(literal, $0.word) || ContextModel.plain($0.word) == folded)
            }.prefix(12))
            result.completions = Array(sorted.lazy.filter {
                $0.word.lowercased() != literal && ContextModel.plain($0.word).hasPrefix(folded)
            }.prefix(3).map { $0.word })
        }
        return result
    }
}
