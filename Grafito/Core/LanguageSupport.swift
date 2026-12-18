import Foundation

enum LanguageSupport {
    static func spanishDictionary(in available: [String]) -> String {
        for preferred in ["es_AR", "es_419", "es_MX", "es_ES", "es"] {
            if let actual = available.first(where: { $0.replacingOccurrences(of: "-", with: "_") == preferred }) { return actual }
        }
        return available.first(where: { $0.hasPrefix("es") }) ?? "es_ES"
    }

    // Keep common Rioplatense forms even on devices with a European Spanish dictionary.
    static let regionalWords: Set<String> = Set("""
    vos sos tenés podés querés sabés venís hacés decís salís estás mirá vení decime
    hacé pasame avisame escribime fijate andá hablá dale che acá recién laburo
    """.split(whereSeparator: { $0.isWhitespace }).map(String.init))

    static func phraseOptions(before: String, spanish: Bool) -> [String] {
        let words = before.lowercased().split(whereSeparator: { !$0.isLetter })
        guard before.last == " ", let last = words.last else { return [] }
        let phrases: [String: [String]] = spanish
            ? ["vos": ["tenés", "podés", "querés"], "muchas": ["gracias", "veces"],
               "buenos": ["días"], "cómo": ["estás", "va"], "buenas": ["tardes", "noches"]]
            : ["thank": ["you"], "good": ["morning", "night"], "see": ["you"], "how": ["are", "was"]]
        return phrases[String(last)] ?? []
    }
}
