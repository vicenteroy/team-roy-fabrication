import XCTest

// De vrais touchers d'iOS sur l'agenda et la fiche d'heures, dans Team ROY, devant une base inventée. Le système décide, au premier mouvement,
// à qui revient le geste : c'est ce que les bancs du navigateur ne peuvent pas dire.
final class DoigtTests: XCTestCase {
  let app = XCUIApplication(bundleIdentifier: "fr.royhabitat.interne")
  var bilan: [Bool] = []

  func appel(_ chemin: String, _ corps: String? = nil) -> [String: Any] {
    var q = URLRequest(url: URL(string: "http://127.0.0.1:8899" + chemin)!); if let corps { q.httpMethod = "POST"; q.httpBody = corps.data(using: .utf8) }
    var rendu: [String: Any] = [:]; let s = DispatchSemaphore(value: 0)
    URLSession.shared.dataTask(with: q) { d, _, _ in if let d, let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any] { rendu = j }; s.signal() }.resume()
    _ = s.wait(timeout: .now() + 8); return rendu
  }
  @discardableResult func js(_ code: String, _ secondes: Double = 20) -> Any? {
    let n = appel("/donner", code)["n"] as? Int ?? 0, fin = Date().addingTimeInterval(secondes)
    while Date() < fin { let e = appel("/etat"); if (e["faite"] as? Int ?? 0) >= n { return e["rendu"] is NSNull ? nil : e["rendu"] }; usleep(120_000) }
    print("CTL ✗ ordre sans réponse : \(code.prefix(90))"); return nil
  }
  func texte(_ v: Any?) -> String { guard let v else { return "rien" }; if let s = v as? String { return s }; if let d = try? JSONSerialization.data(withJSONObject: v, options: [.fragmentsAllowed]) { return String(decoding: d, as: UTF8.self) }; return "\(v)" }
  func ctl(_ nom: String, _ ok: Bool, _ detail: Any? = nil) { bilan.append(ok); print("CTL \(ok ? "✓" : "✗") \(nom)\(detail == nil ? "" : " — " + texte(detail).prefix(400))"); if !ok { photo("echec-\(bilan.count)") } }
  func photo(_ nom: String) { guard let d = ProcessInfo.processInfo.environment["RENDU_DIR"] else { return }; try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: d).appendingPathComponent(nom + ".png")) }

  func point(_ x: Double, _ y: Double) -> XCUICoordinate { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)) }
  func glisser(_ x: Double, _ y: Double, _ dx: Double, _ dy: Double, appui: Double, vitesse: Double = 260, tenu: Double = 0.35) {
    point(x, y).press(forDuration: appui, thenDragTo: point(x + dx, y + dy), withVelocity: XCUIGestureVelocity(rawValue: vitesse), thenHoldForDuration: tenu); usleep(700_000)
  }
  func toucher(_ x: Double, _ y: Double) { point(x, y).tap(); usleep(800_000) }
  /// Le milieu d'un élément de la page
  func lieu(_ sel: String) -> [Double] { js("const e=[...document.querySelectorAll(\(q(sel)))].find(e=>e.offsetWidth); if(!e) return []; const r=e.getBoundingClientRect(); return [r.left+r.width/2, r.top+r.height/2, r.width, r.height]") as? [Double] ?? [] }
  func toucher(_ sel: String) { let p = lieu(sel); if p.count == 4 { toucher(p[0], p[1]) } else { ctl("toucher \(sel) : absent", false) } }
  func q(_ s: String) -> String { "'" + s.replacingOccurrences(of: "'", with: "\\'") + "'" }
  func bloc(_ i: Int) -> [Double] { lieu("#section-planning .plan-tl-v2-day-col .plan-event[data-event-id*=\"essai\(i)\"]") }
  func ev(_ i: Int) -> [String] { js("const e=evenements.find(e=>e.id==='essai\(i)'); return e?[e.date,e.heure,e.fin]:[]") as? [String] ?? [] }
  func jours() -> [String] { js("return planJoursAffiches().map(d=>_planISO(d))") as? [String] ?? [] }
  func heure() -> Double { js("return document.querySelector('.plan-cell').getBoundingClientRect().height*2") as? Double ?? 40 }
  /// La semaine affichée, trois rendez-vous aux mêmes places, la grille à 7 h
  func neuf() {
    js("""
    ['planRapide','agAnnuler','agVue'].forEach(i=>{ const e=document.getElementById(i); if(e) e.remove(); }); try{ planFicheRdvFermer(); }catch(e){} try{ planCreationRapideFermer(); }catch(e){}
    planNavigate(0); const j=planJoursAffiches().map(d=>_planISO(d)), P=[['essai1',1,'10:00','11:30'],['essai2',2,'14:00','15:00'],['essai3',3,'09:00','10:30']];
    for (const [i,k,h,f] of P) { const d=Object.assign({}, __base.evenements[i] || {}, {date:j[k],heure:h,fin:f}); await RHFirebase.setDoc({c:'evenements',id:i}, d); }
    await new Promise(f=>setTimeout(f,250)); renderPlanning(); planPlanningPret(); await new Promise(f=>setTimeout(f,150));
    const c=document.querySelector('.plan-tl-v2-body'); c.scrollTop=7*document.querySelector('.plan-cell').getBoundingClientRect().height*2; window._planLu=true; window._planDefilement=c.scrollTop
    """); usleep(600_000)
  }

  func ouvrir(_ qui: String) {
    app.launchArguments = ["-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR"]; app.launch()
    for _ in 0..<60 { if (js("return typeof currentUser!=='undefined' && !!currentUser && typeof planNavigate==='function' && evenements.length>0", 4) as? Bool) == true { break }; sleep(1) }
    if (js("return localStorage.getItem('essai_qui')") as? String) != qui { js("localStorage.setItem('essai_qui','\(qui)'); setTimeout(()=>location.replace('/?qui=\(qui)'),400)"); sleep(9) }
    for _ in 0..<40 { if (js("return typeof currentUser!=='undefined' && !!currentUser && evenements.length>0 && currentUser.role", 4) as? String) == (qui == "bureau" ? "admin" : "technicien") { break }; sleep(1) }
  }

  func test1Agenda() {
    ouvrir("bureau"); print("CTL · " + texte(js("return [APP_VERSION, currentUser.name, innerWidth, innerHeight, navigator.userAgent]")))
    js("localStorage.setItem('rh_plan_liste','0'); localStorage.setItem('rh_plan_jours','7'); showSection('planning')"); sleep(4); js("try{ planListeBasculer(false) }catch(e){} setPlanningView('week')"); sleep(1); neuf(); photo("agenda")
    let k = heure()
    // Prendre et déplacer
    var b = bloc(1); if b.count < 4 { ctl("les rendez-vous sont dans la grille", false, js("return [document.querySelector('.section.active').id, planningView, evenements.length]")); return }
    let j = jours(); glisser(b[0], b[1], 0, k * 1.25, appui: 0.5); var e = ev(1); ctl("D1 · appui long, une heure et quart plus bas : \(e)", e == [j[1], "11:15", "12:45"], e); photo("deplace")
    ctl("D1 · rien de sélectionné, aucun menu d'iOS", (js("return String(getSelection()).length") as? Int) == 0 && app.menuItems.count == 0, app.menuItems.count)
    toucher("#agAnnuler button"); e = ev(1); ctl("D3 · « Annuler » le remet : \(e)", e == [j[1], "10:00", "11:30"], e)
    neuf(); b = bloc(2); let col = lieu(".plan-tl-v2-day-col"); glisser(b[0], b[1], col[2] * 2, -k, appui: 0.5); e = ev(2); ctl("D2 · deux jours plus loin, une heure plus tôt : \(e)", e == [j[4], "13:00", "14:00"], e)
    neuf(); b = bloc(2); let large = js("return innerWidth") as? Double ?? 402; glisser(b[0], b[1], large - 6 - b[0], 0, appui: 0.5, tenu: 1.3); e = ev(2); let s = jours(); ctl("D4 · tenu contre le bord : \(e), semaine du \(s.first ?? "")", e.count == 3 && e[0] > j[6] && s.first ?? "" > j[6] && e[1] == "14:00", [e, s]); neuf()
    neuf(); b = bloc(2); let bas = lieu("#avTabbar"), H = js("return innerHeight") as? Double ?? 874, fond = bas.count == 4 && bas[2] > bas[3] ? bas[1] - bas[3] / 2 : H; glisser(b[0], b[1], 0, fond - 18 - b[1], appui: 0.5, tenu: 1.2); e = ev(2); let haut = js("return document.querySelector('.plan-tl-v2-body').scrollTop") as? Double ?? 0; ctl("D5 · tenu en bas, la grille suit (\(Int(haut)) px, à 7 h : \(Int(k * 7))) : \(e)", haut > k * 7 + 20 && e.count == 3 && e[1] > "17:00", e)
    // Les bouts
    neuf(); b = bloc(1); point(b[0], b[1]).press(forDuration: 0.7); usleep(600_000); ctl("E1 · appui long sans bouger : ses bouts, pas sa fiche", (js("return !!document.querySelector('.ag-s') && !document.getElementById('rvFiche')") as? Bool) == true); photo("bouts")
    var p = js("const r=document.querySelector('.ag-s .b').getBoundingClientRect(); return [r.left+22,r.top+10]") as? [Double] ?? []; if p.count == 2 { glisser(p[0], p[1], 0, k / 2, appui: 0.05); e = ev(1); ctl("E1 · le bas tiré d'une demi-heure : \(e)", e == [j[1], "10:00", "12:00"], e) }
    p = js("const e=document.querySelector('.ag-s .h'); if(!e) return []; const r=e.getBoundingClientRect(); return [r.left+22,r.top+34]") as? [Double] ?? []; if p.count == 2 { glisser(p[0], p[1], 0, k * 0.75, appui: 0.05); e = ev(1); ctl("E1 · le haut, de trois quarts d'heure : \(e)", e == [j[1], "10:45", "12:00"], e) } else { ctl("E1 · la poignée du haut est là", false) }
    // Toucher, défiler, balayer
    neuf(); b = bloc(1); toucher(b[0], b[1]); ctl("E2 · un toucher ouvre sa fiche", texte(js("return (document.getElementById('rvFiche')||{}).innerText||''")).contains("Pose climatisation")); photo("fiche"); js("planFicheRdvFermer()"); usleep(500_000)
    neuf(); b = bloc(1); let av = js("return document.querySelector('.plan-tl-v2-body').scrollTop") as? Double ?? 0; glisser(b[0], b[1], 2, -120, appui: 0.02, vitesse: 900, tenu: 0); let ap = js("return document.querySelector('.plan-tl-v2-body').scrollTop") as? Double ?? 0; ctl("S2 · glissé vite depuis un rendez-vous : la grille défile (\(Int(av)) → \(Int(ap)) px), il ne bouge pas", ap > av + 40 && ev(1) == [j[1], "10:00", "11:30"], ev(1))
    neuf(); b = bloc(3); glisser(b[0], b[1], -180, 3, appui: 0.02, vitesse: 900, tenu: 0); let s2 = jours(); ctl("S1 · balayé depuis un rendez-vous : semaine du \(s2.first ?? "")", s2.first ?? "" > j[6] && ev(3) == [j[3], "09:00", "10:30"], s2)
    // Un nouveau rendez-vous, avec le clavier d'iOS
    neuf(); let c = js("const r=document.querySelectorAll('.plan-tl-v2-day-col')[4].querySelector('[data-hm=\"12:00\"]').getBoundingClientRect(); return [r.left+r.width/2,r.top+6]") as? [Double] ?? []
    if c.count == 2 {
      toucher(c[0], c[1]); let quand = "return (document.querySelector('#planRapide .pap-quand')||{}).textContent||''"; ctl("B1 · un créneau touché : « \(texte(js(quand))) »", texte(js(quand)).contains("12:00 – 13:00")); photo("brouillon")
      p = js("const r=document.querySelector('.pap-brouillon').getBoundingClientRect(); return [r.left+r.width/2,r.top+r.height/2]") as? [Double] ?? []; if p.count == 2 { glisser(p[0], p[1], -col[2], -k, appui: 0.35); ctl("B2 · le brouillon déplacé : « \(texte(js(quand))) »", texte(js(quand)).contains("11:00 – 12:00")) }
      toucher("#prpTitre"); usleep(900_000); let v = js("const f=document.getElementById('prpTitre').getBoundingClientRect(), o=document.getElementById('prpOk').getBoundingClientRect(), w=visualViewport; return [f.top, f.bottom, o.bottom, w.height, w.offsetTop, w.scale, innerHeight, document.activeElement.id]"); photo("clavier")
      let m = v as? [Any] ?? [], d = m.map { ($0 as? NSNumber)?.doubleValue ?? 0 }; ctl("B3 · clavier ouvert : le titre et « Enregistrer » restent visibles, la page ne grossit pas", d.count == 8 && d[0] >= 0 && d[2] <= d[3] + 6 && abs(d[5] - 1) < 0.01, v)
      app.typeText("Essai au doigt"); toucher("#prpOk"); sleep(1); let n = js("return Object.values(__base.evenements).filter(e=>e.titre==='Essai au doigt').map(e=>[e.date,e.heure,e.fin])"); ctl("B4 · enregistré : \(texte(n))", texte(n) == texte([[j[3], "11:00", "12:00"]]), n)
    } else { ctl("B1 · le créneau de midi est là", false) }
    // Aller à un jour
    neuf(); for k in 0..<18 { usleep(1_000_000); if k > 6, (js("return !document.querySelector('.toast.show')") as? Bool) == true { break } }; toucher("#planLabel"); photo("mois"); ctl("M1 · le nom du mois ouvre un calendrier", (js("return !!document.querySelector('#agVue.on')") as? Bool) == true); toucher("#agVue [data-ag=mois][data-v=\"1\"]")
    let jr = js("const b=[...document.querySelectorAll('#agVue .ag-g button:not(.x)')][13], r=b.getBoundingClientRect(); return [b.dataset.v, r.left+r.width/2, r.top+r.height/2]") as? [Any] ?? []; if jr.count == 3 { toucher((jr[1] as! NSNumber).doubleValue, (jr[2] as! NSNumber).doubleValue); let l = jours(); ctl("M1 · le \(jr[0]) : semaine du \(l.first ?? "")", l.contains(jr[0] as! String), l) }
    XCTAssertFalse(bilan.contains(false)); print("CTL BILAN agenda \(bilan.filter { $0 }.count)/\(bilan.count)")
  }

  func test2Terrain() {
    ouvrir("terrain"); js("localStorage.setItem('rh_plan_liste','1'); showSection('planning')"); sleep(2); photo("liste")
    let sem = "return document.querySelector('#jtSemaine .jt-d').dataset.v", a = texte(js(sem)), m = js("return [innerWidth, innerHeight]") as? [Double] ?? [402, 874]
    glisser(m[0] * 0.75, m[1] * 0.55, -m[0] * 0.5, 4, appui: 0.02, vitesse: 900, tenu: 0); let b = texte(js(sem)); glisser(m[0] * 0.3, m[1] * 0.55, m[0] * 0.5, 4, appui: 0.02, vitesse: 900, tenu: 0); let c = texte(js(sem)); ctl("T1 · la liste balayée : \(a), \(b), \(c)", b > a && c == a)
    glisser(m[0] * 0.5, m[1] * 0.7, 3, -180, appui: 0.02, vitesse: 900, tenu: 0); ctl("T1 · défiler ne change pas de semaine", texte(js(sem)) == a)
    js("showSection('heures')"); sleep(1); toucher("#hrNeuf"); toucher("#hrOv [data-hr=ajouter]"); toucher("#hrTrouves button"); usleep(500_000); photo("heures")
    toucher("#hrOv [data-rtk=h]"); usleep(900_000); let v = js("const f=document.querySelector('#hrOv [data-rtk=h]').getBoundingClientRect(), w=visualViewport; return [f.top, f.bottom, w.height, w.offsetTop, w.scale, innerHeight]") as? [Double] ?? []; photo("heures-clavier")
    ctl("H1 · clavier ouvert : le champ des heures reste visible, la page ne grossit pas", v.count == 6 && v[0] >= v[3] && v[1] <= v[3] + v[2] && abs(v[4] - 1) < 0.01 && v[2] < v[5] - 100, v)
    app.typeText("3"); toucher("#hrOv [data-rtk=m]"); app.typeText("20"); usleep(400_000); ctl("H2 · 3 h 20 tapées : « \(texte(js("return document.getElementById('hrSomme').textContent"))) »", texte(js("return document.getElementById('hrSomme').textContent")).replacingOccurrences(of: "\u{a0}", with: " ") == "3 h 20")
    js("document.activeElement.blur()"); usleep(900_000); toucher("#hrOv [data-hr=transmettre]"); sleep(1); let h = js("return Object.values(__base.heures).map(f=>[f.auteur,f.transmis,f.lignes.map(l=>Math.round(l.heures*100)/100)])"); ctl("H3 · transmise : \(texte(h))", texte(h) == texte([["Paul Terrain", true, [3.33]] as [Any]]), h); photo("heures-transmises")
    XCTAssertFalse(bilan.contains(false)); print("CTL BILAN terrain \(bilan.filter { $0 }.count)/\(bilan.count)")
  }
}
