import SwiftUI
import WidgetKit


struct Barrettes: View {
    let barres: [Barrette]
    var body: some View {
        GeometryReader { g in
            let n = max(1, barres.count), ecart: CGFloat = n > 24 ? 0.7 : n > 14 ? 1 : 1.6
            let l = max(0.5, (g.size.width - ecart * CGFloat(n - 1)) / CGFloat(n))
            let haut = max(barres.compactMap(\.v).max() ?? 0, 0.0001)
            HStack(alignment: .bottom, spacing: ecart) {
                ForEach(0..<barres.count, id: \.self) { i in
                    let v = barres[i].v ?? 0
                    Rectangle().opacity(v > 0 ? (barres[i].pale ? 0.35 : 1) : 0.2)
                        .frame(width: l, height: v > 0 ? max(1.5, g.size.height * CGFloat(v / haut)) : 1)
                }
            }
            .frame(width: g.size.width, height: g.size.height, alignment: .bottom)
        }
        .accessibilityHidden(true)
    }
}

struct VueVerrou: View {
    let mesure: Mesure, periode: Periode, entree: Entree
    var body: some View {
        if entree.echec == .deconnecte { manque("Ouvrez Team ROY pour vous connecter.") }
        else if let b = Bloc(mesure, periode, entree.chiffres, vuLe: entree.date) {
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(b.titre).font(Police.titre(12)).lineLimit(1).minimumScaleFactor(0.8).widgetAccentable()
                    Text(b.chiffre).font(Police.chiffre(20)).lineLimit(1).minimumScaleFactor(0.7)
                    Text(b.note).font(Police.note(11)).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
                }
                .layoutPriority(1)
                if !b.barres.isEmpty { Barrettes(barres: b.barres).frame(maxWidth: 62).frame(height: 34) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .privacySensitive(mesure.prive).accessibilityElement(children: .combine)
        } else { manque(entree.echec?.phrase ?? "Pas encore de chiffres.") }
    }
    private func manque(_ phrase: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(mesure.nom).font(Police.titre(12)).widgetAccentable()
            Text(phrase).font(Police.note(11)).foregroundStyle(.secondary).lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
