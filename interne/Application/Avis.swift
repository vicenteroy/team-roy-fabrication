import UIKit
import UserNotifications


enum Avis {
    private static let cleJeton = "avis-jeton", cleCoupe = "avis-coupes"
    @MainActor private static var attente: [CheckedContinuation<Void, Never>] = []

    static func etat() async -> [String: Any] {
        let r = await UNUserNotificationCenter.current().notificationSettings()
        let a: String
        switch r.authorizationStatus {
        case .notDetermined: a = "a-demander"
        case .denied: a = "non"
        default: a = "oui"
        }
        let d = UserDefaults.standard
        return ["autorisation": a, "jeton": a == "oui" && !d.bool(forKey: cleCoupe) ? d.string(forKey: cleJeton) ?? "" : ""]
    }
    static func demander() async -> [String: Any] {
        UserDefaults.standard.set(false, forKey: cleCoupe)
        if (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) == true { await inscrire() }
        return await etat()
    }
    @MainActor static func couper() async -> [String: Any] {
        UserDefaults.standard.set(true, forKey: cleCoupe)
        UIApplication.shared.unregisterForRemoteNotifications()
        return await etat()
    }
    static func reprendre() async {
        let e = await etat()
        if e["autorisation"] as? String == "oui", !UserDefaults.standard.bool(forKey: cleCoupe) { await inscrire() }
    }
    @MainActor private static func inscrire() async {
        let garde = Task { @MainActor in try? await Task.sleep(nanoseconds: 10_000_000_000); recu(nil) }
        await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in
            attente.append(c)
            UIApplication.shared.registerForRemoteNotifications()
        }
        garde.cancel()
    }
    @MainActor static func recu(_ jeton: String?) {
        if let j = jeton { UserDefaults.standard.set(j, forKey: cleJeton) }
        let a = attente
        attente = []
        for c in a { c.resume() }
    }
}
