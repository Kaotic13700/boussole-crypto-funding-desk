# Sur un téléphone simulé : la question, l'autorisation d'Android, une notification, et le toucher qui ouvre la bonne page. Le tout sur le site en ligne.
import re,subprocess,time,json,urllib.request,sys
from websocket import create_connection
A=lambda *a,**k:subprocess.run(['adb',*a],capture_output=True,timeout=90,**k).stdout
sh=lambda c:A('shell',c).decode('utf8','replace');n=10;ko=[]
def photo(nom):
    global n;n+=1;open('ecrans/%d-%s.png'%(n,nom),'wb').write(A('exec-out','screencap','-p'))
def v(t,c,x=''):
    print('ok   ' if c else 'ÉCHEC',t,'' if c else x,flush=True)
    if not c:ko.append(t)
def voir():sh('uiautomator dump /sdcard/v.xml');return A('exec-out','cat','/sdcard/v.xml').decode('utf8','replace')
mots=lambda x:[t for t in re.findall(r'(?:text|content-desc)="([^"]+)"',x)][:25]
def autoriser():
    for _ in range(8):
        x=voir();m=re.search(r'permission_allow_button"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"',x) or re.search(r'text="(?:Autoriser|Allow)"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"',x)
        if m:
            a,b,c,d=map(int,m.groups());print('bouton autoriser',a,b,c,d,mots(x));sh('input tap %d %d'%((a+c)//2,(b+d)//2));time.sleep(3)
            if not re.search(r'permission_allow_button|text="(?:Autoriser|Allow)"',voir()):return True
        time.sleep(2)
    print('écran',mots(voir()));return False
def toucher(motif,essais=12):
    for _ in range(essais):
        m=re.search(r'(?:text|content-desc)="(?:%s)"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"'%motif,voir())
        if m:
            a,b,c,d=map(int,m.groups())
            if d-b>20 and b>150:sh('input tap %d %d'%((a+c)//2,(b+d)//2));return True
        sh('input swipe 540 1500 540 1100 300');time.sleep(2)
    return False
A('forward','tcp:9222','localabstract:chrome_devtools_remote')
def cdp():
    for _ in range(20):
        try:
            L=json.load(urllib.request.urlopen('http://127.0.0.1:9222/json',timeout=5));P=[x for x in L if x['type']=='page' and 'cgt-daher.fr' in x['url']]
            if P:return create_connection(P[0]['webSocketDebuggerUrl'],suppress_origin=True,timeout=40)
        except Exception as e:print('attente',str(e)[:80])
        time.sleep(3)
w=cdp();i=0;EV=[]
def renouer():
    global w
    try:w.close()
    except Exception:pass
    w=cdp()
def cmd(m,**p):
    global i;i+=1;w.send(json.dumps({'id':i,'method':m,'params':p}))
    while 1:
        r=json.loads(w.recv())
        if r.get('id')==i:return r.get('result',r)
        EV.append(r)
js=lambda c:cmd('Runtime.evaluate',expression=c,awaitPromise=True,returnByValue=True).get('result',{}).get('value')
v('application reconnue par le site',js('typeof APPLI!=="undefined"&&APPLI')==True,js('document.referrer'));print('plein écran, sans barre d’adresse :',js('matchMedia("(display-mode: standalone)").matches'),js('innerHeight'));print('version du site',js('(document.querySelector("meta[name=cgt-revision]")||{}).content'))
js("aller('')");time.sleep(2);v('« Non merci » pour les visites',toucher('Non merci'));time.sleep(2);photo('question')
v('« Me prévenir » touché',toucher('Me prévenir'));time.sleep(6);photo('autorisation')
v('Android demande l’autorisation',bool(re.search(r'permission_allow_button|Autoriser|Allow',voir())));v('« Autoriser » touché',autoriser());time.sleep(12);photo('accepte');print('écran',mots(voir()))
d=sh('dumpsys package fr.cgtdaher.app');v('autorisation donnée',bool(re.search(r'POST_NOTIFICATIONS: granted=true',d)),re.findall(r'.*POST_NOTIF.*',d)[:4]);print('permission vue par le site :',js('Notification.permission'));print('abonnement :',js('JSON.stringify([AVIS110.lire().v,String(AVIS110.lire().d||"").slice(0,60),document.querySelector(".avis110")?.innerText])'))
v('le site a enregistré l’appareil',js('AVIS110.actif()')==True)
cmd('ServiceWorker.enable');time.sleep(2);js('1');R=[x for e in EV if e.get('method')=='ServiceWorker.workerRegistrationUpdated' for x in e['params']['registrations']]
if R:
    cmd('ServiceWorker.deliverPushMessage',origin='https://cgt-daher.fr',registrationId=R[0]['registrationId'],data=json.dumps({'t':'Nouveau tract de la CGT Daher','c':'Essai sur un téléphone simulé','u':'actus'}));time.sleep(5)
    D=sh('dumpsys notification --noredact');v('notification au nom de l’application',bool(re.search(r'pkg=fr\.cgtdaher\.app',D)) and 'Essai sur un' in D,[l.strip()[:120] for l in D.split('\n') if 'pkg=' in l][:6])
    sh('input keyevent HOME');time.sleep(2);sh('cmd statusbar expand-notifications');time.sleep(3);photo('volet');v('notification touchée',toucher('Essai sur un téléphone simulé',2) or toucher('Nouveau tract de la CGT Daher',2));time.sleep(8);photo('page-ouverte')
    renouer()
    v('l’application revient devant','fr.cgtdaher.app' in sh("dumpsys activity activities | grep -E 'ResumedActivity|topResumed'"),sh("dumpsys activity activities | grep -E 'ResumedActivity|topResumed'"))
    v('la bonne page est ouverte',js('location.hash')=='#actus',js('location.hash'))
else:v('service worker trouvé',False,EV[:2])
js('AVIS110.couper()');v('appareil d’essai retiré du serveur',js('AVIS110.actif()')==False)
print(len(ko),'échec(s)');sys.exit(1 if ko else 0)
