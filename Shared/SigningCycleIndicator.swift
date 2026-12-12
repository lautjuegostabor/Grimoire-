import Foundation
import UserNotifications
import WidgetKit

// Cosmetic status only; no credentials or authorization. The engine
// independently prevents concurrent renewals. Shortcuts finalizes each
// request AFTER disconnecting the selected development VPN.
@_silgen_name("cc_signing_indicator_open") private func indicatorOpen(_ name: UnsafePointer<CChar>) -> Int32
@_silgen_name("cc_signing_indicator_get") private func indicatorGet(_ token: Int32, _ value: UnsafeMutablePointer<UInt64>) -> Int32
@_silgen_name("cc_signing_indicator_set") private func indicatorSet(_ token: Int32, _ value: UInt64) -> Int32

@MainActor enum SigningCycleIndicator {
    nonisolated static let maxAge: TimeInterval = 300
    private static let localKey = "grimoire.signing.indicator.local.v2"
    private static let channel: Int32 = {
        let bundle = Bundle.main.bundleURL
        let host = bundle.pathExtension == "appex" ? Bundle(url: bundle.deletingLastPathComponent().deletingLastPathComponent()) : Bundle.main
        guard let id = host?.bundleIdentifier, !id.isEmpty else { return -1 }
        return (id + ".grimoire.signing.indicator.v1").withCString { indicatorOpen($0) }
    }()
    private static func fingerprint(_ id: String) -> UInt64 {
        var value: UInt32 = 2166136261
        for byte in id.lowercased().utf8 { value = (value ^ UInt32(byte)) &* 16777619 }
        return UInt64(value & 0x7FFFFFFF) << 1
    }
    private static func raw() -> UInt64? {
        var result: UInt64 = 0
        return channel >= 0 && indicatorGet(channel, &result) == 0 ? result : nil
    }
    private static func local() -> UInt64 {
        (UserDefaults.standard.object(forKey: localKey) as? NSNumber)?.uint64Value ?? 0
    }
    private static func store(_ value: UInt64) {
        UserDefaults.standard.set(NSNumber(value: value), forKey: localKey)
    }
    private static func latest() -> UInt64 {
        let saved = local()
        guard let shared = raw(), shared != 0 else { return saved }
        // For a matching cycle, a terminal state must win over a cached active state.
        if (shared & ~UInt64(1)) == (saved & ~UInt64(1)) {
            let value = shared & saved
            store(value)
            return value
        }
        if shared >> 32 >= saved >> 32 {
            store(shared)
            return shared
        }
        return saved
    }
    static func active(_ delivered: [UNNotification]) -> Bool {
        let value = latest()
        if value != 0 {
            let age = Date().timeIntervalSince1970 - Double(value >> 32)
            if age >= -1 && age < maxAge { return (value & 1) == 1 }
        }
        return delivered.contains {
            ConnectivityBridge.isActionRequest($0.request) &&
            ["renovar_firma", "renovar_firma_off"].contains($0.request.content.body) &&
            Date().timeIntervalSince($0.date) < maxAge
        }
    }
    static func begin(_ id: String) {
        let value = (UInt64(Date().timeIntervalSince1970) << 32) | fingerprint(id) | 1
        store(value)
        if channel >= 0 { _ = indicatorSet(channel, value) }
    }
    static func finish(_ id: String, delivered: [UNNotification] = []) {
        let key = fingerprint(id)
        let value = latest()
        let completed: UInt64
        if value != 0, (value & 0xFFFFFFFE) == key {
            completed = value & ~UInt64(1)
        } else {
            guard let request = delivered.first(where: {
                ConnectivityBridge.isActionRequest($0.request) &&
                ["renovar_firma", "renovar_firma_off"].contains($0.request.content.body) &&
                $0.request.content.subtitle.lowercased() == id.lowercased()
            }) else { return }
            let timestamp = UInt64(max(0, request.date.timeIntervalSince1970))
            guard timestamp > value >> 32 || value == 0 else { return }
            completed = (timestamp << 32) | key
        }
        store(completed)
        if channel >= 0 { _ = indicatorSet(channel, completed) }
    }
}
