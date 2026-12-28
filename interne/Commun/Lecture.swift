import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif


enum Echec: Error, Equatable {
    case deconnecte, reseau, refuse(String)
    var phrase: String {
        switch self {
        case .deconnecte: return "Connectez-vous."
        case .reseau: return "Pas de réseau, ou le service ne répond pas."
        case .refuse(let m): return m
        }
    }
}

enum Reseau {
    static func envoyer(_ url: URL, type: String, corps: Data) async throws -> (Int, Data) {
        var r = URLRequest(url: url, timeoutInterval: 20)
        r.httpMethod = "POST"; r.httpBody = corps; r.cachePolicy = .reloadIgnoringLocalCacheData
        r.setValue(type, forHTTPHeaderField: "Content-Type")
        do {
            let (d, rep) = try await URLSession.shared.data(for: r)
            return ((rep as? HTTPURLResponse)?.statusCode ?? 0, d)
        } catch { throw Echec.reseau }
    }
}

enum Compte {
    private static var cle: String { Bundle.main.object(forInfoDictionaryKey: "CleFirebase") as? String ?? "" }
    private struct Renouvellement: Decodable { let id_token: String; let refresh_token: String; let expires_in: String }
    private struct Erreur: Decodable { struct E: Decodable { let message: String? }; let error: E? }

    static func garder(courriel: String, jeton: String, renouvellement: String) -> Bool {
        let avant = Trousseau.lire()
        guard !renouvellement.isEmpty else { Trousseau.effacer(); return avant != nil }
        if avant?.renouvellement == renouvellement { return false }
        Trousseau.ecrire(Session(courriel: courriel, renouvellement: renouvellement, jeton: jeton, expire: Date()))
        return avant?.courriel != courriel
    }

    static func jeton() async throws -> String {
        guard var s = Trousseau.lire() else { throw Echec.deconnecte }
        if s.expire > Date() { return s.jeton }
        guard let url = URL(string: "https://securetoken.googleapis.com/v1/token?key=\(cle)") else { throw Echec.reseau }
        var autorises = CharacterSet.alphanumerics; autorises.insert(charactersIn: "-._~")
        let r = s.renouvellement.addingPercentEncoding(withAllowedCharacters: autorises) ?? ""
        let (code, d) = try await Reseau.envoyer(url, type: "application/x-www-form-urlencoded", corps: Data("grant_type=refresh_token&refresh_token=\(r)".utf8))
        guard code == 200, let n = try? JSONDecoder().decode(Renouvellement.self, from: d) else {
            let m = (try? JSONDecoder().decode(Erreur.self, from: d))?.error?.message ?? ""
            if ["TOKEN_EXPIRED", "USER_DISABLED", "USER_NOT_FOUND", "INVALID_REFRESH_TOKEN"].contains(where: { m.hasPrefix($0) }) { Trousseau.effacer(); throw Echec.deconnecte }
            throw Echec.reseau
        }
        s.jeton = n.id_token; s.renouvellement = n.refresh_token; s.expire = Date().addingTimeInterval((Double(n.expires_in) ?? 3600) - 120)
        Trousseau.ecrire(s)
        return s.jeton
    }
}

enum Service {
    static let base = "https://roy-habitat.fr/wp-json/roy/v1/"
    private struct Refus: Decodable { let message: String? }

    static func lire<T: Decodable>(_ route: String, _ corps: [String: Any], jeton: String, _ type: T.Type) async throws -> T {
        var c = corps; c["jeton"] = jeton
        guard let url = URL(string: base + route), let d = try? JSONSerialization.data(withJSONObject: c) else { throw Echec.reseau }
        let (code, r) = try await Reseau.envoyer(url, type: "application/json", corps: d)
        if code == 401 || code == 403 { throw Echec.refuse((try? JSONDecoder().decode(Refus.self, from: r))?.message ?? "Accès refusé.") }
        guard code == 200, let v = try? JSONDecoder().decode(T.self, from: r) else { throw Echec.reseau }
        return v
    }
    static func site(_ jour: String, jeton: String) async throws -> Site {
        async let annee = lire("mesure/tableau", demandeTableau(jour), jeton: jeton, ReponseTableau.self)
        async let journee = try? lire("mesure/tableau", ["du": jour, "au": jour], jeton: jeton, ReponseTableau.self)
        let c = Jour.calendrier.dateComponents([.hour, .minute], from: Date())
        let h = await journee.flatMap { Heures($0, lueA: Double(c.hour ?? 0) + Double(c.minute ?? 0) / 60) }
        return Site(try await annee, jour: jour, heures: h)
    }
    static func entreprise(_ jour: String, jeton: String) async throws -> Entreprise {
        async let detail = lire("batigest/chiffres", demandeDetail(jour), jeton: jeton, ReponseDetail.self)
        async let avant = lire("batigest/chiffres", demandeAvant(jour), jeton: jeton, ReponseDetail.self)
        async let prevision = lire("batigest/chiffres", ["action": "prevision"], jeton: jeton, ReponsePrevision.self)
        return Entreprise(detail: try await detail, avant: try await avant, prevision: try await prevision, jour: jour)
    }
    static func demandeTableau(_ jour: String) -> [String: Any] { ["du": Jour.mois(jour, -11) + "-01", "au": jour] }
    static func demandeDetail(_ jour: String) -> [String: Any] {
        ["action": "detail", "du": Jour.mois(jour, -11) + "-01", "au": jour, "pas": "jour", "par": "metier", "quoi": ["facture", "signe"]]
    }
    static func demandeAvant(_ jour: String) -> [String: Any] {
        ["action": "detail", "du": Jour.mois(jour, -23) + "-01", "au": Jour.unAnAvant(jour), "pas": "mois", "par": "", "quoi": ["facture"]]
    }
}

struct Etat: Equatable {
    var chiffres: Chiffres
    var luLe: Date?
    var echec: Echec?
}

actor Lecteur {
    static let partage = Lecteur()
    private var enCours: Task<Etat, Never>?
    private let cle = "chiffres-1", cleDate = "chiffres-1-le"

    func lire(forcer: Bool = false) async -> Etat {
        let m = memoire()
        if !forcer, let le = m.luLe, Date().timeIntervalSince(le) < 300, le <= Date(), Trousseau.lire() != nil { return m }
        if let t = enCours { return await t.value }
        let t = Task { await self.relire() }
        enCours = t
        let e = await t.value
        enCours = nil
        return e
    }
    func memoire() -> Etat {
        let d = UserDefaults.standard, t = d.double(forKey: cleDate)
        let c = d.data(forKey: cle).flatMap { try? JSONDecoder().decode(Chiffres.self, from: $0) }
        return Etat(chiffres: c ?? Chiffres(), luLe: t > 0 ? Date(timeIntervalSince1970: t) : nil, echec: nil)
    }
    func oublier() { UserDefaults.standard.removeObject(forKey: cle); UserDefaults.standard.removeObject(forKey: cleDate) }

    private func relire() async -> Etat {
        var e = memoire()
        do {
            let jeton = try await Compte.jeton(), jour = Jour.iso(Date())
            async let s = resultat { try await Service.site(jour, jeton: jeton) }
            async let b = resultat { try await Service.entreprise(jour, jeton: jeton) }
            switch await s { case .success(let v): e.chiffres.site = v; case .failure(let x): e.echec = x }
            switch await b { case .success(let v): e.chiffres.entreprise = v; case .failure(let x): e.echec = x }
            if let d = try? JSONEncoder().encode(e.chiffres) { UserDefaults.standard.set(d, forKey: cle) }
            if e.echec == nil { e.luLe = Date(); UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: cleDate) }
        } catch let x as Echec {
            if x == .deconnecte { oublier(); return Etat(chiffres: Chiffres(), luLe: nil, echec: .deconnecte) }
            e.echec = x
        } catch { e.echec = .reseau }
        return e
    }
    private nonisolated func resultat<T: Sendable>(_ f: @Sendable () async throws -> T) async -> Result<T, Echec> {
        do { return .success(try await f()) } catch let e as Echec { return .failure(e) } catch { return .failure(.reseau) }
    }
}
