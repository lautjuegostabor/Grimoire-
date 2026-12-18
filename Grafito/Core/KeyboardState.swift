import UIKit
import Combine

enum KeyboardPage { case letters, numbers, accents }
enum KeyAction {
    case type(String), shift, erase, page(KeyboardPage), language, next, space, enter, candidate(String)
}

protocol SuggestionEngine {
    func suggestions(for word: String, spanish: Bool) -> [String]
}

struct SystemSuggestions: SuggestionEngine {
    private let checker = UITextChecker()
    func suggestions(for word: String, spanish: Bool) -> [String] {
        guard !word.isEmpty else { return [] }
        let range = NSRange(word.startIndex..., in: word)
        let language = spanish ? "es_ES" : "en_US"
        let guesses = checker.guesses(forWordRange: range, in: word, language: language) ?? []
        let completions = checker.completions(forPartialWordRange: range, in: word, language: language) ?? []
        var seen = Set([word.lowercased()])
        return Array((guesses + completions).filter { seen.insert($0.lowercased()).inserted }.prefix(3))
    }
}

final class KeyboardState: ObservableObject {
    @Published var spanish = UserDefaults.standard.object(forKey: "spanish") as? Bool ?? true
    @Published var shifted = false
    @Published var page = KeyboardPage.letters
    @Published var candidates = [String]()
    weak var controller: UIInputViewController?
    private let engine: SuggestionEngine
    private var sourceWord = ""

    init(engine: SuggestionEngine = SystemSuggestions()) { self.engine = engine }

    private func currentWord() -> String {
        let context = controller?.textDocumentProxy.documentContextBeforeInput ?? ""
        return String(context.reversed().prefix { $0.isLetter }.reversed())
    }

    func refresh() {
        sourceWord = currentWord()
        candidates = engine.suggestions(for: sourceWord, spanish: spanish)
    }

    func perform(_ action: KeyAction) {
        guard let controller else { return }
        let proxy = controller.textDocumentProxy
        switch action {
        case .type(let text):
            proxy.insertText(shifted ? text.uppercased() : text)
            shifted = false
            if page == .accents { page = .letters }
        case .shift: shifted.toggle()
        case .erase: proxy.deleteBackward()
        case .page(let next): page = next
        case .language:
            spanish.toggle()
            UserDefaults.standard.set(spanish, forKey: "spanish")
            page = .letters
        case .next: controller.advanceToNextInputMode()
        case .space: proxy.insertText(" ")
        case .enter: proxy.insertText("\n")
        case .candidate(let word):
            guard !sourceWord.isEmpty, currentWord() == sourceWord,
                  proxy.selectedText?.isEmpty != false,
                  proxy.documentContextAfterInput?.first?.isLetter != true else { refresh(); return }
            for _ in sourceWord { proxy.deleteBackward() }
            proxy.insertText(word + " ")
        }
        refresh()
    }
}
