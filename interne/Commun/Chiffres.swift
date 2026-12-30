import Foundation


struct Chiffres: Codable, Equatable {
    var site: Site?
    var entreprise: Entreprise?
}

struct Site: Codable, Equatable {
    var jour: String
    var visites: [Double]
    var visitesParMois: [Double?]
    var demandesParMois: [Double?]
    var vuesParMois: [Double]
    var clicsParMois: [Double]
    var visitesParJour: [Double] = []
    var demandesParJour: [Double] = []
    var vuesParJour: [Double] = []
    var visitesDepuis: String?
    var demandesDepuis: String?
    var heures: Heures?
}

struct Entreprise: Codable, Equatable {
    struct Mois: Codable, Equatable { var mois: String; var facture: Double; var signe: Double; var signatures: Double }
    struct Metier: Codable, Equatable { var cle: String; var ht: Double }
    struct AVenir: Codable, Equatable { var mois: String; var signe: Double; var potentiel: Double; var autres: Double }
    var jour: String
    var mois: [Mois]
    var cumul: [Double]
    var moisAvant: Double
    var douzeMoisAvant: Double
    var metiers: [Metier]
    var aFacturer: Double, aFacturerDevis: Int
    var potentiel: Double, potentielProjets: Int
    var aVenir: [AVenir]
    var factureParJour: [Double] = []
    var signeParJour: [Double] = []
    var signaturesParJour: [Double] = []
}

extension Entreprise {
    var facture: Double { mois.last?.facture ?? 0 }
    var signe: Double { mois.last?.signe ?? 0 }
    var signatures: Int { Int((mois.last?.signatures ?? 0).rounded()) }
    var douzeMois: Double { mois.reduce(0) { $0 + $1.facture } }
    var signeDouzeMois: Double { mois.reduce(0) { $0 + $1.signe } }
    var prevu: Double { aVenir.reduce(0) { $0 + $1.signe + $1.potentiel + $1.autres } }
}

extension Site {
    var aujourdhui: Int { Int(visites.last ?? 0) }
    var hier: Int { visites.count > 1 ? Int(visites[visites.count - 2]) : 0 }
    var mois: Int { Int((visitesParMois.last ?? 0) ?? 0) }
    var vues: Double { vuesParMois.reduce(0, +) }
    var clics: Double { clicsParMois.reduce(0, +) }
    var demandes: Int { Int((demandesParMois.last ?? 0) ?? 0) }
}


enum Jour {
    static let calendrier: Calendar = {
        var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Paris")!; c.locale = Locale(identifier: "fr_FR"); return c
    }()
    static func iso(_ d: Date) -> String {
        let c = calendrier.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
    static func date(_ iso: String) -> Date? {
        let p = iso.split(separator: "-").compactMap { Int($0) }
        guard p.count == 3 else { return nil }
        return calendrier.date(from: DateComponents(year: p[0], month: p[1], day: p[2], hour: 12))
    }
    static func mois(_ m: String, _ n: Int) -> String {
        let p = m.prefix(7).split(separator: "-").compactMap { Int($0) }
        guard p.count == 2 else { return m }
        let t = p[0] * 12 + p[1] - 1 + n
        return String(format: "%04d-%02d", t / 12, t % 12 + 1)
    }
    static func douzeMois(_ jour: String) -> [String] { (0..<12).map { mois(jour, $0 - 11) } }
    static func unAnAvant(_ jour: String) -> String {
        let a = (Int(jour.prefix(4)) ?? 1) - 1
        let reste = String(jour.dropFirst(4))
        return String(format: "%04d", a) + (reste == "-02-29" ? "-02-28" : reste)
    }
    static func longueur(_ m: String) -> Int {
        guard let d = date(String(m.prefix(7)) + "-01") else { return 30 }
        return calendrier.range(of: .day, in: .month, for: d)?.count ?? 30
    }
    static func derniers(_ n: Int, _ jour: String) -> [String] {
        guard let d = date(jour) else { return [] }
        return (0..<n).compactMap { calendrier.date(byAdding: .day, value: $0 - n + 1, to: d).map(iso) }
    }
}


struct Nombre: Decodable {
    let v: Double
    init(from d: Decoder) throws {
        let c = try d.singleValueContainer()
        if c.decodeNil() { v = 0 } else if let x = try? c.decode(Double.self) { v = x } else { v = Double((try? c.decode(String.self)) ?? "") ?? 0 }
    }
}

struct ReponseDetail: Decodable {
    struct Ligne: Decodable { let periode: String; let cle: String?; let ht: Nombre?; let n: Nombre? }
    let facture: [Ligne]?
    let signe: [Ligne]?
}

struct ReponsePrevision: Decodable {
    struct Mois: Decodable { let mois: String; let carnet: Nombre?; let potentiel: Nombre?; let nouveaux: Nombre?; let sans_devis: Nombre? }
    struct Carnet: Decodable { let devis: Nombre?; let ht: Nombre? }
    struct Potentiel: Decodable { let projets: Nombre?; let espere_ht: Nombre? }
    let mois: [Mois]
    let carnet: Carnet
    let potentiel: Potentiel
}

struct ReponseTableau: Decodable {
    struct Visites: Decodable { let jour: [String: [Nombre]]? }
    struct Nouvelles: Decodable {
        let jour: [Nombre]?, heures: [Double]?, heures_prec: [Double]?
        enum Cles: String, CodingKey { case jour, heures, heures_prec }
        init(from d: Decoder) throws {
            let c = try? d.container(keyedBy: Cles.self)
            func serie(_ k: Cles) -> [Nombre]? { try? c?.decode([Nombre].self, forKey: k) }
            jour = serie(.jour); heures = serie(.heures)?.map(\.v); heures_prec = serie(.heures_prec)?.map(\.v)
        }
    }
    struct Demandes: Decodable { let jour: [Nombre]?; let depuis: String?; let nouvelles: Nouvelles? }
    struct ParHeure: Decodable {
        let jour: [Double]?, avant: [Double]?
        private struct Serie: Decodable { let arrivee: [Nombre]? }
        enum Cles: String, CodingKey { case par_heure, par_heure_prec }
        init(from d: Decoder) throws {
            let c = try? d.container(keyedBy: Cles.self)
            jour = (try? c?.decode(Serie.self, forKey: .par_heure))?.arrivee?.map(\.v)
            avant = (try? c?.decode(Serie.self, forKey: .par_heure_prec))?.arrivee?.map(\.v)
        }
    }
    struct LigneGoogle: Decodable {
        let jour: String, clics: Double, vues: Double
        init(from d: Decoder) throws {
            var c = try d.unkeyedContainer()
            jour = try c.decode(String.self); clics = try c.decode(Nombre.self).v; vues = try c.decode(Nombre.self).v
        }
    }
    struct Google: Decodable { let jour: [LigneGoogle]? }
    let dates: [String]
    let depuis: String?
    let visites: Visites?
    let demandes: Demandes?
    let google: Google?
    let heures: ParHeure?
}


extension Site {
    init(_ r: ReponseTableau, jour: String, heures h: Heures? = nil) {
        self.jour = jour
        var parJour: [String: Double] = [:]
        for (_, serie) in r.visites?.jour ?? [:] { for (i, n) in serie.enumerated() where i < r.dates.count { parJour[r.dates[i], default: 0] += n.v } }
        visites = Jour.derniers(30, jour).map { parJour[$0] ?? 0 }
        let mois = Jour.douzeMois(jour)
        func parMois(_ s: [String: Double], depuis: String?) -> [Double?] {
            mois.map { m in
                if let d = depuis, !d.isEmpty, m < String(d.prefix(7)) { return nil }
                return s.reduce(0) { $1.key.hasPrefix(m) ? $0 + $1.value : $0 }
            }
        }
        visitesParMois = parMois(parJour, depuis: r.depuis)
        var dem: [String: Double] = [:]
        for (i, n) in (r.demandes?.nouvelles?.jour ?? r.demandes?.jour ?? []).enumerated() where i < r.dates.count { dem[r.dates[i], default: 0] += n.v }
        demandesParMois = parMois(dem, depuis: r.demandes?.depuis)
        let g = r.google?.jour ?? []
        vuesParMois = mois.map { m in g.reduce(0) { $1.jour.hasPrefix(m) ? $0 + $1.vues : $0 } }
        clicsParMois = mois.map { m in g.reduce(0) { $1.jour.hasPrefix(m) ? $0 + $1.clics : $0 } }
        let jours = Jour.derniers(62, jour)
        visitesParJour = jours.map { parJour[$0] ?? 0 }
        demandesParJour = jours.map { dem[$0] ?? 0 }
        vuesParJour = jours.map { j in g.reduce(0) { $1.jour == j ? $0 + $1.vues : $0 } }
        visitesDepuis = r.depuis; demandesDepuis = r.demandes?.depuis
        heures = h
    }
}

extension Entreprise {
    init(detail: ReponseDetail, avant: ReponseDetail, prevision: ReponsePrevision, jour: String) {
        self.jour = jour
        let f = detail.facture ?? [], s = detail.signe ?? [], cles = Jour.douzeMois(jour), enCours = String(jour.prefix(7))
        mois = cles.map { m in
            Mois(mois: m,
                 facture: f.reduce(0) { $1.periode.hasPrefix(m) ? $0 + ($1.ht?.v ?? 0) : $0 },
                 signe: s.reduce(0) { $1.periode.hasPrefix(m) ? $0 + ($1.ht?.v ?? 0) : $0 },
                 signatures: s.reduce(0) { $1.periode.hasPrefix(m) ? $0 + ($1.n?.v ?? 0) : $0 })
        }
        var parJour: [String: Double] = [:]
        for l in f where l.periode.hasPrefix(enCours) { parJour[l.periode, default: 0] += l.ht?.v ?? 0 }
        let jours = Jour.derniers(62, jour)
        func serie(_ l: [ReponseDetail.Ligne], _ v: (ReponseDetail.Ligne) -> Double) -> [Double] {
            var t: [String: Double] = [:]
            for x in l { t[x.periode, default: 0] += v(x) }
            return jours.map { t[$0] ?? 0 }
        }
        factureParJour = serie(f) { $0.ht?.v ?? 0 }; signeParJour = serie(s) { $0.ht?.v ?? 0 }; signaturesParJour = serie(s) { $0.n?.v ?? 0 }
        var c: [Double] = [], somme = 0.0
        for j in 1...max(1, Int(jour.suffix(2)) ?? 1) { somme += parJour[String(format: "%@-%02d", enCours, j)] ?? 0; c.append(somme) }
        cumul = c
        let a = avant.facture ?? [], moisDAvant = Jour.mois(jour, -12)
        douzeMoisAvant = a.reduce(0) { $0 + ($1.ht?.v ?? 0) }
        moisAvant = a.reduce(0) { $1.periode.hasPrefix(moisDAvant) ? $0 + ($1.ht?.v ?? 0) : $0 }
        var m: [String: Double] = [:]
        for l in f { m[l.cle ?? "autre", default: 0] += l.ht?.v ?? 0 }
        metiers = ["chauffage", "climatisation", "electricite", "plomberie", "photovoltaique"].map { Metier(cle: $0, ht: max(0, m[$0] ?? 0)) }
        aFacturer = prevision.carnet.ht?.v ?? 0; aFacturerDevis = Int(prevision.carnet.devis?.v ?? 0)
        potentiel = prevision.potentiel.espere_ht?.v ?? 0; potentielProjets = Int(prevision.potentiel.projets?.v ?? 0)
        aVenir = []
        for x in prevision.mois.sorted(by: { $0.mois < $1.mois }) where x.mois > enCours && aVenir.count < 6 {
            let nouveaux: Double = x.nouveaux?.v ?? 0, sansDevis: Double = x.sans_devis?.v ?? 0
            aVenir.append(AVenir(mois: x.mois, signe: x.carnet?.v ?? 0, potentiel: x.potentiel?.v ?? 0, autres: nouveaux + sansDevis))
        }
    }
}


let nb = "\u{00A0}"

enum Ecrire {
    static func nombre(_ v: Double, _ d: Int = 0) -> String {
        let a = abs(v), p = pow(10, Double(d)), r = (a * p).rounded() / p
        let entier = Int(r), decimales = Int(((r - Double(entier)) * p).rounded())
        var s = String(entier), g: [String] = []
        while s.count > 3 { g.insert(String(s.suffix(3)), at: 0); s = String(s.dropLast(3)) }
        g.insert(s, at: 0)
        let moins = v < 0 && r > 0 ? "−" : ""
        return moins + g.joined(separator: nb) + (d > 0 ? "," + String(format: "%0\(d)d", decimales) : "")
    }
    static func montant(_ v: Double) -> (String, String) {
        let a = abs(v)
        return a >= 999_500 ? (nombre(v / 1e6, 2), "M€") : a >= 10_000 ? (nombre(v / 1e3), "k€") : (nombre(v), "€")
    }
    static func compte(_ v: Double) -> (String, String) {
        let a = abs(v)
        return a >= 999_500 ? (nombre(v / 1e6, 2), "M") : a >= 100_000 ? (nombre(v / 1e3), "k") : (nombre(v), "")
    }
    static func enLigne(_ x: (String, String)) -> String { x.1.isEmpty ? x.0 : x.0 + nb + x.1 }
    static func ecart(_ v: Double, _ avant: Double) -> String? {
        guard avant > 0 else { return nil }
        let p = ((v / avant - 1) * 100).rounded()
        return (p > 0 ? "+" : p < 0 ? "−" : "") + nombre(abs(p)) + nb + "%"
    }
    static func ecartDuMois(_ jours: [Double], _ jour: String, retard: Bool = false) -> String? {
        let n = jours.count, rang = Int(jour.prefix(10).suffix(2)) ?? 1, dAvant = Jour.longueur(Jour.mois(jour, -1)), debut = n - rang - dAvant
        guard debut >= 0 else { return nil }
        var finis = rang - 1
        while retard, finis > 0, jours[n - rang + finis - 1] == 0 { finis -= 1 }
        guard finis > 0 else { return nil }
        return ecart(jours[(n - rang)..<(n - rang + finis)].reduce(0, +), jours[debut..<(debut + min(finis, dAvant))].reduce(0, +))
    }
    static func pluriel(_ n: Int, _ mot: String) -> String { nombre(Double(n)) + nb + mot + (n > 1 && !mot.hasSuffix("s") ? "s" : "") }

    static let moisLongs = ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre"]
    static let moisCourts = ["janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc."]
    private static func rang(_ m: String) -> Int { min(12, max(1, Int(m.prefix(7).suffix(2)) ?? 1)) - 1 }
    static func mois(_ m: String) -> String { moisLongs[rang(m)] }
    static func moisCourt(_ m: String) -> String { moisCourts[rang(m)] }
    static func moisTitre(_ m: String) -> String { let n = mois(m); return n.prefix(1).uppercased() + n.dropFirst() }
    static func initiale(_ m: String) -> String { mois(m).prefix(1).uppercased() }
    static func enMois(_ m: String) -> String { "en " + mois(m) }
    static func jour(_ j: String, vuLe d: Date) -> String {
        if j == Jour.iso(d) { return "Aujourd’hui" }
        if let v = Jour.calendrier.date(byAdding: .day, value: -1, to: d), Jour.iso(v) == j { return "Hier" }
        return jourCourt(j)
    }
    static func jourCourt(_ j: String) -> String { "\(Int(j.prefix(10).suffix(2)) ?? 1)" + nb + moisCourt(j) }
    static func nomDuJour(_ j: String) -> String {
        let noms = ["dimanche", "lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi"]
        return Jour.date(j).map { noms[(Jour.calendrier.component(.weekday, from: $0) - 1) % 7] } ?? "avant"
    }
    static let metiers = ["chauffage": "Chauffage", "climatisation": "Clim", "electricite": "Élec", "plomberie": "Plomberie", "photovoltaique": "Solaire"]
}
