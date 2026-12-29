import XCTest
import WebKit
import QuickLook
@testable import TeamROY


@MainActor final class CoquilleTests: XCTestCase {
    private var c: Coquille!

    override func setUp() async throws {
        for _ in 0..<120 {
            if let x = Coquille.ouverte, let p = x.page, (try? await p.evaluateJavaScript("!!document.getElementById('loginEmail') && !!window.RHFirebase")) as? Bool == true { c = x; break }
            try await Task.sleep(nanoseconds: 500_000_000)
        }
        XCTAssertNotNil(c, "la page ne s'est pas ouverte en une minute")
        c.dismiss(animated: false)
    }
    private func js(_ s: String) async throws -> Any? { try await c.page.callAsyncJavaScript(s, arguments: [:], in: nil, contentWorld: .page) }
    private func attendre(_ quoi: String, _ f: () -> Bool) async throws {
        for _ in 0..<60 { if f() { return }; try await Task.sleep(nanoseconds: 250_000_000) }
        let p = c.presentedViewController, f = c.fenetre
        image("echec-\(name.filter(\.isLetter))")
        XCTFail("\(quoi) — devant : \(p.map { String(describing: type(of: $0)) } ?? "rien") ; fenêtre : \(f == nil ? "aucune" : "sorte « \(f!.sorte) », titre « \(f!.navigationItem.title ?? "nil") », adresse \(f!.page.url?.absoluteString.prefix(40) ?? "nil"), page « \(f!.page.title ?? "nil") », charge \(f!.page.isLoading)")")
    }
    private func image(_ nom: String) {
        guard let d = ProcessInfo.processInfo.environment["RENDU_DIR"], let w = c.view.window else { return }
        let i = UIGraphicsImageRenderer(bounds: w.bounds).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) }
        try? i.pngData()?.write(to: URL(fileURLWithPath: d).appendingPathComponent("application-\(nom).png"))
    }

    func test1Page() async throws {
        let r = try await js("return [!!window.RHNatif, navigator.standalone === true, 'serviceWorker' in navigator, navigator.userAgent, innerWidth, innerHeight]") as? [Any]
        XCTAssertEqual(r?[0] as? Bool, true); XCTAssertEqual(r?[1] as? Bool, true); XCTAssertEqual(r?[2] as? Bool, true, "pas de service de fond : le domaine lié manque")
        XCTAssertTrue((r?[3] as? String ?? "").contains("Safari/604.1 TeamROY"))
        XCTAssertEqual((r?[4] as? NSNumber)?.doubleValue ?? 0, c.view.bounds.width, accuracy: 1); XCTAssertEqual((r?[5] as? NSNumber)?.doubleValue ?? 0, c.view.bounds.height, accuracy: 1, "la page ne va pas d'un bord à l'autre")
        try await Task.sleep(nanoseconds: 4_000_000_000)
        let h = try await js("const d = document.createElement('div'); d.style.cssText = 'position:fixed;height:env(safe-area-inset-top)'; document.body.appendChild(d); const h = d.getBoundingClientRect().height; d.remove(); return h") as? NSNumber
        XCTAssertEqual(h?.doubleValue ?? -1, c.view.safeAreaInsets.top, accuracy: 1, "la page ne connaît pas la zone d'état")
        image("connexion")
    }
    func test2PageGardee() async throws {
        let e = try await js("const r = await Promise.race([navigator.serviceWorker.ready, new Promise(f => setTimeout(f, 40000))]); return r && r.active ? r.active.scriptURL : ''") as? String
        XCTAssertEqual(e, "https://app.roy-habitat.fr/sw.js")
    }
    func test3Questions() async throws {
        c.page.evaluateJavaScript("setTimeout(() => { window.__q = confirm('Supprimer ?'); }, 50)", completionHandler: nil)
        try await attendre("la question ne s'affiche pas") { (self.c.presentedViewController as? UIAlertController)?.message == "Supprimer ?" }
        let a = try XCTUnwrap(c.presentedViewController as? UIAlertController)
        XCTAssertEqual(a.actions.map(\.title), ["Annuler", "OK"])
        typealias Geste = @convention(block) (UIAlertAction) -> Void
        let ok = a.actions[1], geste = unsafeBitCast(ok.value(forKey: "handler") as AnyObject, to: Geste.self)
        a.dismiss(animated: false); geste(ok)
        let q = try await js("return window.__q") as? Bool
        XCTAssertEqual(q, true, "« OK » n'est pas arrivé à la page")
    }
    func test4Fenetres() async throws {
        c.page.evaluateJavaScript("window.open(URL.createObjectURL(new Blob(['<title>Fiche</title><h1>Fiche</h1><button onclick=\"window.close()\">Fermer</button>'], { type: 'text/html' })), '_blank'); 0", completionHandler: nil)
        try await attendre("la fenêtre ne s'ouvre pas") { self.c.fenetre?.sorte == "text/html" && self.c.fenetre?.navigationItem.title == "Fiche" }
        image("fenetre")
        c.fenetre?.page.evaluateJavaScript("window.close()", completionHandler: nil)
        try await attendre("window.close() ne ferme pas la fenêtre") { self.c.presentedViewController == nil }
        let pdf = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 595, height: 842)).pdfData { $0.beginPage(); ("Essai" as NSString).draw(at: CGPoint(x: 60, y: 60)) }.base64EncodedString()
        c.page.evaluateJavaScript("{ const w = window.open('', '_blank'); w.document.title = 'Devis'; w.document.body.innerHTML = '<p>Préparation…</p>'; const b = Uint8Array.from(atob('\(pdf)'), x => x.charCodeAt(0)); setTimeout(() => { w.location.href = URL.createObjectURL(new Blob([b], { type: 'application/pdf' })); }, 400); } 0", completionHandler: nil)
        try await attendre("le PDF ne s'affiche pas") { self.c.fenetre?.sorte == "application/pdf" }
        try await Task.sleep(nanoseconds: 1_500_000_000)
        image("pdf")
        let u = try XCTUnwrap(c.fenetre?.page.url?.absoluteString)
        let lu = try await js("return await RHNatif.lire('\(u)')") as? String
        XCTAssertEqual(lu?.hasPrefix("data:application/pdf;base64,JVBER"), true, "le PDF ne se relit pas pour le partage")
        c.fenetre?.fermer()
        try await attendre("la fenêtre ne se ferme pas") { self.c.presentedViewController == nil }
    }
    func test5Fichiers() async throws {
        c.page.evaluateJavaScript("{ const a = document.createElement('a'), u = URL.createObjectURL(new Blob(['nom;ville'], { type: 'text/csv' })); a.href = u; a.download = 'clients.csv'; a.click(); URL.revokeObjectURL(u); } 0", completionHandler: nil)
        try await attendre("le fichier ne se montre pas") { self.c.presentedViewController is QLPreviewController || self.c.presentedViewController is UIActivityViewController }
        image("fichier")
        c.dismiss(animated: false)
    }
    func test7Mesures() async throws {
        var t = ""
        let q = "const d = document.createElement('div'); d.style.cssText = 'position:fixed;visibility:hidden;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)'; document.body.appendChild(d); const s = getComputedStyle(d), r = JSON.stringify({ l: innerWidth, h: innerHeight, ecran: [screen.width, screen.height], o: window.orientation, so: screen.orientation && screen.orientation.type, haut: s.paddingTop, droite: s.paddingRight, bas: s.paddingBottom, gauche: s.paddingLeft }); d.remove(); return r"
        for (n, o) in [("portrait", UIInterfaceOrientationMask.portrait), ("gauche", .landscapeLeft), ("droite", .landscapeRight), ("portrait2", .portrait)] {
            c.view.window?.windowScene?.requestGeometryUpdate(.iOS(interfaceOrientations: o)) { e in print("refus \(e)") }
            try await Task.sleep(nanoseconds: 4_000_000_000)
            let v = c.view!, w = v.window
            t += "\(n) · interface \(w?.windowScene?.interfaceOrientation.rawValue ?? 0) · vue \(v.bounds) · marges \(v.safeAreaInsets) · écran \(UIScreen.main.bounds) \n   page \((try? await js(q)) as? String ?? "rien")\n"
            image("tourne-\(n)")
        }
        if let d = ProcessInfo.processInfo.environment["RENDU_DIR"] { try? t.write(toFile: d + "/mesures.txt", atomically: true, encoding: .utf8) }
    }
    func test6Notification() async throws {
        Coquille.ouvrir("demande-1")
        try await Task.sleep(nanoseconds: 300_000_000)
        let l = try await js("return location.hash") as? String
        XCTAssertEqual(l, "#demande-1")
        Coquille.ouvrir("x'); alert(1); ('")
        let m = try await js("return location.hash") as? String
        XCTAssertEqual(m, "#demande-1", "un lien inattendu est passé")
    }
}
