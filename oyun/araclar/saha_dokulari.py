#!/usr/bin/env python3
"""Saha dokularını üretir (bir kez, çevrimdışı): varliklar/saha/
 - maske.png : R = saha çizgisi (gerçek ölçü, 4x örnekleme ile kenar yumuşatmalı)
               G = aşınma eğilimi (kale ağızları, penaltı noktası, orta saha)
               B = biçme şeridi (5,25 m)
 - cim_renk.png / cim_normal.png : 512² döşenebilir çim lifi dokusu (yakın plan)
Kapsam: x ∈ [-57.5, 57.5], z ∈ [-39, 39] (saha + 5 m çevre). Ölçüler FIFA."""
import numpy as np, os, sys
from PIL import Image
OUT = os.path.join(os.path.dirname(__file__), "..", "varliklar", "saha")
GX, GZ = 57.5, 39.0
W = 2048; H = int(round(W * GZ / GX))          # ~17.8 px/m
SS = 4                                          # alt örnek
X, Z = 52.5, 34.0
LW = 0.06                                       # çizgi yarı genişliği (12 cm)

def kapsama():
    out = np.zeros((H, W), np.float32)
    for sy in range(SS):
        for sx in range(SS):
            x = (np.arange(W) + (sx + 0.5) / SS) / W * 2 * GX - GX
            z = (np.arange(H) + (sy + 0.5) / SS) / H * 2 * GZ - GZ
            x, z = np.meshgrid(x, z)
            ax, az = np.abs(x), np.abs(z)
            L = np.zeros_like(x, dtype=bool)
            def seg_x(xc, z0):  # x = xc dikey çizgi, |z| <= z0
                return (np.abs(ax - xc) <= LW) & (az <= z0 + LW)
            def seg_z(zc, x0, x1):
                return (np.abs(az - zc) <= LW) & (ax >= x0 - LW) & (ax <= x1 + LW)
            L |= seg_x(X, Z) | seg_z(Z, 0, X)                       # dış çizgiler
            L |= (np.abs(x) <= LW) & (az <= Z)                      # orta çizgi
            r = np.hypot(x, z); L |= np.abs(r - 9.15) <= LW; L |= r <= 0.15
            L |= seg_x(X - 16.5, 20.16) | seg_z(20.16, X - 16.5, X)  # ceza sahası 16,5 x 40,32
            L |= seg_x(X - 5.5, 9.16) | seg_z(9.16, X - 5.5, X)     # kale alanı 5,5 x 18,32
            pr = np.hypot(ax - (X - 11.0), z)                        # penaltı noktası 11 m
            L |= pr <= 0.11
            L |= (np.abs(pr - 9.15) <= LW) & (ax <= X - 16.5)       # ceza yayı
            kr = np.hypot(ax - X, az - Z)                            # korner yayı 1 m
            L |= (np.abs(kr - 1.0) <= LW) & (ax <= X) & (az <= Z)
            out += L
    return out / (SS * SS)

def asinma():
    x = np.linspace(-GX, GX, W); z = np.linspace(-GZ, GZ, H); x, z = np.meshgrid(x, z)
    ax = np.abs(x)
    g = np.exp(-(((ax - (X - 3.0)) / 3.2) ** 2 + (z / 3.6) ** 2))        # kale ağzı
    g = np.maximum(g, 0.8 * np.exp(-(((ax - (X - 11.0)) / 1.2) ** 2 + (z / 1.2) ** 2)))  # penaltı
    g = np.maximum(g, 0.55 * np.exp(-((x / 9.0) ** 2 + (z / 5.0) ** 2)))   # orta saha
    rng = np.random.default_rng(3)
    n = rng.random((H // 8 + 1, W // 8 + 1)).astype(np.float32)
    n = np.array(Image.fromarray((n * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC)) / 255.0
    return np.clip(g * (0.6 + 0.6 * n), 0, 1)

def serit():
    x = np.linspace(-GX, GX, W)
    s = (np.floor((x + X) / 5.25) % 2).astype(np.float32)
    # şerit kenarı ~8 cm yumuşak
    f = np.abs(((x + X) / 5.25) % 1.0 - 0.0); f = np.minimum(f, 1 - f) * 5.25
    s = np.where(f < 0.08, 0.5 + (s - 0.5) * f / 0.08, s)
    return np.tile(s, (H, 1))

def cim_tile(n=512, seed=7):
    rng = np.random.default_rng(seed)
    h = np.zeros((n, n), np.float32); col = np.zeros((n, n, 3), np.float32)
    base = np.array([0.30, 0.55, 0.22]); 
    for _ in range(9000):                      # lif: kısa eğik çizgiler (döşenebilir)
        x, y = rng.random(2) * n; L = rng.uniform(4, 11); a = rng.uniform(-0.5, 0.5) + np.pi / 2
        t = rng.uniform(0.75, 1.15); c = base * t + rng.normal(0, 0.025, 3)
        for k in np.linspace(0, 1, int(L * 2)):
            px = int(x + np.cos(a) * L * k) % n; py = int(y - np.sin(a) * L * k) % n
            hh = 0.4 + 0.6 * k
            if hh > h[py, px]: h[py, px] = hh; col[py, px] = c * (0.75 + 0.35 * k)
    empty = h == 0; col[empty] = base * 0.55; h[empty] = 0.1
    # bulanıklaştır (döşenebilir)
    from PIL import ImageFilter
    def blur(a, r):
        big = np.tile(a, (3, 3, 1) if a.ndim == 3 else (3, 3))
        im = Image.fromarray(np.clip(big * 255, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))
        return np.asarray(im)[n:2 * n, n:2 * n] / 255.0
    col = blur(col, 0.6); h = blur(h, 1.0)
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 2.0; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 2.0
    nm = np.stack([-dx, dy, np.ones_like(h)], -1); nm /= np.linalg.norm(nm, axis=-1, keepdims=True)
    # ortalama rengi 0.5 griye normalize: ton şeritten/maskeden gelir, doku yalnız detay
    col = col / col.mean(axis=(0, 1)) * 0.5
    return col, nm * 0.5 + 0.5

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    m = np.stack([kapsama(), asinma(), serit()], -1)
    Image.fromarray((np.clip(m, 0, 1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(OUT, "maske.png"))
    c, nm = cim_tile()
    Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, "cim_renk.png"))
    Image.fromarray((nm * 255).astype(np.uint8)).save(os.path.join(OUT, "cim_normal.png"))
    print("tamam", W, H)
