import UIKit
import WebKit
import QuickLook

final class Fenetre: UIViewController {
    let page: WKWebView
    var sorte = "" { didSet { boutons() } }
    private weak var garde: Garde?
    private weak var coquille: Coquille?
    private var titre: NSKeyValueObservation?

    init(_ c: WKWebViewConfiguration, garde: Garde, coquille: Coquille) {
        page = WKWebView(frame: .zero, configuration: c)
        self.garde = garde; self.coquille = coquille
        super.init(nibName: nil, bundle: nil)
        page.uiDelegate = garde; page.navigationDelegate = garde
        titre = page.observe(\.title) { [weak self] p, _ in MainActor.assumeIsolated { self?.navigationItem.title = p.title } }
    }
    required init?(coder: NSCoder) { nil }
    override func loadView() { view = page }
    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Fermer", primaryAction: UIAction { [weak self] _ in self?.fermer() })
        boutons()
    }
    private func boutons() {
        let p = UIBarButtonItem(primaryAction: UIAction(title: "Imprimer", image: UIImage(systemName: "printer")) { [weak self] _ in self?.imprimer() })
        let q = UIBarButtonItem(primaryAction: UIAction(title: "Partager", image: UIImage(systemName: "square.and.arrow.up")) { [weak self] _ in self?.partager() })
        navigationItem.rightBarButtonItems = sorte.isEmpty || sorte == "text/html" ? [p] : [q, p]
    }
    func fermer(essais: Int = 20) {
        guard let n = navigationController else { return }
        if essais > 0, n.isBeingPresented || n.presentingViewController == nil {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in self?.fermer(essais: essais - 1) }
            return
        }
        n.presentingViewController?.dismiss(animated: true)
    }
    func fermerSiVide() { if sorte.isEmpty || Adresse.fabriquee(page.url) && page.url?.scheme != "blob" { fermer() } }
    private func imprimer() { coquille?.imprimer(page) }
    private func partager() {
        guard let u = page.url, let c = coquille else { return }
        if u.scheme != "blob" { page.startDownload(using: URLRequest(url: u)) { [weak self] d in d.delegate = self?.garde }; return }
        let nom = (page.title ?? "").isEmpty ? "Document" : page.title!, ext = sorte == "application/pdf" ? ".pdf" : ""
        c.page.callAsyncJavaScript("return await RHNatif.lire(u)", arguments: ["u": u.absoluteString], in: nil, in: .page) { r in
            c.montrer((try? r.get()) as? String ?? "", nom: nom.lowercased().hasSuffix(ext) ? nom : nom + ext)
        }
    }
}

enum Fichier {
    static func place(_ nom: String) -> URL {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        let n = nom.components(separatedBy: CharacterSet(charactersIn: "/\\:")).joined(separator: " ").trimmingCharacters(in: .whitespaces)
        return d.appendingPathComponent(n.isEmpty ? "document" : n)
    }
    static func poser(_ d: Data, nom: String) -> URL? {
        let u = place(nom)
        return (try? d.write(to: u)) == nil ? nil : u
    }
    @MainActor static func apercu(_ u: URL, sur v: UIView) -> UIViewController {
        if QLPreviewController.canPreview(u as NSURL) { return Apercu(u) }
        let a = UIActivityViewController(activityItems: [u], applicationActivities: nil)
        a.popoverPresentationController?.sourceView = v
        return a
    }
}

final class Apercu: QLPreviewController, QLPreviewControllerDataSource {
    private let fichier: URL
    init(_ u: URL) { fichier = u; super.init(nibName: nil, bundle: nil); dataSource = self }
    required init?(coder: NSCoder) { nil }
    func numberOfPreviewItems(in c: QLPreviewController) -> Int { 1 }
    func previewController(_ c: QLPreviewController, previewItemAt i: Int) -> QLPreviewItem { fichier as NSURL }
}
