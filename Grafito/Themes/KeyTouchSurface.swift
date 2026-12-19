import SwiftUI
import UIKit

// Shared only by the keys of one keyboard instance.
final class TypingContacts: ObservableObject {
    let keys = NSHashTable<TouchKey>.weakObjects()
    weak var pending: TouchKey?
}

struct KeyTouchSurface {
    let contacts: TypingContacts
    var title: String
    var options: [String]
    var repeatDelete: Bool
    var moveCursor: Bool
    var down: () -> Void
    var tap: () -> Void
    var tapAt: (Double) -> Void
    var alternate: (String) -> Void
    var move: (Int) -> Void
    var beginLayer: (() -> Void)? = nil
    var restoreLayer: (() -> Void)? = nil
}

final class TouchKey: UIView {
    var configuration: KeyTouchSurface?
    private var active: KeyTouchSurface?
    private weak var trackedTouch: UITouch?
    private var timer: Timer?
    private var overlay: UIStackView?
    private var preview: UILabel?
    private var selected = 0
    private var origin: CGFloat = 0
    private var offset = 0
    private var held = false
    private var initialOffset = 0.0

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let config = configuration else { return }
        if let earlier = config.contacts.pending, earlier !== self {
            earlier.finishBeforeNextTouch()
        }
        cancel()
        active = config
        trackedTouch = touch
        if !config.repeatDelete {
            config.contacts.pending = self
        }
        initialOffset = Double(2 * touch.location(in: self).x / max(bounds.width,1) - 1)
        origin = touch.location(in: window).x
        config.down()
        config.beginLayer?()
        backgroundColor = UIColor.white.withAlphaComponent(0.10)
        layer.cornerRadius = 10
        if config.title.count == 1 && config.title.first?.isLetter == true { showPreview(config.title) }
        if config.repeatDelete { config.tap() }
        if !config.options.isEmpty || config.repeatDelete || config.moveCursor {
            timer = Timer.scheduledTimer(withTimeInterval: 0.38, repeats: false) { [weak self] _ in self?.startHold() }
        }
    }

    // Resolve a normal stroke against the key under the finger at release.
    private func destination(_ touch: UITouch, config: KeyTouchSurface) -> TouchKey? {
        let here = touch.location(in: self)
        if bounds.contains(here) { return self }
        if config.beginLayer != nil || (config.title.count == 1 && config.title.first?.isLetter == true) {
            for key in config.contacts.keys.allObjects where key.window === window && key.superview?.isHidden == false {
                guard let title = key.configuration?.title, title.count == 1, key !== self, key.configuration?.repeatDelete == false,
                      config.beginLayer != nil || title.first?.isLetter == true else { continue }
                if key.bounds.contains(touch.location(in: key)) { return key }
            }
        }
        return bounds.insetBy(dx: -5, dy: -6).contains(here) ? self : nil
    }

    private func commit(_ touch: UITouch, config: KeyTouchSurface) {
        let target = destination(touch, config: config)
        let action = target === self ? config : target?.configuration
        let offset = target.map { Double(2 * touch.location(in: $0).x / max(1, $0.bounds.width) - 1) } ?? 0
        cancel()
        if config.beginLayer != nil {
            if target === self { return }
            action?.tapAt(max(-1, min(1, offset)))
            config.restoreLayer?()
        } else {
            action?.tapAt(max(-1, min(1, offset)))
        }
    }

    fileprivate func finishBeforeNextTouch() {
        guard !held, let config = active, let touch = trackedTouch else { return }
        commit(touch, config: config)
    }

    private func showPreview(_ text: String) {
        guard let window else { return }
        let key = convert(bounds, to: window)
        let label = UILabel()
        label.isUserInteractionEnabled = false
        label.isAccessibilityElement = false
        label.text = text
        label.textAlignment = .center
        label.font = .systemFont(ofSize: min(30, max(19, key.height * 0.72)))
        label.textColor = .white
        label.backgroundColor = UIColor(red: 0.24, green: 0.25, blue: 0.30, alpha: 1)
        label.layer.cornerRadius = 8
        label.clipsToBounds = true
        let w = min(window.bounds.width, max(34, key.width + 6))
        let h = min(44, max(27, key.height))
        label.frame = CGRect(x: max(0, min(window.bounds.width - w, key.midX - w / 2)),
                             y: max(0, key.minY - h), width: w, height: h)
        window.addSubview(label)
        preview = label
    }

    private func startHold() {
        guard let config = active else { return }
        preview?.removeFromSuperview(); preview = nil
        held = true
        if config.repeatDelete {
            config.tap()
            timer = Timer.scheduledTimer(withTimeInterval: 0.085, repeats: true) { [weak self] _ in self?.active?.tap() }
        } else if !config.options.isEmpty, let window {
            let strip = UIStackView()
            strip.isUserInteractionEnabled = false
            strip.distribution = .fillEqually
            strip.backgroundColor = .darkGray
            strip.layer.cornerRadius = 8
            strip.clipsToBounds = true
            let width = min(window.bounds.width, CGFloat(config.options.count) * 34)
            let key = convert(bounds, to: window)
            let opensLeft = key.midX > window.bounds.midX
            let options = opensLeft ? Array(config.options.reversed()) : config.options
            selected = opensLeft ? options.count - 1 : 0
            for option in options {
                let label = UILabel()
                label.text = option
                label.textColor = .white
                label.textAlignment = .center
                strip.addArrangedSubview(label)
            }
            let cellWidth = width / CGFloat(options.count)
            let start = key.midX - (CGFloat(selected) + 0.5) * cellWidth
            strip.frame = CGRect(x: min(max(0,start),window.bounds.width-width),
                                 y: max(0,key.minY - 40), width: width, height: 38)
            window.addSubview(strip)
            overlay = strip
            paintSelection()
        }
    }

    private func paintSelection() {
        for (i,item) in (overlay?.arrangedSubviews ?? []).enumerated() {
            item.backgroundColor = i == selected ? .systemIndigo : .clear
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let config = active else { return }
        if !held {
            if !bounds.contains(touch.location(in: self)) {
                timer?.invalidate(); timer = nil
                preview?.removeFromSuperview(); preview = nil
            }
            return
        }
        if let overlay {
            let point = touch.location(in: overlay)
            if abs(touch.location(in: window).x - origin) > 5 || point.y < overlay.bounds.height {
                selected = max(0,min(config.options.count-1,Int(point.x / (overlay.bounds.width / CGFloat(config.options.count)))))
                paintSelection()
            }
        } else if config.moveCursor {
            let steps = Int((touch.location(in: window).x-origin)/10)
            if steps != offset { config.move(steps-offset); offset = steps }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let config = active else { return }
        if !held, !config.repeatDelete, let touch = touches.first { commit(touch, config: config); return }
        let index = selected, wasHeld = held
        let inside = touches.first.map { bounds.insetBy(dx: -7, dy: -8).contains($0.location(in: self)) } ?? false
        let option = overlay?.arrangedSubviews.indices.contains(index) == true
            ? (overlay?.arrangedSubviews[index] as? UILabel)?.text : nil
        cancel()
        if wasHeld, let option { config.alternate(option) }
        else if inside && !config.repeatDelete && !(wasHeld && config.moveCursor) { config.tapAt(initialOffset) }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { active?.restoreLayer?(); cancel() }
    func cancel() {
        timer?.invalidate(); timer = nil
        preview?.removeFromSuperview(); preview = nil
        overlay?.removeFromSuperview(); overlay = nil
        if active?.contacts.pending === self { active?.contacts.pending = nil }
        trackedTouch = nil
        active = nil; selected = 0; offset = 0; held = false
        backgroundColor = .clear
    }
    deinit { timer?.invalidate() }
}
