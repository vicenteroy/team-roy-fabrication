import UIKit
import WebKit
import SafariServices


enum Adresse {
    static let hote = "app.roy-habitat.fr"
    static func accueil(_ lien: String = "") -> URL { URL(string: "https://\(hote)/" + (lien.isEmpty ? "" : "#" + lien))! }
    static func maison(_ u: URL) -> Bool { let h = u.host ?? ""; return u.scheme == "https" && (h == "roy-habitat.fr" || h.hasSuffix(".roy-habitat.fr")) }
    static func web(_ u: URL) -> Bool { u.scheme == "https" || u.scheme == "http" }
    static func fabriquee(_ u: URL?) -> Bool { guard let s = u?.scheme else { return true }; return ["about", "blob", "data", "javascript"].contains(s) }
}

final class Coquille: UIViewController {
    private(set) static weak var ouverte: Coquille?
    private static var enAttente = ""

    private(set) var page: WKWebView!
    weak var fenetre: Fenetre?
    private lazy var garde = Garde(self)
    private lazy var horsLigne = HorsLigne { [weak self] in self?.charger() }
    private var chargee = false
    var sombre = false { didSet { if sombre != oldValue { setNeedsStatusBarAppearanceUpdate() } } }
    override var preferredStatusBarStyle: UIStatusBarStyle { sombre ? .lightContent : .darkContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        Self.ouverte = self
        view.backgroundColor = .systemBackground
        let c = WKWebViewConfiguration()
        c.limitsNavigationsToAppBoundDomains = true
        c.allowsInlineMediaPlayback = true
        c.preferences.javaScriptCanOpenWindowsAutomatically = true
        c.applicationNameForUserAgent = "Version/\(UIDevice.current.systemVersion) Mobile/15E148 Safari/604.1 TeamROY"
        c.userContentController.addUserScript(WKUserScript(source: Pont.script, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        c.userContentController.addScriptMessageHandler(Oreille(self), contentWorld: .page, name: "roy")
        page = WKWebView(frame: view.bounds, configuration: c)
        page.uiDelegate = garde; page.navigationDelegate = garde
        page.allowsBackForwardNavigationGestures = true
        page.scrollView.contentInsetAdjustmentBehavior = .never
        page.isOpaque = false; page.backgroundColor = .systemBackground
        poser(page)
        charger()
    }
    private func poser(_ v: UIView) {
        v.frame = view.bounds; v.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(v)
    }
    private func charger() {
        horsLigne.removeFromSuperview()
        page.load(URLRequest(url: Adresse.accueil(Self.enAttente)))
        Self.enAttente = ""
    }

    func pageChargee() { chargee = true; horsLigne.removeFromSuperview() }
    func pageAbsente() { if !chargee { poser(horsLigne) } }
    func pageTombee() { chargee = false; charger() }

    static func ouvrir(_ lien: String) {
        guard lien.range(of: "^[A-Za-z0-9-]{1,120}$", options: .regularExpression) != nil else { return }
        guard let c = ouverte, c.chargee else { enAttente = lien; ouverte?.charger(); return }
        c.dismiss(animated: false)
        c.page.evaluateJavaScript("location.hash = '#\(lien)'")
    }

    var devant: UIViewController {
        var v: UIViewController = self
        while let p = v.presentedViewController, !p.isBeingDismissed { v = p }
        return v
    }
    func dehors(_ u: URL) {
        guard Adresse.web(u) else { UIApplication.shared.open(u); return }
        UIApplication.shared.open(u, options: [.universalLinksOnly: true]) { [weak self] ouvert in
            if !ouvert { self?.presenter(SFSafariViewController(url: u)) }
        }
    }
    func presenter(_ v: UIViewController, essais: Int = 20) {
        let d = devant
        if essais > 0, d.isBeingPresented || d.presentedViewController?.isBeingDismissed == true {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in self?.presenter(v, essais: essais - 1) }
            return
        }
        d.present(v, animated: true)
    }
    func imprimer(_ w: WKWebView) {
        let i = UIPrintInfo.printInfo(), p = UIPrintInteractionController.shared
        i.outputType = .general
        i.jobName = (w.title ?? "").isEmpty ? "ROY HABITAT" : w.title!
        p.printInfo = i
        p.printFormatter = w.viewPrintFormatter()
        p.present(animated: true, completionHandler: nil)
    }
    func montrer(_ contenu: String, nom: String) {
        guard let v = contenu.firstIndex(of: ","), let d = Data(base64Encoded: String(contenu[contenu.index(after: v)...])), let f = Fichier.poser(d, nom: nom) else {
            garde.dire("Le fichier n’a pas pu être préparé."); return
        }
        presenter(Fichier.apercu(f, sur: view))
    }
}

final class HorsLigne: UIView {
    private let refaire: () -> Void
    init(_ refaire: @escaping () -> Void) {
        self.refaire = refaire
        super.init(frame: .zero)
        backgroundColor = .systemBackground
        let t = UILabel(), b = UIButton(type: .system), p = UIStackView(arrangedSubviews: [t, b])
        t.text = "Pas de réseau"; t.font = UIFont(name: "Manrope-Bold", size: 20); t.textAlignment = .center
        b.setTitle("Réessayer", for: .normal); b.titleLabel?.font = UIFont(name: "Manrope-Bold", size: 17)
        b.addAction(UIAction { [weak self] _ in self?.refaire() }, for: .touchUpInside)
        p.axis = .vertical; p.spacing = 14; p.translatesAutoresizingMaskIntoConstraints = false
        addSubview(p)
        NSLayoutConstraint.activate([p.centerXAnchor.constraint(equalTo: centerXAnchor), p.centerYAnchor.constraint(equalTo: centerYAnchor)])
    }
    required init?(coder: NSCoder) { nil }
}
