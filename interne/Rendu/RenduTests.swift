import XCTest
import SwiftUI
import WidgetKit


@MainActor final class RenduTests: XCTestCase {
    static let dossier: URL = {
        let d = ProcessInfo.processInfo.environment["RENDU_DIR"].map { URL(fileURLWithPath: $0) } ?? FileManager.default.temporaryDirectory.appendingPathComponent("rendu")
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }()
    static func taille(_ f: WidgetFamily, duo: Bool) -> CGSize {
        switch f {
        case .systemSmall: return CGSize(width: 158, height: 158)
        case .systemMedium: return CGSize(width: duo ? 334 : 338, height: 158)
        case .systemLarge: return CGSize(width: duo ? 334 : 338, height: 354)
        case .accessoryCircular: return CGSize(width: 72, height: 72)
        case .accessoryRectangular: return CGSize(width: 160, height: 72)
        case .accessoryInline: return CGSize(width: 240, height: 22)
        default: return CGSize(width: duo ? 334 : 338, height: 550)
        }
    }
    func image(_ g: Genre, _ e: Entree, _ f: WidgetFamily, sombre: Bool, duo: Bool = true) -> UIImage? {
        let t = Self.taille(f, duo: duo)
        let v = VueDuWidget(genre: g, entree: e, famille: f).frame(width: t.width, height: t.height)
            .background { if f.verrouille { Color.black } else { FondDuWidget(halo: g.halo) } }
            .clipShape(RoundedRectangle(cornerRadius: f.verrouille ? 8 : 26, style: .continuous))
            .foregroundStyle(f.verrouille ? Color.white : Color.primary)
            .environment(\.colorScheme, sombre || f.verrouille ? .dark : .light)
        let r = ImageRenderer(content: v); r.scale = 3
        return r.uiImage
    }
    func verrou(_ m: Mesure, _ p: Periode, _ e: Entree) -> UIImage? {
        let t = Self.taille(.accessoryRectangular, duo: true)
        let r = ImageRenderer(content: VueVerrou(mesure: m, periode: p, entree: e).frame(width: t.width, height: t.height)
            .background { Color.black }.foregroundStyle(Color.white).environment(\.colorScheme, .dark))
        r.scale = 3
        return r.uiImage
    }
    func testWidgets() throws {
        Police.enregistrer(depuis: Bundle(for: RenduTests.self))
        XCTAssertNotNil(UIFont(name: "Sora-ExtraBold", size: 12), "Sora n'est pas chargée")
        XCTAssertNotNil(UIFont(name: "Manrope-Bold", size: 12), "Manrope n'est pas chargée")
        var n = 0
        for g in Genre.allCases { for f in g.familles {
            var vues: [Data] = []
            for sombre in [false, true] {
                let i = try XCTUnwrap(image(g, .exemple, f, sombre: sombre)?.pngData(), "\(g) \(f)")
                XCTAssertGreaterThan(i.count, 1500, "\(g) \(f) : image vide")
                try i.write(to: Self.dossier.appendingPathComponent("\(g.rawValue)-\(f)-\(sombre ? "sombre" : "clair").png")); vues.append(i); n += 1
            }
            if !f.verrouille { XCTAssertNotEqual(vues[0], vues[1], "\(g) \(f) : le mode sombre ne change rien") }
        } }
        for (nom, e) in [("deconnecte", Entree(date: Date(), echec: .deconnecte)), ("sans-reseau", Entree(date: Date(), echec: .reseau)),
                         ("ancien", Entree(date: Date(), chiffres: Entree.exemple.chiffres, luLe: Date().addingTimeInterval(-5 * 3600), echec: .reseau))] {
            for f in [WidgetFamily.systemSmall, .systemMedium] {
                let i = try XCTUnwrap(image(f == .systemSmall ? .visites : .visitesEtCA, e, f, sombre: false)?.pngData())
                try i.write(to: Self.dossier.appendingPathComponent("etat-\(nom)-\(f).png")); n += 1
            }
        }
        for m in Mesure.allCases { for p in m.periodes {
            let i = try XCTUnwrap(verrou(m, p, .exemple)?.pngData(), "\(m) \(p)")
            XCTAssertGreaterThan(i.count, 1500, "\(m) \(p) : image vide")
            try i.write(to: Self.dossier.appendingPathComponent("verrou-\(m.rawValue)-\(p.rawValue).png")); n += 1
        } }
        try XCTUnwrap(verrou(.visites, .jour, Entree(date: Date(), echec: .deconnecte))?.pngData()).write(to: Self.dossier.appendingPathComponent("verrou-deconnecte.png")); n += 1
        print("RENDU \(n) images")
    }
}
