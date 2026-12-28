import SwiftUI
import WidgetKit


struct Fournisseur: TimelineProvider {
    func placeholder(in context: Context) -> Entree { .exemple }

    func getSnapshot(in context: Context, completion: @escaping (Entree) -> Void) {
        if context.isPreview { completion(.exemple); return }
        Task { completion(Entree(await Lecteur.partage.lire(), date: Date())) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entree>) -> Void) {
        Task {
            let (entrees, suite) = Self.suite(await Lecteur.partage.lire())
            completion(Timeline(entries: entrees, policy: .after(suite)))
        }
    }

    static func suite(_ e: Etat) -> ([Entree], Date) {
        let t = Date(), h = Jour.calendrier.component(.hour, from: t)
        let suite = t.addingTimeInterval(e.echec == nil ? (h >= 22 || h < 6 ? 7200 : 1800) : 900)
        var entrees = [Entree(e, date: t)]
        if let minuit = Jour.calendrier.nextDate(after: t, matching: DateComponents(hour: 0, minute: 0, second: 5), matchingPolicy: .nextTime), minuit < suite.addingTimeInterval(7200) {
            entrees.append(Entree(e, date: minuit))
        }
        return (entrees, suite)
    }
}

extension Entree {
    init(_ e: Etat, date: Date) { self.init(date: date, chiffres: e.chiffres, luLe: e.luLe, echec: e.echec) }
}

private struct Habillage: View {
    @Environment(\.widgetFamily) private var famille
    let genre: Genre, entree: Entree
    var body: some View {
        VueDuWidget(genre: genre, entree: entree, famille: famille)
            .containerBackground(for: .widget) { if famille.verrouille { Color.clear } else { FondDuWidget(halo: genre.halo) } }
    }
}

private func reglage(_ g: Genre) -> some WidgetConfiguration {
    StaticConfiguration(kind: "interne." + g.rawValue, provider: Fournisseur()) { Habillage(genre: g, entree: $0) }
        .configurationDisplayName(g.nom).description(g.precision).supportedFamilies(g.familles).contentMarginsDisabled()
}

struct WVisitesEtCA: Widget { var body: some WidgetConfiguration { reglage(.visitesEtCA) } }
struct WSignatures: Widget { var body: some WidgetConfiguration { reglage(.signatures) } }
struct WAVenir: Widget { var body: some WidgetConfiguration { reglage(.aVenir) } }
struct WPilotage: Widget { var body: some WidgetConfiguration { reglage(.pilotage) } }
struct WSiteEtFacture: Widget { var body: some WidgetConfiguration { reglage(.siteEtFacture) } }
struct WCAEtGoogle: Widget { var body: some WidgetConfiguration { reglage(.caEtGoogle) } }
struct WMetiers: Widget { var body: some WidgetConfiguration { reglage(.metiers) } }
struct WVisites: Widget { var body: some WidgetConfiguration { reglage(.visites) } }
struct WCADuMois: Widget { var body: some WidgetConfiguration { reglage(.caDuMois) } }

struct WidgetsAccueil: WidgetBundle {
    var body: some Widget {
        WVisitesEtCA(); WSignatures(); WAVenir(); WPilotage(); WSiteEtFacture(); WCAEtGoogle(); WMetiers(); WVisites(); WCADuMois()
    }
}

@main struct WidgetsInternes: WidgetBundle {
    init() { Police.enregistrer() }
    var body: some Widget { WidgetsAccueil().body; WidgetsVerrou().body }
}
