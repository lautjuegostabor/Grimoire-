import UIKit
import Combine

enum KeyboardPage { case letters, numbers, accents }
enum KeyAction {
    case type(String), shift, erase, page(KeyboardPage), language, next, space, enter, candidate(String), cursor(Int), haptic, undoCorrection
}

final class SystemSuggestions {
    typealias Result = (guesses: [String], completions: [String], recognized: Bool)
    private var cache = [String: Result]()
    private let spanishLanguage = LanguageSupport.spanishDictionary(in: UITextChecker.availableLanguages)
    private let checker = UITextChecker()
    func lookup(_ word: String, spanish: Bool, complete: Bool = true, cachedOnly: Bool = false) -> Result {
        guard !word.isEmpty, word.count <= 36 else { return ([], [], false) }
        let range = NSRange(word.startIndex..., in: word)
        let language = spanish ? spanishLanguage : "en_US"
        let key = language + (complete ? "+" : "-") + word
        if let result = cache[key] { return result }
        if cachedOnly { return ([], [], false) }
        let miss = checker.rangeOfMisspelledWord(in: word, range: range, startingAt: 0, wrap: false, language: language)
        let guesses = miss == range ? checker.guesses(forWordRange: range, in: word, language: language) ?? [] : []
        let endings = complete ? checker.completions(forPartialWordRange: range, in: word, language: language) ?? [] : []
        let result: Result = (guesses, endings, miss.location == NSNotFound)
        if cache.count >= 192 { cache.removeAll(keepingCapacity: true) }
        cache[key] = result
        return result
    }
}

final class KeyboardState: ObservableObject {
    @Published var spanish = UserDefaults.standard.object(forKey: "spanish") as? Bool ?? true
    @Published var vibration = UserDefaults.standard.object(forKey: "vibration") as? Bool ?? true
    @Published var shifted = false
    @Published var locked = false
    @Published var page = KeyboardPage.letters
    @Published var candidates = [String]()
    weak var controller: UIInputViewController?
    private var feedback: UIImpactFeedbackGenerator?
    @Published private(set) var fullAccess = false
    func prepareFeedback() {
        guard let controller else { return }
        fullAccess = controller.hasFullAccess
        if #available(iOS 17.5, *) {
            feedback = UIImpactFeedbackGenerator(style: .light, view: controller.view)
        } else {
            feedback = UIImpactFeedbackGenerator(style: .light)
        }
        if fullAccess && vibration { feedback?.prepare() }
    }

    func adjustLocalHeight(_ percent: Int) {
        guard KeyboardHeight.shared == nil else { return }
        KeyboardHeight.percent = percent
        controller?.view.setNeedsLayout()
    }
    private let engine = SystemSuggestions()
    private var models = [Bool: ContextModel]()
    private var offsets = [Double]()
    private var trackedContext = ""
    private var rejected = UserDefaults.standard.stringArray(forKey: "rejectedRepairs") ?? []
    init() {
        DispatchQueue.global(qos: .utility).async {
            let models = [true: ContextModel(language: "es"), false: ContextModel(language: "en")]
            DispatchQueue.main.async { [weak self] in
                self?.models = models
                self?.languageOfSource = nil
                self?.refresh()
            }
        }
    }

    func typeAt(_ text: String, offset: Double) {
        let prefix = before
        let token = TypingRules.token(prefix)
        if trackedContext != prefix || offsets.count != token.count {
            offsets = Array(repeating: 0, count: token.count)
        }
        perform(.type(text))
        if text.count == 1 && text.first?.isLetter == true { offsets.append(offset) }
        else { offsets.removeAll() }
        trackedContext = before
    }

    private var lastShift = -Double.infinity
    private var lastSpace = -Double.infinity
    private var source = ""
    private var languageOfSource: Bool?
    private var correction: String?
    private var sourceContext = ""
    var personalWords = Set<String>()
    var needsGlobe: Bool { controller?.needsInputModeSwitchKey == true }
    var returnLabel: String {
        switch proxy?.returnKeyType {
        case .send: return spanish ? "enviar" : "send"
        case .search, .google, .yahoo: return spanish ? "buscar" : "search"
        case .done: return spanish ? "listo" : "done"
        case .next: return spanish ? "sig." : "next"
        case .go: return spanish ? "ir" : "go"
        default: return spanish ? "intro" : "return"
        }
    }
    var fieldSymbol: String? {
        switch proxy?.keyboardType {
        case .emailAddress: return "@"
        case .URL: return "/"
        default: return nil
        }
    }
    private struct Replacement {
        let ending: String
        let original: String
        let before: String
        let after: String
        let document: UUID?
    }
    @Published private(set) var originalSuggestion: String?
    private var undo: Replacement?
    private func rememberReplacement(_ ending: String, original: String) {
        undo = Replacement(ending: ending, original: original, before: before, after: after,
                           document: proxy?.documentIdentifier)
    }
    private var keepOriginal: String?
    private var lastContext: String?
    private var currentDocument: UUID?
    private var currentField: UIKeyboardType?
    private var task: DispatchWorkItem?
    private var proxy: UITextDocumentProxy? { controller?.textDocumentProxy }
    private var before: String { proxy?.documentContextBeforeInput ?? "" }
    private var after: String { proxy?.documentContextAfterInput ?? "" }
    private var regularField: Bool {
        switch proxy?.keyboardType {
        case .URL, .emailAddress, .numberPad, .decimalPad, .phonePad, .asciiCapableNumberPad, .twitter, .webSearch: return false
        default: return true
        }
    }

    func refresh() {
        guard let proxy else { return }
        let context = before
        let original = undo.flatMap {
            $0.document == proxy.documentIdentifier && $0.before == context && $0.after == after
                && proxy.selectedText?.isEmpty != false ? $0.original : nil
        }
        if originalSuggestion != original { originalSuggestion = original }
        let field = proxy.keyboardType ?? .default
        if proxy.documentIdentifier != currentDocument || field != currentField {
            currentDocument = proxy.documentIdentifier
            currentField = field
            locked = false
            lastContext = nil
            undo = nil
            keepOriginal = nil
            lastSpace = -.infinity
            lastShift = -.infinity
            switch field {
            case .numberPad, .decimalPad, .phonePad, .asciiCapableNumberPad, .numbersAndPunctuation: page = .numbers
            default: page = .letters
            }
        }
        if lastContext != context {
            let cap = proxy.autocapitalizationType ?? .sentences
            shifted = locked || (regularField && (cap == .allCharacters ||
                (cap == .words && (context.isEmpty || context.last?.isWhitespace == true)) ||
                (cap == .sentences && TypingRules.startsSentence(context))))
            lastContext = context
        }
        task?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.updateSuggestions() }
        task = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.045, execute: work)
    }

    private func updateSuggestions(cachedOnly: Bool = false) {
        let word = regularField && proxy?.autocorrectionType != .no ? TypingRules.token(before) : ""
        let context = before
        guard word != source || languageOfSource != spanish || context != sourceContext else { return }
        sourceContext = context
        source = word
        languageOfSource = spanish
        let previous = ContextModel.previous(context, dropping: word.count)
        let model = models[spanish]
        func unique(_ values: [String]) -> [String] {
            var seen = Set<String>()
            return Array(values.filter { seen.insert($0.lowercased()).inserted }.prefix(3))
        }
        if word.isEmpty {
            correction = nil
            candidates = regularField && proxy?.autocorrectionType != .no && context.last == " "
                ? unique(LanguageSupport.phraseOptions(before: context, spanish: spanish) + (model?.next(previous) ?? [])) : []
            return
        }
        let literal = word.lowercased()
        let primary = engine.lookup(word, spanish: spanish, cachedOnly: cachedOnly)
        let secondary: SystemSuggestions.Result = primary.recognized
            ? ([], [], false) : engine.lookup(word, spanish: !spanish, complete: false, cachedOnly: cachedOnly)
        let recognized = primary.recognized || secondary.recognized || personalWords.contains(literal)
            || LanguageSupport.regionalWords.contains(literal)
            || (cachedOnly && (model?.counts[literal] != nil || models[!spanish]?.counts[literal] != nil))
        let regional = spanish && previous == "vos"
            ? LanguageSupport.regionalWords.filter { ContextModel.plain($0) == literal && $0 != literal }.sorted() : []
        // A fast space can arrive before the delayed dictionary lookup.
        var local = Set<String>()
        if cachedOnly, !recognized, primary.guesses.isEmpty, secondary.guesses.isEmpty,
           let model, (3...24).contains(literal.count) {
            let chars = Array(literal)
            for i in 1..<chars.count {
                var trial = chars
                if chars[i] == chars[i - 1] {
                    trial.remove(at: i)
                } else {
                    trial.swapAt(i, i - 1)
                }
                let candidate = String(trial)
                if model.counts[candidate] != nil { local.insert(candidate) }
            }
        }
        let quick = local.sorted { a, b in
            let fa = model?.counts[a] ?? 0, fb = model?.counts[b] ?? 0
            return fa == fb ? a < b : fa > fb
        }
        let variants = regional + primary.guesses + secondary.guesses + (model?.accents[literal] ?? []) + quick
        var scores = [String: Double]()
        for (rank, raw) in variants.enumerated() {
            let w = raw.lowercased()
            guard w != literal, TypingRules.nearby(literal,w) else { continue }
            let spatial = trackedContext == context ? ContextModel.edgeEvidence(word: literal, candidate: w, offsets: offsets) : 0
            let score = grafitoWordScore(Int32(rank), Int32(model?.counts[w] ?? 0),
                        Int32(model?.following[previous]?[w] ?? 0), spatial, ContextModel.plain(w) == literal ? 1 : 0)
                        + (regional.contains(w) ? 6 : 0)
            scores[w] = max(scores[w] ?? 0,score)
        }
        let ranked = scores.keys.sorted { scores[$0] == scores[$1] ? $0 < $1 : scores[$0]! > scores[$1]! }
        correction = nil
        if let best = ranked.first, !rejected.contains(literal + "→" + best),
           grafitoMayReplace(scores[best]!, ranked.dropFirst().first.flatMap { scores[$0] } ?? 0,
                             recognized ? 1 : 0, regional.contains(best) ? 1 : 0) != 0 {
            correction = best
        }
        candidates = unique([word] + ranked + primary.completions)

    }

    func touchFeedback() {
        guard vibration, controller?.hasFullAccess == true else { return }
        feedback?.impactOccurred(intensity: 0.72)
        feedback?.prepare()
    }

    private func replace(_ count: Int, with text: String) {
        for _ in 0..<count { proxy?.deleteBackward() }
        proxy?.insertText(text)
    }

    private func finishWord(_ separator: String) {
        let context = before
        let word = TypingRules.token(context)
        defer { keepOriginal = nil }
        guard regularField, proxy?.autocorrectionType != .no, proxy?.selectedText?.isEmpty != false,
              TypingRules.canCorrect(before: context, after: after), word != keepOriginal else {
            proxy?.insertText(separator)
            return
        }
        if spanish, separator == "?", let phrase = ContextModel.greeting(in: context),
           phrase.original != phrase.replacement,
           !rejected.contains(phrase.original.lowercased() + "→" + phrase.replacement.lowercased()) {
            replace(phrase.original.count, with: phrase.replacement + separator)
            rememberReplacement(phrase.replacement + separator, original: phrase.original)
            return
        }
        guard !personalWords.contains(word.lowercased()),
              !(spanish && LanguageSupport.regionalWords.contains(word.lowercased())) else {
            proxy?.insertText(separator)
            return
        }
        updateSuggestions(cachedOnly: true)
        guard var match = correction else { proxy?.insertText(separator); return }
        if word.first?.isUppercase == true { match = match.prefix(1).uppercased() + match.dropFirst() }
        replace(word.count, with: match + separator)
        rememberReplacement(match + separator, original: word)
    }

    func perform(_ action: KeyAction) {
        guard let controller, let proxy else { return }
        let now = ProcessInfo.processInfo.systemUptime
        let previousUndo = undo
        undo = nil
        if case .space = action {} else { lastSpace = -.infinity }
        if case .shift = action {} else { lastShift = -.infinity }
        switch action {
        case .type(let text):
            if text.count == 1 && ".,!?;:".contains(text) { finishWord(text) }
            else { proxy.insertText(shifted ? text.uppercased() : text) }
            if page == .accents { page = .letters }
        case .shift:
            if now-lastShift < 0.38 { locked = true; shifted = true }
            else { locked = false; shifted.toggle() }
            lastShift = now
        case .erase, .undoCorrection:
            if let previousUndo, previousUndo.document == proxy.documentIdentifier,
               before == previousUndo.before, after == previousUndo.after,
               before.hasSuffix(previousUndo.ending), proxy.selectedText?.isEmpty != false {
                replace(previousUndo.ending.count, with: previousUndo.original)
                keepOriginal = previousUndo.original
                let pair = previousUndo.original.lowercased() + "→" + previousUndo.ending.dropLast().lowercased()
                rejected.removeAll { $0 == pair }
                rejected.append(pair)
                rejected = Array(rejected.suffix(128))
                UserDefaults.standard.set(rejected, forKey: "rejectedRepairs")
                languageOfSource = nil
            } else if case .erase = action { proxy.deleteBackward() }
        case .page(let next): page = next
        case .language:
            spanish.toggle()
            UserDefaults.standard.set(spanish, forKey: "spanish")
            page = .letters
        case .next: controller.advanceToNextInputMode()
        case .space:
            let context = before
            if regularField, now-lastSpace < 0.45, context.last == " ",
               let prior = context.dropLast().last, prior.isLetter || prior.isNumber {
                replace(1, with: ". ")
            } else { finishWord(" ") }
            lastSpace = now
            if regularField { page = .letters }
        case .enter: finishWord("\n"); page = .letters
        case .cursor(let offset): proxy.adjustTextPosition(byCharacterOffset: offset)
        case .haptic:
            vibration.toggle()
            UserDefaults.standard.set(vibration, forKey: "vibration")
        case .candidate(let word):
            guard before == sourceContext, candidates.contains(word) else { refresh(); return }
            if source.isEmpty {
                guard proxy.selectedText?.isEmpty != false, after.first?.isLetter != true else { return }
                proxy.insertText(word + " ")
                refresh()
                return
            }
            guard TypingRules.token(before) == source,
                  proxy.selectedText?.isEmpty != false, after.first?.isLetter != true else { refresh(); return }
            let original = source
            replace(source.count, with: word + " ")
            rememberReplacement(word + " ", original: original)
        }
        refresh()
    }
}
