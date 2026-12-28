import Foundation

enum Exemple {
    static func mille(_ x: [Double]) -> [Double] { x.map { $0 * 1000 } }
    static let visites: [Double] = [140, 132, 151, 168, 160, 149, 143, 155, 171, 188, 176, 190, 214, 205, 198, 246, 238, 221, 262, 240, 233, 215, 209, 212, 224, 230, 219, 236, 205, 218]
    static let journee: [Double] = [4, 2, 1, 1, 1, 2, 3, 6, 9, 13, 15, 12, 9, 10, 12, 13, 11, 14, 16, 15, 14, 11, 8, 6]
    static let jours: [Double] = {
        var j: [Double] = visites
        for v in visites { j.append(v * 1.12) }
        j.append(230); j.append(218)
        return j
    }()
    static let factures: [Double] = {
        var f = [Double](repeating: 0, count: 62)
        for i in 0..<62 { if i % 7 == 3 { f[i] = 26_000 } else if i % 7 == 1 { f[i] = 6_000 } }
        return f
    }()

    static func site(_ jour: String) -> Site {
        let parMois: [Double?] = [nil, nil, nil, 2100, 2600, 3100, 3500, 3900, 4400, 5200, 5800, 6100]
        let demandes: [Double?] = [nil, nil, 20, 24, 28, 26, 31, 30, 36, 38, 41, 44]
        let vues: [Double] = mille([18, 21, 24, 26, 30, 42, 60, 78, 90, 120, 160, 175])
        let clics: [Double] = [210, 230, 260, 280, 330, 480, 700, 860, 1000, 1300, 1700, 1900]
        var s = Site(jour: jour, visites: visites, visitesParMois: parMois, demandesParMois: demandes, vuesParMois: vues, clicsParMois: clics)
        s.visitesParJour = jours
        s.demandesParJour = jours.map { (v: Double) -> Double in (v / 90).rounded() }
        s.vuesParJour = jours.map { (v: Double) -> Double in v * 42 }
        s.visitesDepuis = "2026-10-15"; s.demandesDepuis = "2026-07-02"
        let d: [Double] = journee.map { (v: Double) -> Double in v > 12 ? 1 : 0 }
        s.heures = Heures(visites: journee, visitesAvant: Array(journee.reversed()), demandes: d, demandesAvant: Array(d.reversed()), lueA: 16.5)
        return s
    }

    static func entreprise(_ jour: String) -> Entreprise {
        let noms = Jour.douzeMois(jour)
        let facture: [Double] = mille([60, 72, 80, 78, 95, 92, 120, 18, 98, 110, 105, 124]), signe: [Double] = mille([58, 80, 78, 112, 66, 94, 88, 60, 118, 126, 138, 112])
        var mois: [Entreprise.Mois] = []
        for i in 0..<12 { mois.append(Entreprise.Mois(mois: noms[i], facture: facture[i], signe: signe[i], signatures: 20)) }
        let j = max(1, Int(jour.suffix(2)) ?? 1)
        var cumul: [Double] = []
        for i in 1...j { cumul.append(124_000 * Double(i) / Double(j)) }
        let cles = ["chauffage", "climatisation", "electricite", "plomberie", "photovoltaique"], parts: [Double] = mille([320, 270, 230, 140, 90])
        var metiers: [Entreprise.Metier] = []
        for i in 0..<5 { metiers.append(Entreprise.Metier(cle: cles[i], ht: parts[i])) }
        let sg: [Double] = mille([57, 48, 39, 30, 21, 12]), po: [Double] = mille([33, 36, 39, 42, 45, 48]), au: [Double] = mille([19, 28, 37, 46, 55, 64])
        var aVenir: [Entreprise.AVenir] = []
        for i in 0..<6 { aVenir.append(Entreprise.AVenir(mois: Jour.mois(jour, i + 1), signe: sg[i], potentiel: po[i], autres: au[i])) }
        var e = Entreprise(jour: jour, mois: mois, cumul: cumul, moisAvant: 100_000, douzeMoisAvant: 900_000, metiers: metiers,
                           aFacturer: 300_000, aFacturerDevis: 42, potentiel: 260_000, potentielProjets: 90, aVenir: aVenir)
        e.factureParJour = factures
        e.signeParJour = factures.map { (v: Double) -> Double in v * 0.8 }
        e.signaturesParJour = factures.map { (v: Double) -> Double in v > 0 ? 3 : 0 }
        return e
    }
}

extension Entree {
    static let exemple: Entree = {
        let jour = Jour.iso(Date())
        return Entree(date: Date(), chiffres: Chiffres(site: Exemple.site(jour), entreprise: Exemple.entreprise(jour)), luLe: Date(), echec: nil)
    }()
}
