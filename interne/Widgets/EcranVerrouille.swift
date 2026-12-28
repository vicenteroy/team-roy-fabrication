import SwiftUI
import WidgetKit
import AppIntents


enum PeriodeDuJour: String, AppEnum {
    case jour, semaine, mois, annee
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Période"
    static let caseDisplayRepresentations: [PeriodeDuJour: DisplayRepresentation] = [.jour: "Aujourd’hui", .semaine: "7 jours", .mois: "Ce mois", .annee: "12 mois"]
}
enum PeriodeLongue: String, AppEnum {
    case semaine, mois, annee
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Période"
    static let caseDisplayRepresentations: [PeriodeLongue: DisplayRepresentation] = [.semaine: "7 jours", .mois: "Ce mois", .annee: "12 mois"]
}

protocol Reglage { var choix: Periode { get } }

struct ReglageVisites: WidgetConfigurationIntent, Reglage {
    static let title: LocalizedStringResource = "Visites"
    @Parameter(title: "Période", default: .jour) var periode: PeriodeDuJour
    init() {}
    var choix: Periode { Periode(rawValue: periode.rawValue) ?? .jour }
}
struct ReglageDemandes: WidgetConfigurationIntent, Reglage {
    static let title: LocalizedStringResource = "Demandes"
    @Parameter(title: "Période", default: .semaine) var periode: PeriodeDuJour
    init() {}
    var choix: Periode { Periode(rawValue: periode.rawValue) ?? .semaine }
}
struct ReglageLong: WidgetConfigurationIntent, Reglage {
    static let title: LocalizedStringResource = "Période"
    @Parameter(title: "Période", default: .mois) var periode: PeriodeLongue
    init() {}
    var choix: Periode { Periode(rawValue: periode.rawValue) ?? .mois }
}

struct EntreeVerrou: TimelineEntry { let date: Date; let entree: Entree; let periode: Periode }

struct FournisseurVerrou<R: WidgetConfigurationIntent & Reglage>: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> EntreeVerrou { EntreeVerrou(date: Date(), entree: .exemple, periode: .mois) }
    func snapshot(for r: R, in context: Context) async -> EntreeVerrou {
        if context.isPreview { return EntreeVerrou(date: Date(), entree: .exemple, periode: r.choix) }
        return EntreeVerrou(date: Date(), entree: Entree(await Lecteur.partage.lire(), date: Date()), periode: r.choix)
    }
    func timeline(for r: R, in context: Context) async -> Timeline<EntreeVerrou> {
        let (entrees, suite) = Fournisseur.suite(await Lecteur.partage.lire())
        return Timeline(entries: entrees.map { EntreeVerrou(date: $0.date, entree: $0, periode: r.choix) }, policy: .after(suite))
    }
}

private func verrou<R: WidgetConfigurationIntent & Reglage>(_ m: Mesure, _ r: R.Type) -> some WidgetConfiguration {
    AppIntentConfiguration(kind: "interne.verrou." + m.rawValue, intent: r, provider: FournisseurVerrou<R>()) { e in
        VueVerrou(mesure: m, periode: e.periode, entree: e.entree).containerBackground(for: .widget) { Color.clear }
    }
    .configurationDisplayName(m.nom).description(m.precision).supportedFamilies([.accessoryRectangular]).contentMarginsDisabled()
}

struct VVisites: Widget { var body: some WidgetConfiguration { verrou(.visites, ReglageVisites.self) } }
struct VDemandes: Widget { var body: some WidgetConfiguration { verrou(.demandes, ReglageDemandes.self) } }
struct VGoogle: Widget { var body: some WidgetConfiguration { verrou(.google, ReglageLong.self) } }
struct VFacture: Widget { var body: some WidgetConfiguration { verrou(.facture, ReglageLong.self) } }
struct VSigne: Widget { var body: some WidgetConfiguration { verrou(.signe, ReglageLong.self) } }
struct VAFacturer: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "interne.verrou.aFacturer", provider: Fournisseur()) { e in
            VueVerrou(mesure: .aFacturer, periode: .mois, entree: e).containerBackground(for: .widget) { Color.clear }
        }
        .configurationDisplayName(Mesure.aFacturer.nom).description(Mesure.aFacturer.precision).supportedFamilies([.accessoryRectangular]).contentMarginsDisabled()
    }
}

struct WidgetsVerrou: WidgetBundle {
    var body: some Widget { VVisites(); VDemandes(); VGoogle(); VFacture(); VSigne(); VAFacturer() }
}
