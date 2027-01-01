"""Model Üretme'den gelen modellerde bozuk pişmiş gölge (AO = ORM dokusunun kırmızı kanalı) onarımı.
Katmanlı kumaşta AO pişirimi kendi alt katmanına takılıp siyah leke bırakıyor; Mobil işleyicide yelek kamuflaj gibi görünüyordu.
Ortalama AO'su 0.62'nin altındaki dokularda kanal yumuşatılıp 0.78-1.0 aralığına çekilir. Yeni model ekleyince çalıştır: python3 godot/araclar/ao_duzelt.py"""
import glob, io, json, os, struct, sys
from PIL import Image, ImageFilter
K = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "yeni")
def onar(veri):
    im = Image.open(io.BytesIO(veri)).convert("RGB"); r, g, b = im.split(); h = r.histogram(); ort = sum(i * n for i, n in enumerate(h)) / sum(h) / 255
    if ort > 0.62: return None, ort
    r = r.filter(ImageFilter.GaussianBlur(im.width / 64)).point(lambda v: int(199 + v * 56 / 255)); c = io.BytesIO(); Image.merge("RGB", (r, g, b)).save(c, "JPEG", quality=92); return c.getvalue(), ort
for yol in sorted(glob.glob(K + "/**/*.glb", recursive=True)):
    d = open(yol, "rb").read(); n = struct.unpack("<I", d[12:16])[0]; j = json.loads(d[20:20 + n]); bb = d[28 + n:]
    ao = {j["textures"][m["occlusionTexture"]["index"]].get("source") for m in j.get("materials", []) if "occlusionTexture" in m}; yeni = {}
    for i in ao:
        im = j["images"][i]; v = j["bufferViews"][im["bufferView"]]; o = v.get("byteOffset", 0); y, ort = onar(bb[o:o + v["byteLength"]])
        if y: yeni[im["bufferView"]] = y; im["mimeType"] = "image/jpeg"; print("onarıldı", os.path.basename(yol), im.get("name"), round(ort, 2))
        ad = os.path.splitext(yol)[0] + "_" + im.get("name", "") + ".jpg"
        if y and os.path.exists(ad): open(ad, "wb").write(y)
    if not yeni or "--bak" in sys.argv: continue
    cik = b""
    for i, v in enumerate(j["bufferViews"]):
        o = v.get("byteOffset", 0); p = yeni.get(i, bb[o:o + v["byteLength"]]); v["byteOffset"] = len(cik); v["byteLength"] = len(p); cik += p + b"\0" * (-len(p) % 4)
    j["buffers"][0]["byteLength"] = len(cik); js = json.dumps(j, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4)
    open(yol, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(cik)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(cik), 0x004E4942) + cik)
