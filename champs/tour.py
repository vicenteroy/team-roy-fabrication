# Le tour des fenêtres de l'application sur un iPhone simulé : ce qui déborde, avant et après chaque correction. Base inventée (doigt/faux.js).
import json, time, urllib.request, subprocess, sys
SIM, S = sys.argv[1], 'http://127.0.0.1:8899'
def appel(p, d=None):
    for k in range(20):
        try: return json.loads(urllib.request.urlopen(urllib.request.Request(S + p, data=d.encode() if d is not None else None), timeout=8).read() or b'{}')
        except Exception as e: print('…', p, str(e)[:60], flush=True); time.sleep(2)
    return {}
def J(js, attente=25):
    n = appel('/donner', js).get('n'); t = time.time()
    while time.time() - t < attente:
        e = appel('/etat')
        if e.get('faite') == n: return e.get('rendu')
        time.sleep(.15)
    return 'SANS RÉPONSE'
def ouvrir(q):
    # Machine lente : le premier essai se perdait, et la page n'était jamais redemandée.
    for k in range(60):
        if k % 15 == 0: subprocess.run(['xcrun', 'simctl', 'openurl', SIM, 'http://127.0.0.1:8080/?qui=%s&k=%d' % (q, k)])
        time.sleep(3)
        r = J("return typeof currentUser!=='undefined'&&currentUser&&currentUser.id&&typeof rhTravailNouveau==='function'&&document.querySelector('.section.active')?1:0", 6)
        if r == 1: return True
    return False
MESURE = """const W=innerWidth,o=[]; const vu=e=>{const r=e.getBoundingClientRect();return r.width>1&&r.height>1};
 for(const e of document.querySelectorAll('body *')){ if(!vu(e)) continue; const s=getComputedStyle(e); if(/auto|scroll/.test(s.overflowX)&&e.scrollWidth>e.clientWidth+1&&e.closest('[style*=fixed],aside,[role=dialog],.form-modal-overlay,#rvFiche,.entrap-ov,#entPanOv,.modal-overlay,.entpan-ov')) o.push('DÉFILE '+(e.id||e.className).toString().slice(0,30)+' '+e.scrollWidth+'/'+e.clientWidth);
  if(e.matches('input[type=date],input[type=time]')&&s.opacity!=='0'){ const p=e.parentElement,q=getComputedStyle(p),r=e.getBoundingClientRect(),R=p.getBoundingClientRect(),d=Math.round(r.right-(R.right-parseFloat(q.paddingRight))); if(d>1) o.push('CHAMP '+e.type+' '+(e.id||e.dataset.ctc||e.className)+' +'+d+' ('+Math.round(r.width)+' px, '+s.boxSizing+', min '+s.minWidth+', '+(s.webkitAppearance||s.appearance)+')'); } } return o.slice(0,14)"""
DONNEES = """const a=_wAujourdhui(); setStateArray('demandes',[{id:990811,client:'Paul GARNIER',tel:'0600000057',type:'Dépannage',domaines:['Électricité'],statut:'À planifier',urgence:'Urgente',desc:'Plus de courant dans la cuisine.',adresse:'14 rue des Acacias',cp:'79200',commune:'Parthenay',createdAt:new Date(Date.now()-864e5).toISOString()}]);
 setStateArray('interventions',[{id:777001,date:a,heure:'10:00',duree:'1h30',tech:currentUser.name,client:'Paul GARNIER',type:'Dépannage',statut:'Planifiée',tel:'0600000057',mission:'Défaut du four',domaine:'Électricité',adresse:'14 rue des Acacias',commune:'Parthenay'}]);
 window._entReg=window._entReg||{}; window._entReg.items=[{id:990201,client:'Bernard MOREAU',metier:'chaudiere',metier_label:'Chaudière',titre:'Chaudière gaz',tel:'0600000041',adresse:'4 impasse des Lilas',cp:'79200',ville:'Parthenay',tech:currentUser.name,etat:'assigne',date_prevue:a,echeance:a,contrat:1,rapport:{total:0,faits:0,reserves:[]}}]; window._entReg.charge=true; return 1"""
FENETRES = {'bureau': [('dépannage à planifier', "showSection('interventions')", "[...document.querySelectorAll('#ixZone .ix-k .ix-bt')].find(b=>/Planifier/.test(b.textContent)).click()", "document.querySelector('#ixVolet [data-ix=fermer]').click()"),
  ('nouveau chantier', "showSection('chantiers')", "rhTravailNouveau('chantier')", "document.querySelector('#ctOv [data-ct=fermer]').click()"), ('nouveau dépannage', '', "rhTravailNouveau('depannage')", "document.querySelector('#ctOv [data-ct=fermer]').click()"), ('nouvel entretien', '', "rhTravailNouveau('entretien')", "document.querySelector('#ctOv [data-ct=fermer]').click()"),
  ('nouveau rendez-vous', "showSection('planning')", "evOuvrirFormulaire({date:_wAujourdhui()})", "document.getElementById('evModal').remove()"), ('fiche d’heures', "showSection('heures')", "hrOuvrir(_wAujourdhui())", "hrFermer()"), ('planifier un entretien', "showSection('entretiens')", "entPlanifOuvrir(990201)", "document.querySelectorAll('.entpf-ov').forEach(e=>e.remove())"),
  ('nouvelle demande', "showSection('demandes')", "openNewDemande()", "document.querySelectorAll('.form-modal-overlay').forEach(e=>e.classList.remove('open','active'))"), ('la demande', '', "openFiche(990811)", "closeFiche()")]}
CORRECTIONS = {'en ligne': ''}
L = []
def dit(x): L.append(x); print(x, flush=True); open('sortie/tour.txt', 'w').write('\n'.join(L))
if not ouvrir('bureau'): dit('PAGE NON OUVERTE'); subprocess.run(['xcrun', 'simctl', 'io', SIM, 'screenshot', '--display=1', 'sortie/tour.png']); sys.exit(1)
dit('écran ' + str(J("return innerWidth+' × '+innerHeight+' '+document.documentElement.className+' · '+navigator.userAgent.slice(0,90)"))); dit('données ' + str(J(DONNEES)))
for n, avant, geste, fin in FENETRES['bureau']:
    if avant: J(avant + ';return 1'); time.sleep(1.6)
    r = J('try{' + geste + ";return 'ouvert'}catch(e){return 'ERREUR '+e.message}"); time.sleep(1.8)
    if r != 'ouvert': dit('— %s : %s' % (n, r)); continue
    for c, css in CORRECTIONS.items():
        J("let s=document.getElementById('corr')||document.head.appendChild(Object.assign(document.createElement('style'),{id:'corr'})); s.textContent=" + json.dumps(css) + ";return 1"); time.sleep(.5)
        m = J(MESURE); dit('   étiquette ' + str(J("const t=[...document.querySelectorAll('.fu-ty')].filter(e=>e.offsetWidth).pop(); return t?t.textContent+' '+Math.round(t.getBoundingClientRect().height)+' px':'aucune'")) + ' · dates ' + str(J("return [...document.querySelectorAll('input[type=date],input[type=time]')].filter(e=>e.offsetWidth&&getComputedStyle(e).opacity!=='0').slice(0,3).map(e=>[e.type,Math.round(e.getBoundingClientRect().width),Math.round(e.getBoundingClientRect().height),getComputedStyle(e).textAlign,getComputedStyle(e,'::-webkit-date-and-time-value').textAlign].join(' '))"))); dit('%s · %s : %s' % (n, c, m if m else 'rien ne déborde'))
        if c[0] in 'eCE':
            J("const f=[...document.querySelectorAll('input[type=date],input[type=time]')].find(e=>e.offsetWidth&&getComputedStyle(e).opacity!=='0'); f&&f.scrollIntoView({block:'center'});return 1"); time.sleep(.8); print('photo', subprocess.run(['xcrun', 'simctl', 'io', SIM, 'screenshot', '--display=1', 'sortie/fenetre-%d.png' % len(L)], capture_output=True, text=True).stderr[-160:].replace(chr(10), ' '), flush=True)
    J("document.getElementById('corr').textContent='';return 1"); J('try{' + fin + '}catch(e){};return 1'); time.sleep(.9)
