import re,json
G='/home/claude/saha/godot/'
oku=lambda f: open(G+f).read()
def fn(s,ad):
    m=re.search(r'^func '+ad+r'\(.*\n(?:[\t].*\n|\n(?=\t))*',s,re.M); assert m,ad; return m.group(0).rstrip()
M,T=oku('main.gd'),oku('scripts/top.gd')
p1="# --- top.gd (topun hareketi) ---\n"+"\n\n".join(fn(T,a) for a in ['adim'])+"\n\n# --- main.gd ---\n"+"\n\n".join(fn(M,a) for a in ['_out_oldu'])
p2="# --- main.gd ---\n"+"\n\n".join(fn(M,a) for a in ['_kamera','_kadraj','_tribun_ustu','_kamera_modu'])
ist="""- top.adim() her fizik adımında çalışır, top çizgiyi geçince out_oldu sinyalini verir; sinyal AYNI anda _out_oldu fonksiyonunu çağırır (eşzamanlı) ve topu taç/korner/aut noktasına koyar.
- Top o noktada durur; kamera hiçbir durumda tribüne ya da dik aşağı dönmez, saha hep görünür. Kuşbakışı açısı doğası gereği diktir, hata değildir.
- Antrenman ve penaltı atışlarında _out_oldu topu taşımaz; top uçmaya devam eder, bu doğrudur.
- AKIŞI baştan sona izle: top.adim -> sinyal -> _out_oldu -> top.adim'in kalan satırları -> sonraki kare _kamera.
- Yalnız kodda satırını gösterebildiğin gerçek bir hatayı yaz; yoksa boş liste ver."""
p={"ad":"surum-39","no":int(open('/tmp/gt/oda_no').read()),"istek":ist,"parcalar":[p1,p2]}
json.dump({"ref":"main","inputs":{"paket":json.dumps(p,ensure_ascii=False)}},open('/tmp/tz/K39.json','w'),ensure_ascii=False); print(len(p1),len(p2))
