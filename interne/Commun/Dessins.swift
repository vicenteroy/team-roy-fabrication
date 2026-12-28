import SwiftUI
import WidgetKit


struct TraceLisse: Shape {
    let valeurs: [Double]
    let haut: Double
    var gauche: CGFloat = 0, droite: CGFloat = 0, sommet: CGFloat = 9, bas: CGFloat = 0
    var fermee = false

    func points(_ r: CGRect) -> [CGPoint] {
        let n = valeurs.count
        guard n > 0 else { return [] }
        let l = r.width - gauche - droite, h = r.height - sommet - bas
        let plafond: Double = max(haut, 0.0001)
        var p: [CGPoint] = []
        for i in 0..<n {
            let avance: CGFloat = n > 1 ? CGFloat(i) / CGFloat(n - 1) : 1
            let part: Double = min(1, max(0, valeurs[i] / plafond))
            p.append(CGPoint(x: r.minX + gauche + l * avance, y: r.minY + sommet + h * CGFloat(1 - part)))
        }
        return p
    }
    func path(in r: CGRect) -> Path {
        let p = points(r)
        var t = Path()
        guard let d = p.first, let f = p.last else { return t }
        if p.count == 1 { t.move(to: CGPoint(x: r.minX + gauche, y: d.y)); t.addLine(to: d) }
        else {
            let n = p.count
            var pente = [CGFloat](), m = [CGFloat](repeating: 0, count: n)
            for i in 0..<(n - 1) { pente.append((p[i + 1].y - p[i].y) / max(0.001, p[i + 1].x - p[i].x)) }
            m[0] = pente[0]; m[n - 1] = pente[n - 2]
            for i in 1..<max(1, n - 1) { let a = pente[i - 1], b = pente[i]; m[i] = a * b <= 0 ? 0 : 2 * a * b / (a + b) }
            t.move(to: d)
            for i in 0..<(n - 1) {
                let k = (p[i + 1].x - p[i].x) / 3
                t.addCurve(to: p[i + 1], control1: CGPoint(x: p[i].x + k, y: p[i].y + k * m[i]), control2: CGPoint(x: p[i + 1].x - k, y: p[i + 1].y - k * m[i + 1]))
            }
        }
        if fermee {
            t.addLine(to: CGPoint(x: f.x, y: r.maxY)); t.addLine(to: CGPoint(x: p.count == 1 ? r.minX + gauche : d.x, y: r.maxY)); t.closeSubpath()
        }
        return t
    }
}

struct Courbe: View {
    @Environment(\.widgetRenderingMode) private var rendu
    let valeurs: [Double]
    let couleur: Color
    var gauche: CGFloat = 0, droite: CGFloat = 18, bas: CGFloat = 8
    var plein: Double = 0.28
    var epaisseur: CGFloat = 2.6
    init(valeurs: [Double], couleur: Color, gauche: CGFloat = 0, droite: CGFloat = 18, bas: CGFloat = 8, plein: Double = 0.28, epaisseur: CGFloat = 2.6) {
        self.valeurs = valeurs; self.couleur = couleur; self.gauche = gauche; self.droite = droite; self.bas = bas; self.plein = plein; self.epaisseur = epaisseur
    }
    var body: some View {
        GeometryReader { g in
            let haut = max(valeurs.max() ?? 0, 0.0001), r = CGRect(origin: .zero, size: g.size)
            let trait = TraceLisse(valeurs: valeurs, haut: haut, gauche: gauche, droite: droite, bas: bas)
            var aire: TraceLisse { var a = trait; a.fermee = true; return a }
            ZStack(alignment: .topLeading) {
                aire.fill(LinearGradient(colors: [couleur.opacity(plein), couleur.opacity(0)], startPoint: .top, endPoint: .bottom))
                    .mask(alignment: .leading) {
                        LinearGradient(stops: [.init(color: .black, location: 0.55), .init(color: .clear, location: 1)], startPoint: .leading, endPoint: .trailing)
                            .frame(width: max(1, g.size.width - droite))
                    }
                trait.stroke(couleur, style: StrokeStyle(lineWidth: epaisseur, lineCap: .round, lineJoin: .round)).widgetAccentable()
                if let p = trait.points(r).last {
                    Circle().fill(couleur.opacity(0.2)).frame(width: 17, height: 17).position(p)
                    if rendu == .fullColor { Circle().fill(Teinte.fond).frame(width: 11, height: 11).position(p) }
                    Circle().fill(couleur).frame(width: 7.4, height: 7.4).position(p).widgetAccentable()
                }
            }
        }
        .accessibilityHidden(true)
    }
}

struct Barres: View {
    let valeurs: [Double?]
    let couleur: Color
    var vide: CGFloat = 0.3
    var body: some View {
        GeometryReader { g in
            let n = max(1, valeurs.count), pas = g.size.width / CGFloat(n), l = pas * (1 - vide)
            let haut = max(valeurs.compactMap { $0 }.max() ?? 0, 0.0001)
            ForEach(0..<n, id: \.self) { i in
                if i < valeurs.count, let v = valeurs[i] {
                    let h = max(2.5, g.size.height * CGFloat(max(0, v) / haut))
                    RoundedRectangle(cornerRadius: min(3.5, l / 2, h / 2), style: .continuous)
                        .fill(couleur.opacity(i == n - 1 ? 1 : 0.34)).frame(width: l, height: h)
                        .position(x: pas * (CGFloat(i) + 0.5), y: g.size.height - h / 2)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

struct MoisAVenir: View {
    static let forces: [Double] = [0.66, 0.42, 0.22]
    let e: Entreprise
    var passes = 6
    var body: some View {
        let avant = e.mois.suffix(passes).map { ($0.mois, [max(0, $0.facture)]) }
        let apres = e.aVenir.map { ($0.mois, [max(0, $0.signe), max(0, $0.potentiel), max(0, $0.autres)]) }
        let tous = avant + apres, n = max(1, tous.count)
        let haut = max(tous.map { $0.1.reduce(0, +) }.max() ?? 0, 0.0001)
        GeometryReader { g in
            let h = g.size.height - 14, pas = g.size.width / CGFloat(n), l = pas * 0.7
            ZStack(alignment: .topLeading) {
                ForEach(0..<tous.count, id: \.self) { i in
                    let parts = tous[i].1, futur = i >= avant.count
                    VStack(spacing: 1.6) {
                        Spacer(minLength: 0)
                        ForEach(Array(parts.indices.reversed()), id: \.self) { k in
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(Teinte.ca.opacity(futur ? Self.forces[min(k, 2)] : 1))
                                .frame(height: max(2, h * CGFloat(parts[k] / haut) - (k > 0 ? 1.6 : 0)))
                        }
                    }
                    .frame(width: l, height: h).position(x: pas * (CGFloat(i) + 0.5), y: h / 2)
                    Text(Ecrire.initiale(tous[i].0)).font(Police.titre(9.5)).foregroundStyle(futur ? Teinte.encre : Teinte.texte2)
                        .fixedSize().position(x: pas * (CGFloat(i) + 0.5), y: h + 9)
                }
                if !apres.isEmpty {
                    Path { p in p.move(to: CGPoint(x: pas * CGFloat(avant.count), y: 0)); p.addLine(to: CGPoint(x: pas * CGFloat(avant.count), y: h)) }
                        .stroke(Teinte.repere, style: StrokeStyle(lineWidth: 1.2, dash: [2, 3]))
                }
            }
        }
        .accessibilityHidden(true)
    }
}

struct BarreDesMetiers: View {
    let metiers: [Entreprise.Metier]
    var body: some View {
        GeometryReader { g in
            let vus = metiers.filter { $0.ht > 0 }, t = max(vus.reduce(0) { $0 + $1.ht }, 0.0001), l = g.size.width - 3 * CGFloat(max(0, vus.count - 1))
            HStack(spacing: 3) {
                ForEach(vus, id: \.cle) { m in
                    RoundedRectangle(cornerRadius: 5, style: .continuous).fill(Teinte.metier(m.cle)).frame(width: max(3, l * CGFloat(m.ht / t)))
                }
            }
        }
        .accessibilityHidden(true)
    }
}
