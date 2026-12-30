import SwiftUI
import WidgetKit


struct Entree: TimelineEntry, Equatable {
    let date: Date
    var chiffres = Chiffres()
    var luLe: Date?
    var echec: Echec?
}

enum Genre: String, CaseIterable, Identifiable {
    case visitesEtCA, signatures, aVenir, pilotage, siteEtFacture, caEtGoogle, metiers, visites, caDuMois
    var id: String { rawValue }
    var nom: String {
        switch self {
        case .visitesEtCA: return "Visites et CA du mois"
        case .signatures: return "Signatures"
        case .aVenir: return "CA à venir"
        case .pilotage: return "Pilotage"
        case .siteEtFacture: return "Du site à la facture"
        case .caEtGoogle: return "CA et vues Google"
        case .metiers: return "CA par métier"
        case .visites: return "Visites du jour"
        case .caDuMois: return "CA du mois"
        }
    }
    var precision: String {
        switch self {
        case .visitesEtCA: return "Visites du jour et du mois, CA facturé."
        case .signatures: return "Signé du mois, à facturer, potentiel."
        case .aVenir: return "Six mois facturés, six mois prévus."
        case .pilotage: return "Visites, CA, signatures et CA à venir."
        case .siteEtFacture: return "Google, visites, demandes, signé, facturé."
        case .caEtGoogle: return "Douze mois de CA et de vues dans Google."
        case .metiers: return "Le CA de douze mois, métier par métier."
        case .visites: return "Les visites du site, jour après jour."
        case .caDuMois: return "Le facturé du mois, jour après jour."
        }
    }
    var halo: Teinte.Halo {
        switch self {
        case .visitesEtCA, .pilotage, .visites: return .visites
        case .signatures: return .encre
        case .siteEtFacture: return .google
        case .aVenir, .caEtGoogle, .metiers, .caDuMois: return .ca
        }
    }
    var familles: [WidgetFamily] {
        switch self {
        case .visitesEtCA, .aVenir, .caEtGoogle, .metiers: return [.systemMedium]
        case .signatures: return [.systemSmall, .systemMedium]
        case .pilotage:
            if #available(iOS 27.0, *) { return [.systemLarge, .systemExtraLargePortrait] }
            return [.systemLarge]
        case .siteEtFacture: return [.systemLarge]
        case .visites: return [.systemSmall, .accessoryCircular, .accessoryInline]
        case .caDuMois: return [.systemSmall]
        }
    }
}

extension WidgetFamily {
    var verrouille: Bool { self == .accessoryCircular || self == .accessoryRectangular || self == .accessoryInline }
    var pageEntiere: Bool { if #available(iOS 27.0, *) { return self == .systemExtraLargePortrait }; return false }
}

struct VueDuWidget: View {
    let genre: Genre, entree: Entree, famille: WidgetFamily

    private var manque: String? {
        if entree.echec == .deconnecte { return "Ouvrez Team ROY pour vous connecter." }
        let s = entree.chiffres.site != nil, e = entree.chiffres.entreprise != nil
        let complet: Bool
        switch genre {
        case .visites: complet = s
        case .signatures, .aVenir, .metiers, .caDuMois: complet = e
        case .visitesEtCA, .pilotage, .siteEtFacture, .caEtGoogle: complet = s && e
        }
        return complet ? nil : (entree.echec?.phrase ?? "Pas encore de chiffres.")
    }

    var body: some View {
        if let m = manque {
            if famille == .accessoryInline { Text("Team ROY") }
            else if famille == .accessoryCircular { Text("—").font(Police.chiffre(22)) }
            else {
                VStack(alignment: .leading, spacing: 5) {
                    Text(genre.nom).font(Police.titre(famille.verrouille ? 13 : 14)).foregroundStyle(famille.verrouille ? Color.primary : Teinte.encre)
                    Text(m).font(Police.note(12)).foregroundStyle(famille.verrouille ? Color.secondary : Teinte.texte2)
                }
                .padding(famille.verrouille ? 0 : 16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: famille.verrouille ? .leading : .topLeading)
            }
        } else {
            contenu
                .overlay(alignment: .bottomLeading) { if !famille.verrouille { ancien } }
        }
    }

    @ViewBuilder private var ancien: some View {
        if let le = entree.luLe, entree.date.timeIntervalSince(le) > 3 * 3600 {
            let c = Jour.calendrier.dateComponents([.hour, .minute], from: le)
            Text(String(format: "%d\u{00A0}h\u{00A0}%02d", c.hour ?? 0, c.minute ?? 0)).font(Police.titre(9.5)).foregroundStyle(Teinte.texte2)
                .padding(.horizontal, 6).padding(.vertical, 3).background(Teinte.fond.opacity(0.85), in: Capsule()).padding(.leading, 12).padding(.bottom, 9)
        }
    }

    @ViewBuilder private var contenu: some View {
        let s = entree.chiffres.site ?? Site(jour: "", visites: [], visitesParMois: [], demandesParMois: [], vuesParMois: [], clicsParMois: [])
        let e = entree.chiffres.entreprise ?? .vide
        switch genre {
        case .visitesEtCA: VueVisitesEtCA(s: s, e: e, date: entree.date)
        case .signatures: if famille == .systemSmall { VueSigneDuMois(e: e) } else { VueSignatures(e: e) }
        case .aVenir: VueAVenir(e: e)
        case .pilotage: VuePilotage(s: s, e: e, date: entree.date, page: famille.pageEntiere)
        case .siteEtFacture: VueSiteEtFacture(s: s, e: e)
        case .caEtGoogle: VueCAEtGoogle(s: s, e: e)
        case .metiers: VueMetiers(e: e)
        case .visites: VueVisites(s: s, date: entree.date, famille: famille)
        case .caDuMois: VueCADuMois(e: e)
        }
    }
}

extension Entreprise {
    static let vide = Entreprise(jour: "", mois: [], cumul: [], moisAvant: 0, douzeMoisAvant: 0, metiers: [], aFacturer: 0, aFacturerDevis: 0, potentiel: 0, potentielProjets: 0, aVenir: [])
    var moisEnCours: String { String(jour.prefix(7)) }
    var periodeAVenir: String {
        guard let a = aVenir.first, let b = aVenir.last else { return "" }
        return Ecrire.mois(a.mois) + " à " + Ecrire.mois(b.mois)
    }
    var signesDevis: String { Ecrire.pluriel(aFacturerDevis, "devis") + (aFacturerDevis > 1 ? " signés" : " signé") }
}


struct VueVisitesEtCA: View {
    let s: Site, e: Entreprise, date: Date
    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 8) {
                Colonne(titre: Ecrire.jour(s.jour, vuLe: date), v: Ecrire.compte(Double(s.aujourdhui)), note: s.aujourdhui > 1 ? "visites" : "visite")
                Colonne(titre: Ecrire.moisTitre(s.jour), v: Ecrire.compte(Double(s.mois)), note: "visites")
                Colonne(titre: Ecrire.moisTitre(e.jour), v: Ecrire.montant(e.facture), note: "CA facturé").privacySensitive()
            }
            .padding(.horizontal, 16).padding(.top, 15)
            Courbe(valeurs: s.visites, couleur: Teinte.visites)
        }
        .accessibilityElement(children: .combine)
    }
}

struct VueVisites: View {
    let s: Site, date: Date, famille: WidgetFamily
    var body: some View {
        let v = Ecrire.enLigne(Ecrire.compte(Double(s.aujourdhui)))
        switch famille {
        case .accessoryInline: Text(v + nb + (s.aujourdhui > 1 ? "visites" : "visite"))
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: -1) {
                    Text(v).font(Police.chiffre(20)).minimumScaleFactor(0.6).lineLimit(1).widgetAccentable()
                    Text("visites").font(Police.titre(9.5))
                }
                .padding(.horizontal, 5)
            }
        default:
            VStack(alignment: .leading, spacing: 0) {
                Libelle(Ecrire.jour(s.jour, vuLe: date) == "Aujourd’hui" ? "Visites du jour" : "Visites, " + Ecrire.jour(s.jour, vuLe: date).lowercased())
                GrandChiffre(Ecrire.compte(Double(s.aujourdhui)), 38).padding(.top, 7)
                Note(Ecrire.nombre(Double(s.hier)) + " la veille").padding(.top, 3)
                Barres(valeurs: s.visites.suffix(14).map { $0 }, couleur: Teinte.visites).padding(.top, 8)
            }
            .padding(16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .accessibilityElement(children: .combine)
        }
    }
}

struct VueCADuMois: View {
    let e: Entreprise
    var body: some View {
        let ecart = Ecrire.ecart(e.facture, e.moisAvant)
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Libelle("CA " + Ecrire.enMois(e.jour))
                GrandChiffre(Ecrire.montant(e.facture), 34).padding(.top, 7)
                HStack(spacing: 6) {
                    if let x = ecart { Ecart(texte: x); Note("en un an") } else { Note("facturé") }
                }
                .padding(.top, 6)
            }
            .padding(.horizontal, 16).padding(.top, 15)
            Courbe(valeurs: e.cumul, couleur: Teinte.ca, droite: 14, bas: 7)
        }
        .frame(maxWidth: .infinity, alignment: .leading).privacySensitive().accessibilityElement(children: .combine)
    }
}


struct VueSignatures: View {
    let e: Entreprise
    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 8) {
                Colonne(titre: "Signé, " + Ecrire.moisCourt(e.jour), v: Ecrire.montant(e.signe), note: Ecrire.pluriel(e.signatures, "devis"))
                Colonne(titre: "À facturer", v: Ecrire.montant(e.aFacturer), note: e.signesDevis)
                Colonne(titre: "Potentiel", v: Ecrire.montant(e.potentiel), note: Ecrire.pluriel(e.potentielProjets, "projet"))
            }
            .padding(.horizontal, 16).padding(.top, 15)
            Courbe(valeurs: e.mois.map(\.signe), couleur: Teinte.signe, plein: 0.2)
        }
        .privacySensitive().accessibilityElement(children: .combine)
    }
}

struct VueSigneDuMois: View {
    let e: Entreprise
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Libelle("Signé " + Ecrire.enMois(e.jour))
                GrandChiffre(Ecrire.montant(e.signe), 34).padding(.top, 7)
                (Text(Ecrire.enLigne(Ecrire.montant(e.potentiel))).font(Police.titre(12)).foregroundColor(Teinte.encre) + Text(" potentiel").font(Police.note(12)).foregroundColor(Teinte.texte2))
                    .lineLimit(1).padding(.top, 5)
            }
            .padding(.horizontal, 16).padding(.top, 15)
            Courbe(valeurs: e.mois.map(\.signe), couleur: Teinte.signe, droite: 14, bas: 7, plein: 0.2)
        }
        .frame(maxWidth: .infinity, alignment: .leading).privacySensitive().accessibilityElement(children: .combine)
    }
}

private struct Legende: View {
    let nom: String, force: Double
    var body: some View {
        HStack(spacing: 4) { Circle().fill(Teinte.ca.opacity(force)).frame(width: 7, height: 7); Note(nom, taille: 11) }
    }
}

struct VueAVenir: View {
    let e: Entreprise
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 0) {
                Libelle("CA prévu")
                GrandChiffre(Ecrire.montant(e.prevu), 28).padding(.top, 7)
                Note(e.periodeAVenir).padding(.top, 4)
                Spacer(minLength: 4)
                VStack(alignment: .leading, spacing: 4) {
                    Legende(nom: "Signé", force: MoisAVenir.forces[0]); Legende(nom: "Potentiel", force: MoisAVenir.forces[1])
                }
            }
            .frame(width: 94, alignment: .leading)
            MoisAVenir(e: e)
        }
        .padding(.horizontal, 16).padding(.top, 15).padding(.bottom, 13)
        .privacySensitive().accessibilityElement(children: .combine)
    }
}


struct VuePilotage: View {
    let s: Site, e: Entreprise, date: Date, page: Bool
    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 0) {
                    Libelle(Ecrire.jour(s.jour, vuLe: date) == "Aujourd’hui" ? "Visites du jour" : "Visites, " + Ecrire.jour(s.jour, vuLe: date).lowercased())
                    GrandChiffre(Ecrire.compte(Double(s.aujourdhui)), page ? 42 : 38).padding(.top, 7)
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 0) {
                    Libelle(Ecrire.moisTitre(s.jour))
                    GrandChiffre(Ecrire.compte(Double(s.mois)), 20).padding(.top, 6)
                }
            }
            .padding(.horizontal, 16).padding(.top, 15)
            Courbe(valeurs: s.visites, couleur: Teinte.visites, droite: 20, bas: 14).padding(.top, -6)
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    Tuile(titre: "CA", v: Ecrire.montant(e.facture), note: Ecrire.enMois(e.jour), point: Teinte.ca)
                    Tuile(titre: "Signé", v: Ecrire.montant(e.signe), note: Ecrire.enMois(e.jour), point: Teinte.signe)
                }
                HStack(spacing: 8) {
                    Tuile(titre: "À facturer", v: Ecrire.montant(e.aFacturer), note: e.signesDevis, point: Teinte.ca)
                    Tuile(titre: "Potentiel", v: Ecrire.montant(e.potentiel), note: Ecrire.pluriel(e.potentielProjets, "projet"), point: Teinte.signe)
                }
            }
            .padding(.horizontal, 14).padding(.bottom, page ? 0 : 14).privacySensitive()
            if page {
                VStack(spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Libelle("CA prévu, " + e.periodeAVenir)
                        Spacer(minLength: 8)
                        GrandChiffre(Ecrire.montant(e.prevu), 20)
                    }
                    MoisAVenir(e: e).frame(height: 106)
                    HStack {
                        Legende(nom: "Facturé", force: 1); Spacer(minLength: 4)
                        Legende(nom: "Signé", force: MoisAVenir.forces[0]); Spacer(minLength: 4)
                        Legende(nom: "Potentiel", force: MoisAVenir.forces[1]); Spacer(minLength: 4)
                        Legende(nom: "Devis à faire", force: MoisAVenir.forces[2])
                    }
                }
                .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 14).privacySensitive()
            }
        }
        .accessibilityElement(children: .combine)
    }
}


struct VueSiteEtFacture: View {
    let s: Site, e: Entreprise
    private struct Ligne: Identifiable {
        let id: String, v: [Double?], jours: [Double], couleur: Color, euros: Bool
    }
    private var lignes: [Ligne] {
        [Ligne(id: "Vues Google", v: s.vuesParMois, jours: s.vuesParJour, couleur: Teinte.google, euros: false),
         Ligne(id: "Visites", v: s.visitesParMois, jours: s.visitesParJour, couleur: Teinte.visites, euros: false),
         Ligne(id: "Demandes", v: s.demandesParMois, jours: s.demandesParJour, couleur: Teinte.demandes, euros: false),
         Ligne(id: "Signé", v: e.mois.map(\.signe), jours: e.signeParJour, couleur: Teinte.signe, euros: true),
         Ligne(id: "Facturé", v: e.mois.map(\.facture), jours: e.factureParJour, couleur: Teinte.ca, euros: true)]
    }
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(Ecrire.moisTitre(e.jour)).font(Police.chiffre(18)).kerning(-0.5).foregroundStyle(Teinte.encre)
                Spacer()
                if e.jour.suffix(2) != "01" { Libelle("sur " + Ecrire.mois(Jour.mois(e.jour, -1)) + ", à date") }
            }
            .frame(height: 26)
            ForEach(lignes) { l in
                let v: Double = (l.v.last ?? 0) ?? 0
                if l.id != lignes[0].id { Rectangle().fill(Teinte.filet).frame(height: 1) }
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Libelle(l.id, taille: 12)
                        GrandChiffre(l.euros ? Ecrire.montant(v) : (Ecrire.nombre(v), ""), 20)
                    }
                    .frame(width: 100, alignment: .leading)
                    Barres(valeurs: l.v, couleur: l.couleur, vide: 0.28).padding(.vertical, 11)
                    Group { if let x = Ecrire.ecartDuMois(l.jours, e.jour, retard: l.id == "Vues Google") { Ecart(texte: x) } }.frame(width: 58, alignment: .trailing)
                }
                .frame(maxHeight: .infinity)
            }
        }
        .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 8)
        .privacySensitive().accessibilityElement(children: .combine)
    }
}

struct VueCAEtGoogle: View {
    let s: Site, e: Entreprise
    var body: some View {
        HStack(spacing: 0) {
            moitie("CA, 12 mois", Ecrire.montant(e.douzeMois), Teinte.ca, e.mois.map(\.facture)) {
                if let x = Ecrire.ecart(e.douzeMois, e.douzeMoisAvant) { HStack(spacing: 6) { Ecart(texte: x); Note("en un an") } } else { Note("facturé") }
            }
            .privacySensitive()
            Rectangle().fill(Teinte.filet).frame(width: 1).padding(.vertical, 18)
            moitie("Google, 12 mois", Ecrire.compte(s.vues), Teinte.google, s.vuesParMois) { Note("vues, " + Ecrire.nombre(s.clics) + " clics") }
        }
        .accessibilityElement(children: .combine)
    }
    private func moitie<B: View>(_ t: String, _ v: (String, String), _ c: Color, _ serie: [Double], @ViewBuilder _ bas: () -> B) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Libelle(t, point: c)
                GrandChiffre(v, 29).padding(.top, 7)
                bas().frame(height: 22).padding(.top, 4)
            }
            .padding(.leading, 16).padding(.trailing, 8).padding(.top, 15)
            Courbe(valeurs: serie, couleur: c, droite: 16, bas: 7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct VueMetiers: View {
    let e: Entreprise
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 0) {
                    Libelle("CA, 12 mois")
                    GrandChiffre(Ecrire.montant(e.douzeMois), 29).padding(.top, 7)
                }
                Spacer(minLength: 8)
                if let x = Ecrire.ecart(e.douzeMois, e.douzeMoisAvant) { HStack(spacing: 6) { Ecart(texte: x); Note("en un an") } }
            }
            Spacer(minLength: 8)
            BarreDesMetiers(metiers: e.metiers).frame(height: 16)
            Spacer(minLength: 8)
            HStack(alignment: .top, spacing: 4) {
                ForEach(e.metiers, id: \.cle) { m in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(Ecrire.enLigne(Ecrire.montant(m.ht))).font(Police.chiffre(12.5)).kerning(-0.4).foregroundStyle(Teinte.encre).lineLimit(1).minimumScaleFactor(0.7)
                        HStack(spacing: 4) { Circle().fill(Teinte.metier(m.cle)).frame(width: 7, height: 7); Note(Ecrire.metiers[m.cle] ?? m.cle, taille: 10.5) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .padding(16).privacySensitive().accessibilityElement(children: .combine)
    }
}
