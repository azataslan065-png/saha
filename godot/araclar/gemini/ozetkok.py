import subprocess,time,json
from playwright.sync_api import sync_playwright
v=json.load(open('/tmp/gt/oda_son.json')); shim=open('/tmp/fbshim.js').read().replace('__VERI__',json.dumps(v)); three=open('/tmp/n3/package/build/three.min.js').read()
sv=subprocess.Popen(['python3','-m','http.server','8898','-d','/tmp/kokw'],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL); time.sleep(1)
def yol(r):
    u=r.request.url
    if '127.0.0.1' in u: return r.continue_()
    if 'three.min.js' in u: return r.fulfill(body=three,content_type='text/javascript',headers={'Access-Control-Allow-Origin':'*'})
    if 'firebase-app' in u: return r.fulfill(body=shim,content_type='text/javascript',headers={'Access-Control-Allow-Origin':'*'})
    if 'firebase-' in u: return r.fulfill(body='',content_type='text/javascript',headers={'Access-Control-Allow-Origin':'*'})
    return r.abort()
try:
  with sync_playwright() as p:
    b=p.chromium.launch(executable_path='/usr/bin/google-chrome',args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader'])
    c=b.new_context(viewport={'width':760,'height':360}); c.route('**/*',yol); g=c.new_page(); L=[]
    g.on('console',lambda m:L.append(m.text[:200])); g.on('pageerror',lambda e:L.append('HATA '+str(e)[:200]))
    g.goto('http://127.0.0.1:8898/saha/saha.html?izle=1&ozet=1&lig=ornek&mac=m1',wait_until='commit')
    for i in range(3):
        time.sleep(14); g.screenshot(path=f'/tmp/oz{i}.png',timeout=90000)
        try: print(g.evaluate("()=>[typeof OZET!=='undefined'&&OZET.anlar.map(a=>[a.tur,a.veri.length]),OZET&&OZET.i, players.slice(0,3).map(p=>p.ad), players[0].etiket?1:0,Math.round(OZET.kare||0)]"))
        except Exception as e: print(str(e)[:200])
    print('\n'.join(L[:15])); b.close()
finally: sv.terminate()
