// La base et le compte de l'essai au doigt : tout est en mémoire, tout est inventé. Rien ne sort de cette page.
(function () {
  var MOI = (/[?&]qui=(\w+)/.exec(location.search) || [])[1] || localStorage.getItem('essai_qui') || 'bureau'; localStorage.setItem('essai_qui', MOI);
  var U = { bureau: { id: 11, name: 'Camille Bureau', prenom: 'Camille', email: 'bureau@exemple.fr', role: 'admin', actif: true, metiers: ['chauffage'] },
            terrain: { id: 12, name: 'Paul Terrain', prenom: 'Paul', email: 'terrain@exemple.fr', role: 'technicien', actif: true, metiers: ['chauffage'] } };
  var B = window.__base = { users: {}, evenements: {}, interventions: {}, heures: {}, clients: {}, demandes: {}, chantiers: {}, userPrefs: {} }, ecoutes = [], moi = U[MOI], uid = 'u' + moi.id;
  Object.keys(U).forEach(function (k) { B.users[U[k].id] = U[k]; }); B.userPrefs[uid] = { visite: { fini: true, etape: 0, le: '2026-01-01' } };
  var iso = function (n) { var d = new Date(); d.setHours(12, 0, 0, 0); d.setDate(d.getDate() + n); return d.getFullYear() + '-' + String(d.getMonth() + 1).padStart(2, '0') + '-' + String(d.getDate()).padStart(2, '0'); };
  var ev = function (id, j, h, f, t, k) { B.evenements[id] = { id: id, date: iso(j), heure: h, fin: f, titre: t, type: 'rdv', techIds: [k || moi.id], techId: k || moi.id, techs: [(k === 12 ? U.terrain : moi).name], statut: 'prevu', notes: '', creePar: 'Camille Bureau' }; };
  ev('essai1', 0, '10:00', '11:30', 'Pose climatisation'); ev('essai2', 1, '14:00', '15:00', 'Visite GARNIER'); ev('essai3', 2, '09:00', '10:30', 'Chaudière à régler');
  var copie = function (x) { return JSON.parse(JSON.stringify(x)); };
  var doc = function (c, id) { return { id: String(id), exists: function () { return !!(B[c] || {})[id]; }, data: function () { var d = (B[c] || {})[id]; return d && copie(d); }, metadata: { fromCache: false, hasPendingWrites: false }, ref: { c: c, id: String(id) } }; };
  var passe = function (r, d) { return (r.w || []).every(function (w) { var v = d[w[0]]; return w[1] === 'array-contains' ? (v || []).indexOf(w[2]) >= 0 : w[1] === '==' ? v === w[2] : true; }); };
  var liste = function (r, avant) {
    var ids = Object.keys(B[r.c] || {}).filter(function (i) { return passe(r, B[r.c][i]); }), docs = ids.map(function (i) { return doc(r.c, i); }), ch = [];
    ids.forEach(function (i, k) { var t = JSON.stringify(B[r.c][i]); if (!avant || !(i in avant)) ch.push({ type: 'added', doc: docs[k] }); else if (avant[i] !== t) ch.push({ type: 'modified', doc: docs[k] }); });
    if (avant) Object.keys(avant).forEach(function (i) { if (ids.indexOf(i) < 0) ch.push({ type: 'removed', doc: { id: i, data: function () { return JSON.parse(avant[i]); } } }); });
    return { docs: docs, size: docs.length, empty: !docs.length, metadata: { fromCache: false, hasPendingWrites: false }, forEach: function (f) { docs.forEach(f); }, docChanges: function () { return ch; } };
  };
  var etat = function (r) { var o = {}; Object.keys(B[r.c] || {}).forEach(function (i) { if (passe(r, B[r.c][i])) o[i] = JSON.stringify(B[r.c][i]); }); return o; };
  var bouge = function (c) { ecoutes.forEach(function (e) { if (e.r.c !== c) return; setTimeout(function () { if (e.r.id) return e.f(doc(e.r.c, e.r.id)); var s = liste(e.r, e.avant); e.avant = etat(e.r); if (s.docChanges().length) e.f(s); }, 30); }); };
  var poser = function (r, d, o) { B[r.c] = B[r.c] || {}; B[r.c][r.id] = o && o.merge ? Object.assign({}, B[r.c][r.id], copie(d)) : copie(d); bouge(r.c); };
  var auth = { currentUser: { uid: uid, email: moi.email, emailVerified: true, getIdToken: function () { return Promise.resolve('essai'); } } }, P = function (v) { return Promise.resolve(v); };
  window.RHFirebase = { app: { options: { projectId: 'essai' } }, auth: auth, db: { type: 'essai' }, sansCopieLocale: true,
    onAuthStateChanged: function (a, f) { setTimeout(function () { f(auth.currentUser); }, 60); return function () {}; }, fbSignOut: P, signInWithEmailAndPassword: function () { return P({ user: auth.currentUser }); }, sendPasswordResetEmail: P, adminCreateUser: P, updatePassword: P, verifyPasswordResetCode: P, confirmPasswordReset: P,
    doc: function (db, c, id) { return c && c.c ? { c: c.c, id: String(id) } : { c: c, id: String(id) }; }, collection: function (db, c) { return { c: c }; },
    query: function (r) { return { c: r.c, w: (r.w || []).concat([].slice.call(arguments, 1).filter(function (x) { return x && x.w; }).map(function (x) { return x.w; })) }; },
    where: function (k, o, v) { return { w: [k, o, v] }; }, orderBy: function () { return {}; }, limit: function () { return {}; }, startAfter: function () { return {}; },
    getDoc: function (r) { return P(doc(r.c, r.id)); }, getDocs: function (r) { return P(liste(r)); }, getDocsFromCache: function (r) { return P(liste(r)); },
    setDoc: function (r, d, o) { poser(r, d, o); return P(); }, updateDoc: function (r, d) { if (!(B[r.c] || {})[r.id]) return Promise.reject(Object.assign(new Error('absent'), { code: 'not-found' })); poser(r, d, { merge: true }); return P(); },
    deleteDoc: function (r) { if (B[r.c]) delete B[r.c][r.id]; bouge(r.c); return P(); },
    writeBatch: function () { var l = []; return { set: function (r, d, o) { l.push([r, d, o]); }, update: function (r, d) { l.push([r, d, { merge: true }]); }, delete: function (r) { l.push([r]); }, commit: function () { l.forEach(function (x) { if (x.length === 1) RHFirebase.deleteDoc(x[0]); else poser(x[0], x[1], x[2]); }); return P(); } }; },
    onSnapshot: function (r, o, f) { if (typeof o === 'function') f = o; var e = { r: r, f: f, avant: null }; ecoutes.push(e); setTimeout(function () { if (r.id) return f(doc(r.c, r.id)); var s = liste(r); e.avant = etat(r); f(s); }, 40); return function () { ecoutes = ecoutes.filter(function (x) { return x !== e; }); }; },
    serverTimestamp: function () { return new Date().toISOString(); }, arrayUnion: function () { return [].slice.call(arguments); }, Timestamp: { fromMillis: function (m) { return m; }, fromDate: function (d) { return d; }, now: Date.now }, terminate: P, clearIndexedDbPersistence: P };
  if (window.rhApercuVerrou) window.rhApercuVerrou(window.RHFirebase);
  // Le site n'existe pas ici : tout ce qui sort reçoit une réponse vide.
  var vrai = window.fetch; window.fetch = function (u, o) { u = String((u && u.url) || u); return /^https:\/\/(roy-habitat|api\.roy)/.test(u) ? P(new Response('{"ok":true,"items":[]}', { status: 200, headers: { 'Content-Type': 'application/json' } })) : vrai.apply(this, arguments); };
  setTimeout(function () { window.dispatchEvent(new CustomEvent('rh-firebase-ready')); }, 0);
})();
