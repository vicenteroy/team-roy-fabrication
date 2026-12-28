import SwiftUI
import WidgetKit
import UIKit
import CoreText


extension Color {
    init(clair: UInt32, sombre: UInt32, alpha: (CGFloat, CGFloat) = (1, 1)) {
        func c(_ v: UInt32, _ a: CGFloat) -> UIColor { UIColor(red: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: a) }
        self.init(uiColor: UIColor { $0.userInterfaceStyle == .dark ? c(sombre, alpha.1) : c(clair, alpha.0) })
    }
}

enum Teinte {
    static let fond = Color(clair: 0xFFFFFF, sombre: 0x171411)
    static let encre = Color(clair: 0x1A1410, sombre: 0xF8F4EF)
    static let texte2 = Color(clair: 0x6B6157, sombre: 0xB9AFA5)
    static let filet = Color(clair: 0xEEEAE5, sombre: 0x2E2924)
    static let repere = Color(clair: 0xBDB3A8, sombre: 0x7C7168)
    static let tuile = Color(clair: 0x786046, sombre: 0xFFF0E1, alpha: (0.065, 0.06))
    static let ca = Color(clair: 0xE85D2F, sombre: 0xFF7A48)
    static let visites = Color(clair: 0x2F86C6, sombre: 0x4FA6E6)
    static let google = Color(clair: 0x47861C, sombre: 0x74B23A)
    static let demandes = Color(clair: 0xD9A51C, sombre: 0xEBB935)
    static let signe = Color(clair: 0x3B322B, sombre: 0xEDE3D8)
    static let hausse = Color(clair: 0x1F6C36, sombre: 0x8FDBA3)
    static let hausseFond = Color(clair: 0xE3F2E4, sombre: 0x1E3524)
    static let baisse = Color(clair: 0x5E544A, sombre: 0xCFC4B9)
    static let baisseFond = Color(clair: 0xF1ECE6, sombre: 0x2C2621)
    static func metier(_ m: String) -> Color {
        switch m {
        case "chauffage": return Color(clair: 0xE8602C, sombre: 0xFF7A48)
        case "climatisation": return Color(clair: 0x22609A, sombre: 0x3F84C9)
        case "electricite": return Color(clair: 0xE0AE27, sombre: 0xEBB935)
        case "plomberie": return Color(clair: 0x4A9AD8, sombre: 0x74BBF0)
        default: return Color(clair: 0x4F9A2A, sombre: 0x66AE3C)
        }
    }
    enum Halo { case ca, visites, google, encre
        var couleur: Color {
            switch self {
            case .ca: return Color(clair: 0xE85D2F, sombre: 0xFF7A48, alpha: (0.13, 0.19))
            case .visites: return Color(clair: 0x2F86C6, sombre: 0x4FA6E6, alpha: (0.13, 0.19))
            case .google: return Color(clair: 0x47861C, sombre: 0x74B23A, alpha: (0.12, 0.18))
            case .encre: return Color(clair: 0x8C7D6E, sombre: 0x8C7D6E, alpha: (0.12, 0.18))
            }
        }
        var vide: Color {
            switch self {
            case .ca: return Color(clair: 0xE85D2F, sombre: 0xFF7A48, alpha: (0, 0))
            case .visites: return Color(clair: 0x2F86C6, sombre: 0x4FA6E6, alpha: (0, 0))
            case .google: return Color(clair: 0x47861C, sombre: 0x74B23A, alpha: (0, 0))
            case .encre: return Color(clair: 0x8C7D6E, sombre: 0x8C7D6E, alpha: (0, 0))
            }
        }
    }
}

enum Police {
    static func enregistrer(depuis paquet: Bundle = .main) {
        for nom in ["Sora-ExtraBold", "Manrope-Bold", "Manrope-SemiBold"] {
            guard let url = paquet.url(forResource: nom, withExtension: "ttf") ?? paquet.url(forResource: nom, withExtension: "ttf", subdirectory: "Polices") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
    static func chiffre(_ t: CGFloat) -> Font { .custom("Sora-ExtraBold", fixedSize: t) }
    static func titre(_ t: CGFloat) -> Font { .custom("Manrope-Bold", fixedSize: t) }
    static func note(_ t: CGFloat) -> Font { .custom("Manrope-SemiBold", fixedSize: t) }
}

struct FondDuWidget: View {
    let halo: Teinte.Halo
    var body: some View {
        GeometryReader { g in
            ZStack {
                Teinte.fond
                RadialGradient(colors: [halo.couleur, halo.vide], center: .topTrailing, startRadius: 0, endRadius: g.size.width > 200 ? 230 : 130)
            }
        }
    }
}

struct GrandChiffre: View {
    let v: (String, String)
    var taille: CGFloat
    init(_ v: (String, String), _ taille: CGFloat) { self.v = v; self.taille = taille }
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: taille * 0.07) {
            Text(v.0).font(Police.chiffre(taille)).kerning(-taille * 0.045)
            if !v.1.isEmpty { Text(v.1).font(Police.chiffre(taille * 0.62)).kerning(-taille * 0.015) }
        }
        .foregroundStyle(Teinte.encre).lineLimit(1).minimumScaleFactor(0.7)
        .frame(height: taille * 1.02)
    }
}

struct Libelle: View {
    let texte: String
    var point: Color?
    var taille: CGFloat = 12.5
    init(_ texte: String, point: Color? = nil, taille: CGFloat = 12.5) { self.texte = texte; self.point = point; self.taille = taille }
    var body: some View {
        HStack(spacing: 6) {
            if let p = point { Circle().fill(p).frame(width: 8, height: 8) }
            Text(texte).font(Police.titre(taille)).foregroundStyle(Teinte.texte2).lineLimit(1).minimumScaleFactor(0.8)
        }
    }
}

struct Note: View {
    let texte: String
    var taille: CGFloat = 12
    init(_ texte: String, taille: CGFloat = 12) { self.texte = texte; self.taille = taille }
    var body: some View { Text(texte).font(Police.note(taille)).foregroundStyle(Teinte.texte2).lineLimit(1).minimumScaleFactor(0.8) }
}

struct Ecart: View {
    let texte: String
    var body: some View {
        let baisse = texte.hasPrefix("−")
        Text(texte).font(Police.titre(11.5)).foregroundStyle(baisse ? Teinte.baisse : Teinte.hausse)
            .padding(.horizontal, 7).padding(.vertical, 3.5)
            .background(baisse ? Teinte.baisseFond : Teinte.hausseFond, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .fixedSize()
    }
}

struct Colonne: View {
    let titre: String, v: (String, String), note: String
    var point: Color?
    var taille: CGFloat = 24
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Libelle(titre, point: point)
            GrandChiffre(v, taille).padding(.top, 6)
            Note(note).padding(.top, 3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct Tuile: View {
    let titre: String, v: (String, String), note: String, point: Color
    var body: some View {
        Colonne(titre: titre, v: v, note: note, point: point, taille: 23)
            .padding(.horizontal, 12).padding(.vertical, 10)
            .background(Teinte.tuile, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
    }
}
