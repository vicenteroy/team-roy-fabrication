import UIKit
import WebKit


final class Garde: NSObject, WKUIDelegate, WKNavigationDelegate, WKDownloadDelegate {
    private weak var coquille: Coquille?
    private var arrivees: [ObjectIdentifier: URL] = [:]
    init(_ c: Coquille) { coquille = c }

    @objc(webView:createWebViewWithConfiguration:forNavigationAction:windowFeatures:)
    func webView(_ w: WKWebView, createWebViewWith c: WKWebViewConfiguration, for a: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard let coquille else { return nil }
        if let u = a.request.url, !Adresse.fabriquee(u), !Adresse.maison(u) { coquille.dehors(u); return nil }
        let f = Fenetre(c, garde: self, coquille: coquille)
        coquille.fenetre = f
        let n = UINavigationController(rootViewController: f)
        n.modalPresentationStyle = .fullScreen
        coquille.presenter(n)
        return f.page
    }
    @objc(webViewDidClose:)
    func webViewDidClose(_ w: WKWebView) { fenetre(w)?.fermer() }
    private func fenetre(_ w: WKWebView) -> Fenetre? { coquille?.fenetre?.page === w ? coquille?.fenetre : nil }

    @objc(webView:runJavaScriptAlertPanelWithMessage:initiatedByFrame:completionHandler:)
    func webView(_ w: WKWebView, runJavaScriptAlertPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler fin: @escaping @MainActor () -> Void) {
        poser(m, [("OK", .default, { _ in fin() })], sinon: fin)
    }
    @objc(webView:runJavaScriptConfirmPanelWithMessage:initiatedByFrame:completionHandler:)
    func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler fin: @escaping @MainActor (Bool) -> Void) {
        poser(m, [("Annuler", .cancel, { _ in fin(false) }), ("OK", .default, { _ in fin(true) })], sinon: { fin(false) })
    }
    @objc(webView:runJavaScriptTextInputPanelWithPrompt:defaultText:initiatedByFrame:completionHandler:)
    func webView(_ w: WKWebView, runJavaScriptTextInputPanelWithPrompt m: String, defaultText t: String?, initiatedByFrame f: WKFrameInfo, completionHandler fin: @escaping @MainActor (String?) -> Void) {
        poser(m, [("Annuler", .cancel, { _ in fin(nil) }), ("OK", .default, { fin($0) })], champ: t ?? "", sinon: { fin(nil) })
    }
    private func poser(_ m: String, _ choix: [(String, UIAlertAction.Style, (String?) -> Void)], champ: String? = nil, sinon: () -> Void) {
        guard let coquille, coquille.viewIfLoaded?.window != nil else { sinon(); return }
        let a = UIAlertController(title: nil, message: m, preferredStyle: .alert)
        if let c = champ { a.addTextField { $0.text = c } }
        for (nom, style, faire) in choix { a.addAction(UIAlertAction(title: nom, style: style) { [weak a] _ in faire(a?.textFields?.first?.text) }) }
        coquille.presenter(a)
    }
    func dire(_ m: String) { poser(m, [("OK", .default, { _ in })], sinon: {}) }

    @objc(webView:decidePolicyForNavigationAction:decisionHandler:)
    func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler fin: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
        guard let coquille, let u = a.request.url, !Adresse.fabriquee(u) else { fin(.allow); return }
        if a.shouldPerformDownload { fin(.download); return }
        if !Adresse.web(u) { fin(.cancel); coquille.dehors(u); return }
        guard a.targetFrame?.isMainFrame == true else { fin(.allow); return }
        if w === coquille.page ? u.host == Adresse.hote : Adresse.maison(u) { fin(.allow); return }
        fin(.cancel)
        fenetre(w)?.fermerSiVide()
        coquille.dehors(u)
    }
    @objc(webView:decidePolicyForNavigationResponse:decisionHandler:)
    func webView(_ w: WKWebView, decidePolicyFor r: WKNavigationResponse, decisionHandler fin: @escaping @MainActor (WKNavigationResponsePolicy) -> Void) {
        let piece = ((r.response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Content-Disposition") ?? "").lowercased().hasPrefix("attachment")
        if r.isForMainFrame { fenetre(w)?.sorte = r.response.mimeType ?? "" }
        fin(r.canShowMIMEType && !piece ? .allow : .download)
    }
    @objc(webView:didFinishNavigation:)
    func webView(_ w: WKWebView, didFinish n: WKNavigation!) { if w === coquille?.page { coquille?.pageChargee() } else { fenetre(w)?.nommer() } }
    @objc(webView:didFailProvisionalNavigation:withError:)
    func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: Error) {
        if w === coquille?.page, (e as NSError).domain == NSURLErrorDomain, (e as NSError).code != NSURLErrorCancelled { coquille?.pageAbsente() }
    }
    @objc(webViewWebContentProcessDidTerminate:)
    func webViewWebContentProcessDidTerminate(_ w: WKWebView) { if w === coquille?.page { coquille?.pageTombee() } else { fenetre(w)?.fermer() } }

    @objc(webView:navigationAction:didBecomeDownload:)
    func webView(_ w: WKWebView, navigationAction a: WKNavigationAction, didBecome d: WKDownload) { d.delegate = self }
    @objc(webView:navigationResponse:didBecomeDownload:)
    func webView(_ w: WKWebView, navigationResponse r: WKNavigationResponse, didBecome d: WKDownload) { d.delegate = self; fenetre(w)?.fermerSiVide() }
    @objc(download:decideDestinationUsingResponse:suggestedFilename:completionHandler:)
    func download(_ d: WKDownload, decideDestinationUsing r: URLResponse, suggestedFilename nom: String, completionHandler fin: @escaping @MainActor (URL?) -> Void) {
        let u = Fichier.place(nom)
        arrivees[ObjectIdentifier(d)] = u
        fin(u)
    }
    @objc(downloadDidFinish:)
    func downloadDidFinish(_ d: WKDownload) {
        guard let u = arrivees.removeValue(forKey: ObjectIdentifier(d)), let c = coquille else { return }
        c.presenter(Fichier.apercu(u, sur: c.view))
    }
    @objc(download:didFailWithError:resumeData:)
    func download(_ d: WKDownload, didFailWithError e: Error, resumeData: Data?) {
        arrivees[ObjectIdentifier(d)] = nil
        dire("Le téléchargement n’a pas abouti.")
    }
}
