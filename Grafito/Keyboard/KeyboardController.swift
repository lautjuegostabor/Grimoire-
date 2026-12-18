import UIKit
import SwiftUI

final class KeyboardController: UIInputViewController {
    private let state = KeyboardState()
    private var height: NSLayoutConstraint?

    override func viewDidLoad() {
        super.viewDidLoad()
        state.controller = self
        requestSupplementaryLexicon { [weak self] lexicon in
            let words = Set(lexicon.entries.map { $0.documentText.lowercased() })
            DispatchQueue.main.async { self?.state.personalWords = words }
        }
        let host = UIHostingController(rootView: KeyboardThemes.grafito(state))
        addChild(host)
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
        state.refresh()
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        height?.constant = traitCollection.verticalSizeClass == .compact ? 192 : 258
    }
    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        state.refresh()
    }
}

// Each theme supplies its own complete view over the same input actions.
enum KeyboardThemes {
    static func grafito(_ state: KeyboardState) -> some View { GraphiteView(state: state) }
}
