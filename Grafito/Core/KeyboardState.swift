import UIKit
import Combine

enum KeyboardPage { case letters, numbers, accents }
enum KeyAction {
    case type(String), shift, erase, page(KeyboardPage), language, next, space, enter, candidate(String), cursor(Int), haptic
}

struct SystemSuggestions {
    private let checker = UITextChecker()
    func lookup(_ word: String, spanish: Bool) -> (guesses: [String], completions: [String]) {
        guard !word.isEmpty, word.count <= 36 else { return ([], []) }
        let range = NSRange(word.startIndex..., in: word)
        let language = spanish ? LanguageSupport.spanishDictionary(in: UITextChecker.availableLanguages) : "en_US"
        let miss = checker.rangeOfMisspelledWord(in: word, range: range, startingAt: 0, wrap: false, language: language)
        let guesses = miss == range ? checker.guesses(forWordRange: range, in: word, language: language) ?? [] : []
        return (guesses, checker.completions(forPartialWordRange: range, in: word, language: language) ?? [])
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
            feedback = UIImpactFeedbackGenerator(style: .medium, view: controller.view)
        } else {
            feedback = UIImpactFeedbackGenerator(style: .medium)
        }
        if fullAccess && vibration { feedback?.prepare() }
    }

    func adjustLocalHeight(_ percent: Int) {
        guard KeyboardHeight.shared == nil else { return }
        KeyboardHeight.percent = percent
        controller?.view.setNeedsLayout()
    }
    private let engine = SystemSuggestions()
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

    private func updateSuggestions() {
        let word = regularField && proxy?.autocorrectionType != .no ? TypingRules.token(before) : ""
        let context = before
        guard word != source || languageOfSource != spanish || context != sourceContext else { return }
        sourceContext = context
        source = word
        languageOfSource = spanish
        if word.isEmpty {
            correction = nil
            candidates = regularField && proxy?.autocorrectionType != .no
                ? LanguageSupport.phraseOptions(before: context, spanish: spanish) : []
            return
        }
        let results = engine.lookup(word, spanish: spanish)
        correction = results.guesses.first.flatMap { TypingRules.nearby(word,$0) ? $0 : nil }
        var seen = Set<String>()
        candidates = Array((results.guesses + results.completions).filter {
            $0.caseInsensitiveCompare(word) != .orderedSame && seen.insert($0.lowercased()).inserted
        }.prefix(3))
    }

    func touchFeedback() {
        guard vibration, controller?.hasFullAccess == true else { return }
        feedback?.impactOccurred()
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
        case .erase:
            if let previousUndo, previousUndo.document == proxy.documentIdentifier,
               before == previousUndo.before, after == previousUndo.after,
               before.hasSuffix(previousUndo.ending), proxy.selectedText?.isEmpty != false {
                replace(previousUndo.ending.count, with: previousUndo.original)
                keepOriginal = previousUndo.original
            } else { proxy.deleteBackward() }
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
