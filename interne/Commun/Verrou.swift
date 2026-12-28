import Foundation


enum Mesure: String, CaseIterable, Identifiable {
    case visites, demandes, google, facture, signe, aFacturer
    var id: String { rawValue }
    var nom: String {
        switch self {
        case .visites: return "Visites"
        case .demandes: return "Demandes"
        case .google: return "Vues Google"
        case .facture: return "CA facturé"
        case .signe: return "Signé"
        case .aFacturer: return "À facturer"
        }
    }
    var precision: String {
        switch self {
        case .visites, .demandes: return "Aujourd’hui, 7 jours, ce mois ou 12 mois."
        case .google, .facture, .signe: return "7 jours, ce mois ou 12 mois."
        case .aFacturer: return "Le signé qui reste à facturer, et six mois à venir."
        }
    }
    var periodes: [Periode] {
        switch self {
        case .visites, .demandes: return [.jour, .semaine, .mois, .annee]
        case .google, .facture, .signe: return [.semaine, .mois, .annee]
        case .aFacturer: return [.mois]
        }
    }
    var prive: Bool { self == .facture || self == .signe || self == .aFacturer }
}

enum Periode: String, CaseIterable { case jour, semaine, mois, annee }

struct Barrette: Equatable { var v: Double?; var pale = false }

struct Bloc: Equatable {
    var titre: String, chiffre: String, note: String
    var barres: [Barrette]
}

struct Heures: Codable, Equatable {
    var visites: [Double], visitesAvant: [Double]
    var demandes: [Double], demandesAvant: [Double]
    var lueA: Double
    func arretee(_ s: [Double]) -> Double {
        let h = Int(lueA)
        return s.prefix(h).reduce(0, +) + (h < s.count ? s[h] * (lueA - Double(h)) : 0)
    }
}

extension Heures {
    init?(_ r: ReponseTableau, lueA: Double) {
        guard let v = r.heures?.jour, v.count == 24 else { return nil }
        func complet(_ s: [Double]?) -> [Double] { s?.count == 24 ? s! : [Double](repeating: 0, count: 24) }
        visites = v; visitesAvant = complet(r.heures?.avant)
        demandes = complet(r.demandes?.nouvelles?.heures); demandesAvant = complet(r.demandes?.nouvelles?.heures_prec)
        self.lueA = min(23.99, max(0, lueA))
    }
}

extension Bloc {
    init?(_ m: Mesure, _ p: Periode, _ c: Chiffres, vuLe: Date) {
        switch m {
        case .visites:
            guard let s = c.site else { return nil }
            self.init(m, p, s, s.visitesParJour, s.visitesParMois, depuis: s.visitesDepuis, heures: s.heures.map { ($0.visites, $0.visitesAvant) }, vuLe: vuLe)
        case .demandes:
            guard let s = c.site else { return nil }
            self.init(m, p, s, s.demandesParJour, s.demandesParMois, depuis: s.demandesDepuis, heures: s.heures.map { ($0.demandes, $0.demandesAvant) }, vuLe: vuLe)
        case .google:
            guard let s = c.site else { return nil }
            self.init(m, p, s, s.vuesParJour, s.vuesParMois, depuis: nil, heures: nil, vuLe: vuLe)
        case .facture:
            guard let e = c.entreprise else { return nil }
            self.init(argent: m, p, e, e.factureParJour, e.mois.map(\.facture))
        case .signe:
            guard let e = c.entreprise else { return nil }
            self.init(argent: m, p, e, e.signeParJour, e.mois.map(\.signe))
        case .aFacturer:
            guard let e = c.entreprise else { return nil }
            self.init(titre: m.nom, chiffre: Ecrire.enLigne(Ecrire.montant(e.aFacturer)), note: Ecrire.pluriel(e.aFacturerDevis, "devis") + (e.aFacturerDevis > 1 ? " signés" : " signé"),
                      barres: e.mois.suffix(6).map { Barrette(v: max(0, $0.facture)) } + e.aVenir.map { Barrette(v: max(0, $0.signe), pale: true) })
        }
    }

    private init(_ m: Mesure, _ p: Periode, _ s: Site, _ jours: [Double], _ mois: [Double?], depuis: String?, heures: ([Double], [Double])?, vuLe: Date) {
        let n = jours.count, rang = Int(s.jour.suffix(2)) ?? 1, vu = Ecrire.jour(s.jour, vuLe: vuLe)
        func total(_ r: Range<Int>) -> Double { jours[r.clamped(to: 0..<n)].reduce(0, +) }
        func compte(_ v: Double) -> String { Ecrire.enLigne(Ecrire.compte(v)) }
        func avec(_ quoi: String, _ v: Double, _ avant: Double) -> String { Ecrire.ecart(v, avant).map { quoi + ", " + $0 } ?? quoi }
        switch p {
        case .jour:
            let v = jours.last ?? 0, semaineAvant = n > 7 ? jours[n - 8] : 0, nomDuJour = Ecrire.nomDuJour(s.jour)
            titre = m.nom + (vu == "Aujourd’hui" ? " du jour" : vu == "Hier" ? " d’hier" : ", " + vu)
            chiffre = compte(v)
            if vu == "Aujourd’hui", semaineAvant >= 20, let h = s.heures, let a = heures, let e = Ecrire.ecart(v, h.arretee(a.1)) { note = e + " sur " + nomDuJour }
            else { note = compte(semaineAvant) + " " + nomDuJour + " dernier" }
            guard let h = s.heures, let a = heures else { barres = []; return }
            barres = (0..<24).map { $0 <= Int(h.lueA) || vu != "Aujourd’hui" ? Barrette(v: a.0[$0]) : Barrette(v: a.1[$0], pale: true) }
        case .semaine:
            let fin = m == .google ? n - 1 : n, v = total(fin - 7..<fin)
            var avant = total(fin - 14..<fin - 7)
            if m != .google, let h = s.heures, let a = heures, n >= 8 { avant += h.arretee(a.1) - jours[n - 8] }
            titre = m.nom; chiffre = compte(v); note = avec("7" + nb + "jours", v, avant)
            barres = jours[max(0, fin - 14)..<max(0, fin)].enumerated().map { Barrette(v: $0.element, pale: $0.offset < 7) }
        case .mois:
            let v = total(n - rang..<n), dAvant = Jour.longueur(Jour.mois(s.jour, -1)), duree = Jour.longueur(String(s.jour.prefix(7)))
            let finis = rang - 1, debutAvant = n - rang - dAvant
            titre = m.nom; chiffre = compte(v)
            note = finis > 0 ? avec(Ecrire.mois(s.jour), total(n - rang..<n - 1), total(debutAvant..<debutAvant + min(finis, dAvant))) : Ecrire.mois(s.jour)
            let comptes = m == .google ? rang - 1 : rang
            barres = (0..<duree).map { j in
                if j < comptes { return Barrette(v: jours[max(0, n - rang + j)]) }
                let k = debutAvant + j
                return Barrette(v: j < dAvant && k >= 0 ? jours[k] : nil, pale: true)
            }
        case .annee:
            titre = m.nom; chiffre = compte(mois.reduce(0) { $0 + ($1 ?? 0) })
            note = mois.contains { $0 == nil } && depuis != nil ? "depuis le " + Ecrire.jourCourt(depuis!) : "12" + nb + "mois"
            barres = mois.map { Barrette(v: $0) }
        }
    }

    private init(argent m: Mesure, _ p: Periode, _ e: Entreprise, _ jours: [Double], _ mois: [Double]) {
        let n = jours.count, rang = Int(e.jour.suffix(2)) ?? 1, nom = Ecrire.mois(e.jour)
        func devis(_ x: Double) -> String { Ecrire.pluriel(Int(x.rounded()), "devis") }
        titre = m.nom
        switch p {
        case .jour, .semaine:
            chiffre = Ecrire.enLigne(Ecrire.montant(jours.suffix(7).reduce(0, +)))
            note = m == .signe ? devis(e.signaturesParJour.suffix(7).reduce(0, +)) + ", 7" + nb + "jours" : "7" + nb + "jours"
            barres = jours.suffix(14).enumerated().map { Barrette(v: max(0, $0.element), pale: $0.offset < 7) }
        case .mois:
            chiffre = Ecrire.enLigne(Ecrire.montant(mois.last ?? 0))
            if m == .signe { note = devis(e.mois.last?.signatures ?? 0) + " en " + Ecrire.moisCourt(e.jour) }
            else { note = Ecrire.ecart(e.facture, e.moisAvant).map { nom + ", " + $0 } ?? nom }
            var somme = 0.0
            barres = (0..<Jour.longueur(e.jour)).map { j in
                guard j < rang, n >= rang else { return Barrette(v: nil) }
                somme += jours[n - rang + j]
                return Barrette(v: max(0, somme))
            }
        case .annee:
            chiffre = Ecrire.enLigne(Ecrire.montant(mois.reduce(0, +)))
            let douze = "12" + nb + "mois"
            if m == .signe { note = devis(e.mois.reduce(0) { $0 + $1.signatures }) + ", " + douze }
            else { note = Ecrire.ecart(e.douzeMois, e.douzeMoisAvant).map { douze + ", " + $0 } ?? douze }
            barres = mois.map { Barrette(v: max(0, $0)) }
        }
    }
}
