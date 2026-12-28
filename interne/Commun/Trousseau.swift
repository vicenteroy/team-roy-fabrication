import Foundation
import Security

struct Session: Codable, Equatable {
    var courriel: String
    var renouvellement: String
    var jeton: String
    var expire: Date
}

enum Trousseau {
    private static let service = "fr.royhabitat.interne", compte = "session"
    private static var groupe: String {
        let lu = Bundle.main.object(forInfoDictionaryKey: "TrousseauPartage") as? String ?? ""
        return lu.hasPrefix("F8K3WV4CD5.") ? lu : "F8K3WV4CD5.fr.royhabitat.interne.partage"
    }
    private static func requete() -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
         kSecAttrAccount as String: compte, kSecAttrAccessGroup as String: groupe]
    }
    @discardableResult static func ecrire(_ s: Session) -> Bool {
        guard let d = try? JSONEncoder().encode(s) else { return false }
        let maj: [String: Any] = [kSecValueData as String: d]
        let e = SecItemUpdate(requete() as CFDictionary, maj as CFDictionary)
        if e == errSecSuccess { return true }
        var q = requete()
        q[kSecValueData as String] = d
        q[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(q as CFDictionary, nil) == errSecSuccess
    }
    static func lire() -> Session? {
        var q = requete()
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var r: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &r) == errSecSuccess, let d = r as? Data else { return nil }
        return try? JSONDecoder().decode(Session.self, from: d)
    }
    static func effacer() { SecItemDelete(requete() as CFDictionary) }
}
