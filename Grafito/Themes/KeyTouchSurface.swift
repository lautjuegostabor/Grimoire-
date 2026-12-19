import SwiftUI
import UIKit

// Native tracking keeps a short tap independent of the hold timer.
struct KeyTouchSurface: UIViewRepresentable {
    var title: String
    var options: [String]
    var repeatDelete: Bool
    var moveCursor: Bool
    var down: () -> Void
    var tap: () -> Void
    var tapAt: (Double) -> Void
    var alternate: (String) -> Void
    var move: (Int) -> Void

    func makeUIView(context: Context) -> TouchKey { TouchKey() }
    func updateUIView(_ view: TouchKey, context: Context) { view.configuration = self }
    static func dismantleUIView(_ view: TouchKey, coordinator: ()) { view.cancel() }
}

final class TouchKey: UIView {
    var configuration: KeyTouchSurface?
    private var active: KeyTouchSurface?
    private var timer: Timer?
    private var overlay: UIStackView?
    private var selected = 0
    private var origin: CGFloat = 0
    private var offset = 0
    private var held = false
    private var initialOffset = 0.0

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let config = configuration else { return }
        cancel()
        active = config
        initialOffset = Double(2 * touch.location(in: self).x / max(bounds.width,1) - 1)
        origin = touch.location(in: window).x
        config.down()
        backgroundColor = UIColor.white.withAlphaComponent(0.10)
        layer.cornerRadius = 10
        if config.repeatDelete { config.tap() }
        if !config.options.isEmpty || config.repeatDelete || config.moveCursor {
            timer = Timer.scheduledTimer(withTimeInterval: 0.38, repeats: false) { [weak self] _ in self?.startHold() }
        }
    }

    private func startHold() {
        guard let config = active else { return }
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
            for option in config.options {
                let label = UILabel()
                label.text = option
                label.textColor = .white
                label.textAlignment = .center
                strip.addArrangedSubview(label)
            }
            strip.frame = CGRect(x: min(max(0,key.midX - 17),window.bounds.width-width),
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
        guard held, let touch = touches.first, let config = active else { return }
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
        let index = selected, wasHeld = held
        let inside = touches.first.map { bounds.insetBy(dx: -7, dy: -8).contains($0.location(in: self)) } ?? false
        cancel()
        if wasHeld && config.options.indices.contains(index) { config.alternate(config.options[index]) }
        else if inside && !config.repeatDelete && !(wasHeld && config.moveCursor) { config.tapAt(initialOffset) }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { cancel() }
    func cancel() {
        timer?.invalidate(); timer = nil
        overlay?.removeFromSuperview(); overlay = nil
        active = nil; selected = 0; offset = 0; held = false
        backgroundColor = .clear
    }
    deinit { timer?.invalidate() }
}
