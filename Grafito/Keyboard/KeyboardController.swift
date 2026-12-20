import UIKit
import SwiftUI

private final class TypingInputView: UIInputView, UIInputViewAudioFeedback {
    var enableInputClicksWhenVisible: Bool { true }
}

final class KeyboardController: UIInputViewController {
    private let state = KeyboardState()
    private var height: NSLayoutConstraint?

    override func loadView() {
        let keyboard = TypingInputView(frame: CGRect(x: 0, y: 0, width: 320, height: 258), inputViewStyle: .keyboard)
        keyboard.allowsSelfSizing = true
        inputView = keyboard
    }

    private func applyFieldAppearance() {
        let style: UIUserInterfaceStyle
        switch textDocumentProxy.keyboardAppearance {
        case .dark: style = .dark
        case .light: style = .light
        default: style = .unspecified
        }
        if overrideUserInterfaceStyle != style { overrideUserInterfaceStyle = style }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        state.controller = self
        requestSupplementaryLexicon { [weak self] lexicon in
            let entries = lexicon.entries.map { ($0.userInput, $0.documentText) }
            DispatchQueue.main.async { self?.state.updateLexicon(entries) }
        }
        let host = UIHostingController(rootView: KeyboardThemes.grafito(state))
        addChild(host)
        host.view.isOpaque = false
        host.view.backgroundColor = .clear
        host.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        host.didMove(toParent: self)
        height = view.heightAnchor.constraint(equalToConstant: 258)
        height?.priority = .defaultHigh
        height?.isActive = true
    }
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        state.prepareFeedback()
        view.setNeedsLayout()
        view.layoutIfNeeded()
        applyFieldAppearance()
        state.refresh()
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        let compact = traitCollection.verticalSizeClass == .compact
        let base: CGFloat = compact ? 192 : 258
        let adjusted = KeyboardHeight.followsSystem ? base : max(compact ? 150 : 200, (base * CGFloat(KeyboardHeight.percent) / 100).rounded())
        if height?.constant != adjusted { height?.constant = adjusted }
        if preferredContentSize.height != adjusted {
            preferredContentSize = CGSize(width: view.bounds.width, height: adjusted)
        }
    }
    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        applyFieldAppearance()
        state.refresh()
    }
}

// Each theme supplies its own complete view over the same input actions.
enum KeyboardThemes {
    static func grafito(_ state: KeyboardState) -> some View { GraphiteView(state: state) }
}
