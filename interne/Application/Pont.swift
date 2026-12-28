import UIKit
import WebKit
import WidgetKit
import UserNotifications


enum Pont {
    static let script = """
    (function () {
      'use strict';
      var h = window.webkit && webkit.messageHandlers && webkit.messageHandlers.roy;
      if (!h || window.RHNatif) return;
      var dire = function (quoi, x) { return h.postMessage(Object.assign({ quoi: quoi }, x || {})); };
      var gardes = new Map(), creer = URL.createObjectURL, jeter = URL.revokeObjectURL;
      URL.createObjectURL = function (o) { var u = creer.call(URL, o); if (o instanceof Blob) gardes.set(u, o); return u; };
      URL.revokeObjectURL = function (u) { setTimeout(function () { gardes.delete(u); }, 120000); return jeter.call(URL, u); };
      function lire(u) {
        if (/^data:/.test(u)) return Promise.resolve(u);
        var b = gardes.get(u);
        if (!b) return Promise.reject(new Error('fichier introuvable'));
        return new Promise(function (oui, non) { var f = new FileReader(); f.onload = function () { oui(f.result); }; f.onerror = function () { non(f.error); }; f.readAsDataURL(b); });
      }
      window.RHNatif = { version: 1, lire: lire, notifications: function (geste) { return dire('notifications', { geste: geste }); } };
      try { Object.defineProperty(navigator, 'standalone', { configurable: true, get: function () { return true; } }); } catch (e) {}
      navigator.setAppBadge = function (n) { return dire('pastille', { n: n === undefined ? 1 : Number(n) || 0 }); };
      navigator.clearAppBadge = function () { return dire('pastille', { n: 0 }); };
      window.print = function () { dire('imprimer'); };
      var ouvrir = window.open;
      window.open = function (u) {
        var w = ouvrir.apply(window, arguments);
        try { if (w && (!u || u === 'about:blank')) w.print = function () { dire('imprimer', { fenetre: true }); }; } catch (e) {}
        return w;
      };
      function telecharger(a) { var nom = a.getAttribute('download') || 'document'; lire(a.href).then(function (c) { return dire('fichier', { nom: nom, contenu: c }); }).catch(function () { dire('fichier', { nom: nom, contenu: '' }); }); }
      var fabrique = function (a) { return a && a.hasAttribute('download') && /^(blob|data):/.test(a.href); };
      var clic = HTMLAnchorElement.prototype.click;
      HTMLAnchorElement.prototype.click = function () { return fabrique(this) ? telecharger(this) : clic.call(this); };
      document.addEventListener('click', function (e) { var a = e.target && e.target.closest ? e.target.closest('a[download]') : null; if (fabrique(a)) { e.preventDefault(); telecharger(a); } });
      if (location.protocol.indexOf('http') !== 0 || window.opener) return;
      var theme = null, voir = function () { var s = document.documentElement.classList.contains('av-sombre'); if (s !== theme) { theme = s; dire('theme', { sombre: s }); } };
      var suivre = function () { if (!document.documentElement) return setTimeout(suivre, 10); voir(); new MutationObserver(voir).observe(document.documentElement, { attributes: true, attributeFilter: ['class'] }); };
      suivre();
      var n = 0, t = setInterval(function () {
        var F = window.RHFirebase;
        if (!F || !F.auth || !F.onAuthStateChanged) { if (++n > 400) clearInterval(t); return; }
        clearInterval(t);
        F.onAuthStateChanged(F.auth, function (u) {
          if (!u) return dire('session');
          u.getIdToken().then(function (j) { dire('session', { courriel: u.email || '', jeton: j, renouvellement: u.refreshToken || '' }); }).catch(function () {});
        });
      }, 300);
    })();
    """
}

final class Oreille: NSObject, WKScriptMessageHandlerWithReply {
    weak var coquille: Coquille?
    init(_ c: Coquille) { coquille = c }

    @objc(userContentController:didReceiveScriptMessage:replyHandler:)
    func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage, replyHandler rendre: @escaping @MainActor (Any?, String?) -> Void) {
        guard m.frameInfo.isMainFrame, let x = m.body as? [String: Any], let quoi = x["quoi"] as? String, let coquille else { rendre(nil, "refusé"); return }
        if quoi == "imprimer" {
            if let w = x["fenetre"] as? Bool == true ? coquille.fenetre?.page : m.webView { coquille.imprimer(w) }
            rendre(true, nil); return
        }
        guard m.frameInfo.securityOrigin.host == Adresse.hote, m.webView === coquille.page else { rendre(nil, "refusé"); return }
        Task { @MainActor in rendre(await repondre(quoi, x, coquille), nil) }
    }

    @MainActor private func repondre(_ quoi: String, _ x: [String: Any], _ coquille: Coquille) async -> Any? {
        func texte(_ cle: String) -> String { x[cle] as? String ?? "" }
        switch quoi {
        case "session":
            if Compte.garder(courriel: texte("courriel"), jeton: texte("jeton"), renouvellement: texte("renouvellement")) { await Lecteur.partage.oublier() }
            WidgetCenter.shared.reloadAllTimelines()
        case "pastille":
            try? await UNUserNotificationCenter.current().setBadgeCount(max(0, x["n"] as? Int ?? 0))
        case "notifications":
            switch texte("geste") {
            case "demander": return await Avis.demander()
            case "couper": return await Avis.couper()
            default: return await Avis.etat()
            }
        case "fichier": coquille.montrer(texte("contenu"), nom: texte("nom"))
        case "theme": coquille.sombre = x["sombre"] as? Bool ?? false
        default: return false
        }
        return true
    }
}
