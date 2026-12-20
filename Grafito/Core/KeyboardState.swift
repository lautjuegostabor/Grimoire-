import UIKit
import Combine

enum KeyboardPage: Equatable { case letters, numbers, symbols }
enum KeyAction {
    case type(String), shift, erase, page(KeyboardPage), language, next, space, enter, candidate(String), cursor(Int), haptic, undoCorrection
}

final class SystemSuggestions {
    typealias Result = (guesses: [String], completions: [String], recognized: Bool)
    private var cache = [String: Result]()
    private let spanishLanguage = LanguageSupport.spanishDictionary(in: UITextChecker.availableLanguages)
    private let checker = UITextChecker()
    func lookup(_ word: String, spanish: Bool, complete: Bool = true) -> Result {
        guard !word.isEmpty, word.count <= 36 else { return ([], [], false) }
        let range = NSRange(word.startIndex..., in: word)
        let language = spanish ? spanishLanguage : "en_US"
        let key = language + (complete ? "+" : "-") + word
        if let result = cache[key] { return result }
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
    private var feedback: UISelectionFeedbackGenerator?
    @Published private(set) var fullAccess = false
    func prepareFeedback() {
        guard let controller else { return }
        fullAccess = controller.hasFullAccess
        if #available(iOS 17.5, *) {
            feedback = UISelectionFeedbackGenerator(view: controller.view)
        } else {
            feedback = UISelectionFeedbackGenerator()
        }
        if fullAccess && vibration { feedback?.prepare() }
    }

    func adjustLocalHeight(_ percent: Int) {
        KeyboardHeight.followsSystem = false
        KeyboardHeight.percent = percent
        controller?.view.setNeedsLayout()
        controller?.view.layoutIfNeeded()
    }
    func useSystemHeight() {
        KeyboardHeight.followsSystem = true
        controller?.view.setNeedsLayout()
        controller?.view.layoutIfNeeded()
    }
    var numericPad: Bool {
        switch proxy?.keyboardType {
        case .decimalPad, .numberPad, .asciiCapableNumberPad: return true
        default: return false
        }
    }
    var decimalMark: String? {
        proxy?.keyboardType == .decimalPad ? Locale.current.decimalSeparator ?? "." : nil
    }
    private let engine = SystemSuggestions()
    private lazy var argentina = SpanishPrediction(url: Bundle.main.url(forResource: "es-ar", withExtension: "sqlite"))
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
    private var sourceDocument: UUID?
    private var personalWords = Set<String>()
    private var shortcuts = [String: String]()
    let expressions = ExpressionCatalog.load()
    private var expressionMatch: (text: String, value: String)?

    func updateLexicon(_ entries: [(String, String)]) {
        personalWords = Set(entries.map { $0.1.lowercased() })
        shortcuts = [:]
        for (input, expansion) in entries where !input.isEmpty && !expansion.isEmpty &&
                input.lowercased() != expansion.lowercased() {
            shortcuts[input.lowercased()] = expansion
        }
        languageOfSource = nil
        refresh()
    }

    func insertExpression(_ text: String) {
        guard let proxy, !text.isEmpty else { return }
        undo = nil
        predictionSpace = nil
        keepOriginal = nil
        lastSpace = -.infinity
        proxy.insertText(text)
        refresh()
    }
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
    private var predictionSpace: (document: UUID, before: String, after: String)?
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
            languageOfSource = nil
            sourceDocument = nil
            predictionSpace = nil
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

    private func updateSuggestions() {
        let word = regularField && proxy?.autocorrectionType != .no ? TypingRules.token(before) : ""
        let context = before
        let document = proxy?.documentIdentifier
        guard document != sourceDocument || word != source || languageOfSource != spanish || context != sourceContext else { return }
        sourceDocument = document
        sourceContext = context
        source = word
        languageOfSource = spanish
        let previous = ContextModel.previous(context, dropping: word.count)
        let model = models[spanish]
        func unique(_ values: [String]) -> [String] {
            var seen = Set<String>()
            return Array(values.filter { seen.insert($0.lowercased()).inserted }.prefix(3))
        }
        expressionMatch = nil
        if word.isEmpty {
            correction = nil
            guard regularField, proxy?.autocorrectionType != .no, context.last == " " else {
                candidates = []
                return
            }
            let predicted = spanish ? argentina?.suggest(before: context[...], word: "").completions ?? [] : []
            candidates = unique(predicted + LanguageSupport.phraseOptions(before: context, spanish: spanish) + (model?.next(previous) ?? []))
            return
        }
        let literal = word.lowercased()
        let primary = engine.lookup(word, spanish: spanish)
        let secondary: SystemSuggestions.Result = primary.recognized
            ? ([], [], false) : engine.lookup(word, spanish: !spanish, complete: false)
        let prediction = spanish ? argentina?.suggest(before: context.dropLast(word.count), word: word,
                                                       guesses: primary.guesses + secondary.guesses) : nil
        let languageMatches = Dictionary(uniqueKeysWithValues: (prediction?.repairs ?? []).map { ($0.word, $0) })
        let recognized = primary.recognized || secondary.recognized || personalWords.contains(literal)
            || (spanish && LanguageSupport.regionalWords.contains(literal)) || prediction?.literal != nil

        let regional = spanish && previous == "vos"
            ? LanguageSupport.regionalWords.filter { ContextModel.plain($0) == literal && $0 != literal }.sorted() : []
        let quick = recognized ? [] : model?.typingRepairs(literal, previous: previous,
            includeOmissions: primary.guesses.isEmpty && literal.count <= 16) ?? []
        let proposed = prediction?.repairs.map { $0.word } ?? []
        let variants = regional + proposed + primary.guesses + secondary.guesses + (model?.accents[literal] ?? []) + quick
        var scores = [String: Double]()
        for (rank, raw) in variants.enumerated() {
            let w = raw.lowercased()
            guard w != literal, TypingRules.nearby(literal,w) || ContextModel.plain(w) == literal else { continue }
            let spatial = trackedContext == context ? ContextModel.edgeEvidence(word: literal, candidate: w, offsets: offsets) : 0
            let score = grafitoWordScore(Int32(rank), Int32(model?.counts[w] ?? 0),
                        Int32(model?.following[previous]?[w] ?? 0), spatial, ContextModel.plain(w) == literal ? 1 : 0)
                        + (regional.contains(w) ? 6 : 0)
            let languageBonus = languageMatches[w].map { max(0, (210 - Double($0.cost)) / 15) } ?? 0
            scores[w] = max(scores[w] ?? 0, score + languageBonus)
        }
        let ranked = scores.keys.sorted { scores[$0] == scores[$1] ? $0 < $1 : scores[$0]! > scores[$1]! }
        correction = nil
        func contextualAccent(_ best: String) -> Bool {
            guard let alternative = languageMatches[best], alternative.contextual,
                  let original = prediction?.literal, ContextModel.plain(best) == literal else { return false }
            return alternative.cost + 32 < original.cost
        }
        if let best = ranked.first, !rejected.contains(literal + "→" + best),
           grafitoMayReplace(scores[best]!, ranked.dropFirst().first.flatMap { scores[$0] } ?? 0,
                             recognized ? 1 : 0, (regional.contains(best) || contextualAccent(best)) ? 1 : 0) != 0 {
            correction = best
        }
        expressionMatch = expressions.match(context: context, word: word, spanish: spanish)
        var options = [word]
        if let expansion = shortcuts[literal] { options.append(expansion) }
        if let best = ranked.first, correction != nil { options.append(best) }
        if let emoji = expressionMatch?.value { options.append(emoji) }
        let completions = prediction?.completions ?? []
        candidates = unique(options + completions + ranked + primary.completions)

    }

    func touchFeedback() {
        UIDevice.current.playInputClick()
        guard vibration, controller?.hasFullAccess == true else { return }
        feedback?.selectionChanged()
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
        updateSuggestions()
        guard var match = correction else { proxy?.insertText(separator); return }
        if word.first?.isUppercase == true { match = match.prefix(1).uppercased() + match.dropFirst() }
        replace(word.count, with: match + separator)
        rememberReplacement(match + separator, original: word)
    }

    func perform(_ action: KeyAction) {
        guard let controller, let proxy else { return }
        let now = ProcessInfo.processInfo.systemUptime
        let previousUndo = undo
        let previousSpace = predictionSpace
        switch action {
        case .page, .shift, .haptic: break
        default: predictionSpace = nil
        }
        undo = nil
        if case .space = action {} else { lastSpace = -.infinity }
        if case .shift = action {} else { lastShift = -.infinity }
        switch action {
        case .type(let text):
            if text.count == 1, let mark = text.first, ".,;:!?)]}%".contains(mark),
               let previousSpace, previousSpace.document == proxy.documentIdentifier,
               previousSpace.before == before, previousSpace.after == after, before.hasSuffix(" "),
               proxy.selectedText?.isEmpty != false {
                replace(1, with: text)
            } else if text.count == 1 && ".,!?;:".contains(text) { finishWord(text) }
            else { proxy.insertText(shifted ? text.uppercased() : text) }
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
            guard regularField, proxy.autocorrectionType != .no,
                  sourceDocument == proxy.documentIdentifier, before == sourceContext, candidates.contains(word) else { refresh(); return }
            if source.isEmpty {
                guard proxy.selectedText?.isEmpty != false, after.first?.isLetter != true else { return }
                proxy.insertText(word + " ")
                predictionSpace = (proxy.documentIdentifier, before, after)
                refresh()
                return
            }
            guard TypingRules.token(before) == source,
                  proxy.selectedText?.isEmpty != false, after.first?.isLetter != true else { refresh(); return }
            let original = expressionMatch.flatMap { $0.value == word ? $0.text : nil } ?? source
            guard before.hasSuffix(original) else { refresh(); return }
            replace(original.count, with: word + " ")
            rememberReplacement(word + " ", original: original)
            predictionSpace = (proxy.documentIdentifier, before, after)
        }
        refresh()
    }
}
