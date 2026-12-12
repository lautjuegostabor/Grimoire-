import AppIntents
import Foundation
import UserNotifications
import UIKit

/// The automation connects the selected development VPN, runs this host-only
/// renewal, then disconnects the same profile and finalizes the request.
/// Expected renewal failures return a message so cleanup can continue.
struct RenewGrimoireSigningIntent: LongRunningIntent, CancellableIntent {
    static var title: LocalizedStringResource = "Renovar perfiles de Grimoire"
    static var description = IntentDescription("Renueva y verifica los tres perfiles. Deja el resultado en el Centro de notificaciones.")
    static var openAppWhenRun = false
    static var allowedExecutionTargets: IntentExecutionTargets { .main }
    @MainActor private static var actionInProgress = false

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        guard Bundle.main.bundleURL.pathExtension == "app" else {
            let message = "La firma debe ejecutarse en Grimoire."
            await RenewalResultNotification.publish(success: false, message: message)
            return .result(value: message)
        }
        let signing = GrimoireSigning.shared
        // A duplicate tap must not overwrite the result of the ongoing run.
        guard !Self.actionInProgress, !signing.running, !signing.setupActive else {
            return .result(value: "Ya hay una operación de firma en curso.")
        }
        Self.actionInProgress = true
        defer { Self.actionInProgress = false }
        signing.update()
        guard signing.configured else {
            let message = "Configurá primero la firma de Grimoire."
            await RenewalResultNotification.publish(success: false, message: message)
            return .result(value: message)
        }

        // iOS 27 grants extended background execution to LongRunningIntent.
        // Keep the original action identifier and return type for installed shortcuts.
        // Progress measures actual checkpoints, not an estimated timer.
        progress.totalUnitCount = 2
        progress.completedUnitCount = 1 // session/configuration preflight completed
        let success: Bool
        var interrupted = false
        do {
            success = try await performBackgroundTask {
                try Task.checkCancellation()
                return await signing.renew()
            } onCancel: { _ in
                Task { @MainActor in signing.cancelCurrentRenewal() }
            }
            interrupted = Task.isCancelled
        } catch {
            interrupted = true
            signing.cancelCurrentRenewal()
            success = false
        }
        progress.completedUnitCount = 2 // engine returned; success is determined separately
        let message: String
        if success && !interrupted, let expiry = signing.expiry {
            message = "Tres perfiles renovados y verificados. Vencimiento: " + expiry.formatted(date: .abbreviated, time: .shortened) + "."
        } else {
            message = interrupted ? "iOS interrumpió la renovación. Comprobá el estado en Firma." : signing.status
        }
        await RenewalResultNotification.publish(success: success && !interrupted, message: message)
        return .result(value: message)
    }
}

/// Persistent latest result. Distinct from action requests, so routine
/// acknowledgement/cleanup cannot delete it or trigger the automation again.
enum RenewalResultNotification {
    static let identifier = "grimoire.signing.result.latest"
    static let title = "Grimoire · Firma"

    @MainActor static func publish(success: Bool, message: String) async {
        let center = UNUserNotificationCenter.current()
        let content = UNMutableNotificationContent()
        content.title = title
        content.subtitle = success ? "Firma renovada" : "Renovación no confirmada"
        content.body = message
        content.sound = nil
        content.interruptionLevel = .passive
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
        do {
            try await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: nil))
        } catch {
            // The signing result stays available in the app even when iOS
            // rejects delivery. Do not undo a verified renewal.
            NSLog("Grimoire: no se pudo entregar el resultado de firma.")
        }
    }
}

