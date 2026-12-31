// Le témoin : il exécute dans la page ce que l'essai demande (lire une place, poser des rendez-vous) et rend la réponse. Les gestes, eux, viennent du système.
(async function () {
  var S = 'http://127.0.0.1:8899', n = 0, occupe = false;
  try { n = (await (await fetch(S + '/etat')).json()).faite || 0; } catch (e) {}
  var st = document.createElement('style'); st.textContent = '#avMajBandeau{display:none!important}'; document.documentElement.appendChild(st);
  setInterval(async function () {
    if (occupe) return; occupe = true;
    try {
      var o = await (await fetch(S + '/ordre')).json();
      if (o.n > n) { n = o.n; var r; try { r = await (0, eval)('(async()=>{' + o.c + '})()'); } catch (e) { r = 'ERREUR ' + e.message; } await fetch(S + '/etat', { method: 'POST', body: JSON.stringify({ faite: n, rendu: r === undefined ? null : r }) }); }
    } catch (e) {}
    occupe = false;
  }, 90);
})();
