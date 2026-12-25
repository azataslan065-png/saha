# YÖNETİCİNİN ÖZEL OYUNCU GÖRÜNÜMÜ - uzay deformasyonu (futbolcu-sistem.js `deform` ile birebir; /tmp dönüştürücüsüyle üretildi, elle değiştirme).
extends RefCounted
var armF := 0.0
var armL := 0.0
var armU := 0.0
var belly := 0.0
var brow := 0.0
var calf := 0.0
var cheek := 0.0
var cheekF := 0.0
var chest := 0.0
var chinF := 0.0
var chinL := 0.0
var chinW := 0.0
var earO := 0.0
var earS := 0.0
var eyeA := 0.0
var eyeD := 0.0
var eyeS := 0.0
var eyeY := 0.0
var eyeZ := 0.0
var footS := 0.0
var foreH := 0.0
var glute := 0.0
var handS := 0.0
var headD := 0.0
var headH := 0.0
var headS := 0.0
var headW := 0.0
var hips := 0.0
var jawH := 0.0
var jawW := 0.0
var legL := 0.0
var lipT := 0.0
var mouthW := 0.0
var mouthY := 0.0
var mouthZ := 0.0
var neckL := 0.0
var neckT := 0.0
var noseB := 0.0
var noseL := 0.0
var noseT := 0.0
var noseW := 0.0
var noseZ := 0.0
var shoulder := 0.0
var thigh := 0.0
var torsoL := 0.0
var waist := 0.0

static func sst(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0); return t * t * (3.0 - 2.0 * t)
static func bump(a: float, b: float, c: float, d: float, x: float) -> float:
	if x <= a or x >= d: return 0.0
	return sst(a, b, x) if x < b else (1.0 - sst(c, d, x) if x > c else 1.0)
static func G(dx: float, dy: float, dz: float, sx: float, sy: float, sz: float) -> float:
	var e := dx * dx / (sx * sx) + dy * dy / (sy * sy) + dz * dz / (sz * sz)
	return exp(-e)

func ayarla(p: Dictionary):
	for k in p: if k in self and (p[k] is float or p[k] is int): set(k, float(p[k]))

func deform(x: float, y: float, z: float) -> Vector3:
	var ax := absf(x); var s := -1.0 if x < 0.0 else 1.0
	var dx := 0.0; var dy := 0.0; var dz := 0.0; var w := 0.0; var u := 0.0
	if y>1.42 and ax<0.2:
		var hy : float = y-1.66
		var hz : float = z
		var kv : float = sst(0.03,0.105,hy)
		dy+=kv*0.016
		w=bump(0.02,0.06,0.09,0.125,hy)*sst(-0.02,0.05,hz)*(1-sst(0.045,0.085,ax))
		dz+=w*0.012
		w=sst(-0.16,-0.10,hy)*(1-sst(-0.07,0.035,hy))*sst(-0.10,0.02,hz)
		dx-=x*w*0.15
		w=G(ax,hy+0.115,hz-0.06,0.06,0.022,0.05)
		dx-=x*w*0.10
		w=G(ax-0.0312,hy-0.009,hz-0.08,0.022,0.016,0.02)
		dz-=w*0.0028
		if hz>-0.05 or hy<0:
			w=G(ax-0.055,hy+0.065,hz-0.02,0.05,0.03,0.07)
			dx+=s*w*0.014*jawW
			w=G(ax-0.052,hy+0.058,hz+0.015,0.03,0.03,0.04)
			dy+=-w*0.012*jawH
			w=G(ax,hy+0.10,hz-0.07,0.05,0.028,0.05)
			dy-=w*0.013*chinL
			dz+=w*0.012*(chinF+0.5)
			dx+=x*w*0.4*chinW
			w=G(ax-0.05,hy+0.012,hz-0.058,0.028,0.026,0.03)
			dx+=s*w*0.007*cheek
			dz+=w*0.005*cheek
			w=G(ax-0.052,hy+0.04,hz-0.04,0.03,0.03,0.035)
			dx+=s*w*0.009*cheekF
			w=G(ax-0.035,hy-0.034,hz-0.085,0.045,0.016,0.03)
			dz+=w*0.006*brow
			w=G(ax,hy+0.012,hz-0.105,0.024,0.036,0.03)
			dy-=w*0.007*noseL
			w=G(ax,hy+0.03,hz-0.11,0.02,0.016,0.022)
			dy-=w*0.006*noseL
			dy+=w*0.005*noseT
			dz+=w*0.010*noseZ
			w=G(ax-0.01,hy+0.033,hz-0.10,0.018,0.012,0.02)
			dx+=x*w*0.55*noseW
			w=G(ax,hy-0.0,hz-0.095,0.014,0.03,0.02)
			dz+=w*0.007*noseB
			var ex : float = ax-0.0312
			var ey : float = hy-0.009
			var ez : float = hz-0.08
			var we : float = G(ex,ey,ez,0.020,0.014,0.018)
			dx+=s*we*0.005*eyeD
			dy+=we*0.005*eyeY
			dz+=we*0.0045*eyeZ
			dx+=s*ex*we*0.32*eyeS
			dy+=ey*we*0.32*eyeS
			dy+=ex*we*0.22*eyeA
			w=G(ax-0.018,hy+0.06,hz-0.095,0.026,0.015,0.022)
			dx+=x*w*0.42*mouthW
			w=G(ax,hy+0.0605,hz-0.10,0.032,0.0095,0.016)
			dy+=(hy+0.0605)*w*0.8*lipT
			dz+=w*0.0035*lipT
			w=G(ax,hy+0.06,hz-0.09,0.042,0.018,0.03)
			dy+=w*0.006*mouthY
			dz+=w*0.006*(mouthZ-0.5)
		var ew : float = G(ax-0.086,hy,hz+0.02,0.022,0.042,0.032)
		if ew>0.01:
			dx+=s*ew*0.010*(earO-0.45)+(ax-0.078)*s*ew*0.35*earS
			dy+=hy*ew*0.35*earS
			dz+=(hz+0.02)*ew*0.35*earS
		w=sst(0.02,0.09,hy)
		dy+=w*0.012*foreH
		var hw : float = sst(1.52,1.60,y)
		dx+=x*hw*0.09*headW
		dz+=z*hw*0.10*headD
		dy+=sst(1.54,1.62,y)*(y-1.60)*0.11*headH
		var hs : float = sst(1.50,1.57,y)*0.10*headS
		dx+=x*hs
		dy+=(y-1.56)*hs
		dz+=z*hs
		w=bump(1.44,1.49,1.545,1.60,y)*(1-sst(0.09,0.13,ax))
		dx+=x*w*0.20*neckT
		dz+=(z+0.02)*w*0.20*neckT
	if ax>0.66 and y>1.3:
		var q : float = 1+sst(0.665,0.69,ax)*0.16*handS
		dx+=s*(ax-0.681)*(q-1)
		dy+=(y-1.42)*(q-1)
		dz+=(z+0.04)*(q-1)
	if y>1.25 and ax>0.19:
		u = bump(0.20,0.26,0.40,0.47,ax)*0.28*armU
		dy+=(y-1.42)*u
		dz+=(z+0.03)*u
		u=bump(0.45,0.50,0.60,0.68,ax)*0.28*armF
		dy+=(y-1.42)*u
		dz+=(z+0.04)*u
	if y>0.8 and y<1.5 and ax<0.33:
		var am : float = 1-sst(0.20,0.26,ax)
		w=bump(1.14,1.28,1.36,1.46,y)*am
		dx+=x*w*0.13*chest
		dz+=z*w*0.17*chest
		w=bump(0.96,1.08,1.14,1.26,y)*am
		dx+=x*w*0.17*waist
		dz+=(z-0.02)*w*0.15*waist
		if z>0:
			dz+=z*w*0.45*maxf(0,belly)+z*w*0.25*minf(0,belly)
		w=bump(0.80,0.90,0.97,1.05,y)*am
		dx+=x*w*0.13*hips
		dz+=z*w*0.08*hips
		w=bump(0.76,0.86,0.95,1.02,y)*sst(0.02,-0.05,z)
		dz+=z*w*0.5*glute
	if y<0.92 and ax<0.3:
		var cx : float = (0.125-0.0955*(y-0.519)) if y > 0.519 else (0.125+0.0525*(0.519-y))
		var cz : float = (-0.002+0.059*(y-0.519)) if y > 0.519 else (-0.002-0.085*(0.519-y))
		var rx : float = ax-cx
		var rz : float = z-cz
		u = bump(0.50,0.60,0.80,0.90,y)*0.24*(thigh+0.25)
		dx+=s*rx*u
		dz+=rz*u
		u=bump(0.13,0.28,0.44,0.53,y)*0.24*(calf+0.45)
		dx+=s*rx*u
		dz+=rz*u
		if y<0.15:
			var k : float = (1-sst(0.105,0.15,y))*0.16*footS
			dx+=s*(ax-0.15)*k
			dz+=(z+0.03)*k
			dy+=y*k*0.6
	var sh : float = sst(1.26,1.36,y)*sst(0.07,0.20,ax)*0.032*shoulder
	dx+=s*sh
	var nx : float = x+dx
	var ny : float = y+dy
	var nz : float = z+dz
	if ax>0.2 and y>1.28:
		var a : float = (clampf(ax,0.2,0.68)-0.2)*0.13*armL
		nx+=s*a
	var L : float = (clampf(y,0.13,0.875)-0.13)*0.11*legL
	var T : float = (clampf(y,0.95,1.44)-0.95)*0.10*torsoL
	var N : float = (clampf(y,1.46,1.56)-1.46)*0.45*neckL
	ny+=L+T+N
	return Vector3(nx, ny, nz)
