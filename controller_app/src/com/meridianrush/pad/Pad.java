package com.meridianrush.pad;
import android.view.MotionEvent; import java.util.*;
/** The driving screen: fingers and the turning phone become steering, pedals and buttons. */
final class Pad {
    final Stage s; Prof p; Draw.R[] rt = new Draw.R[0]; final HashMap<Integer, float[]> ptr = new HashMap<>(); volatile float stTouch, thrT, brkT, hbT; volatile boolean stOn, pedOn; int dig; long lastEng; boolean remote, forced; int acc; volatile int bits; long pv, pd; float ex; int exN;
    Pad(Stage s) { this.s = s; }
    void open(Prof p) { this.p = p; rt = new Draw.R[p.ws.size()]; for (int i = 0; i < rt.length; i++) rt[i] = new Draw.R(); s.in.clear(); bits = 0; ptr.clear(); stOn = pedOn = false; stTouch = thrT = brkT = hbT = 0; dig = 0; s.mo.start(); calm = 0; remote = forced = false; if (s.link != null) s.link.rate = p.rate; }
    void close() { s.in.clear(); bits = 0; if (s.mo != null) s.mo.stop(); }
    boolean has(int t) { for (Prof.W w : p.ws) if (w.t == t) return true; return false; }
    static float curve(float v, float dead, float k) { float a = Math.max(0, (Math.abs(v) - dead) / Math.max(1 - dead, .01f)); return Math.signum(v) * (float) Math.pow(Math.min(1, a), k); }
    float calm; long tm;
    /** runs after every sensor sample and every touch: the newest value is always ready to be sent */
    synchronized void mix() {
        if (p == null) return; long n = System.nanoTime(); float dt = tm == 0 ? .005f : Math.min((n - tm) * 1e-9f, .05f); tm = n; Motion m = s.mo; float st; boolean dir = true;
        if (stOn) st = curve(stTouch, p.dead, p.curve); else if (dig != 0) { st = dig; dir = false; } else if (p.tilt && m.any()) { float raw = curve((m.roll - m.zeroRoll) / Math.max(p.range, 5), p.dead, p.curve); float fc = 30f * (float) Math.pow(.08f, p.smooth) + Math.abs(m.rateRoll) * 14f; calm += (raw - calm) * (1 - (float) Math.exp(-dt * 6.283f * fc)); st = calm; } else st = curve(stTouch, p.dead, p.curve);
        if (p.invert) st = -st; s.in.steer = st; s.in.direct = dir; float g = 0, b = 0; if (p.pitch && m.any()) { float q = (m.pitch - m.zeroPitch) / Math.max(p.pitchRange, 5); g = Math.max(0, curve(q, .08f, p.pedCurve)); b = Math.max(0, -curve(q, .08f, p.pedCurve)); }
        int k = bits; if ((k & 1) != 0) g = 1; if ((k & 2) != 0) b = 1; g = Math.max(g, (float) Math.pow(thrT, p.pedCurve)); b = Math.max(b, (float) Math.pow(brkT, p.pedCurve)); if (p.auto == 1 && b < .03f && s.tel.state != 0) g = 1; s.in.thr = g; s.in.brk = b; s.in.hb = Math.max(hbT, (k & 16) != 0 ? 1 : 0);
        if (n < pv) k |= 1 << pvB; if (n < pd) k |= 1 << pdB; s.in.buttons = k & ~15 | k & 3; if (remote) s.in.buttons |= rem;
    }
    int pvB, pdB, rem; 
    void pulse(String a) { int b = In.bit(a); if (b < 0) return; pvB = b; pv = System.nanoTime() + 130000000L; s.hap(.8f); s.h.postDelayed(this::mix, 140); mix(); }
    void key(String a, boolean on) { int b = In.bit(a); if (b < 0) return; set(b, on); mix(); if (on) s.hap(1); }
    void set(int b, boolean on) { if (b == 2 || b == 3) { int d = b == 2 ? -1 : 1; dig = on ? d : dig == d ? 0 : dig; } if (on) bits |= 1 << b; else bits &= ~(1 << b); }
    int find(float x, float y) { Ui u = s.u; int best = -1; float bd = 1e9f; for (int i = p.ws.size() - 1; i >= 0; i--) { Prof.W w = p.ws.get(i); if (w.t == Prof.DASH || w.t == Prof.TILT || w.t == Prof.LIGHTS || w.t == Prof.NITRO || w.t == Prof.INFO) continue; float dx = x - w.x * u.W, dy = y - w.y * u.H; if (w.rot != 0) { double a = -Math.toRadians(w.rot); float q = (float) (dx * Math.cos(a) - dy * Math.sin(a)); dy = (float) (dx * Math.sin(a) + dy * Math.cos(a)); dx = q; }
            float ox = Math.abs(dx) - w.w * u.S / 2, oy = Math.abs(dy) - w.h * u.S / 2, o = Math.max(ox, oy); if (o <= 0) return i; if (o < 34 && o < bd) { bd = o; best = i; } } return best; }
    void press(int i, int id, float x, float y) {
        Prof.W w = p.ws.get(i); Draw.R r = rt[i]; r.pid = id; r.sx = x; r.sy = y; Ui u = s.u; float cx = w.x * u.W, cy = w.y * u.H;
        switch (w.t) {
            case Prof.BTN: { int b = In.bit(w.act); if (b < 0) break; if (w.mode == 1) { r.on = !r.on; set(b, r.on); } else { r.on = false; set(b, true); r.t = System.nanoTime(); } s.hap(1); break; }
            case Prof.WHEEL: r.a0 = (float) Math.toDegrees(Math.atan2(y - cy, x - cx)); stOn = true; s.hap(.35f); break;
            case Prof.SLIDE: case Prof.STICK: stOn = true; s.hap(.35f); break; case Prof.LOOK: s.mo.lookX = s.mo.lookY = 0; s.mo.looking = s.mo.gyro(); break; default: s.hap(.5f);
        } move(i, x, y);
    }
    void move(int i, float x, float y) {
        Prof.W w = p.ws.get(i); Draw.R r = rt[i]; Ui u = s.u; float cx = w.x * u.W, cy = w.y * u.H, W = w.w * u.S, H = w.h * u.S;
        switch (w.t) {
            case Prof.WHEEL: { float a = (float) Math.toDegrees(Math.atan2(y - cy, x - cx)), d = a - r.a0; while (d > 180) d -= 360; while (d < -180) d += 360; r.a0 = a; if (Math.hypot(x - cx, y - cy) > W * .08f) r.ang = Draw.cl(r.ang + d, -p.wheelDeg, p.wheelDeg); stTouch = r.ang / p.wheelDeg; break; }
            case Prof.SLIDE: { float n = Draw.cl((x - cx) / (W * .38f), -1, 1); if (Math.signum(n) != Math.signum(r.v) && Math.abs(r.v) > .02f) s.hap(.25f); r.v = n; stTouch = n; break; }
            case Prof.STICK: { float R = W * .26f, dx = (x - cx) / R, dy = (y - cy) / R, l = (float) Math.hypot(dx, dy); if (l > 1) { dx /= l; dy /= l; } r.v = dx; r.v2 = dy; stTouch = dx; if (!has(Prof.GAS) && !has(Prof.COMBO)) { thrT = Math.max(0, -dy - .12f) / .88f; brkT = Math.max(0, dy - .12f) / .88f; } break; }
            case Prof.GAS: case Prof.BRAKE: { float n = Draw.cl((cy + H * .42f - y) / (H * .66f), .12f, 1); r.v = n; if (w.t == Prof.GAS) thrT = n; else brkT = n; break; }
            case Prof.COMBO: { float z = cy + H * .12f, n = y < z ? (z - y) / (H * .44f) : (z - y) / (H * .26f); n = Draw.cl(n, -1, 1); r.v = n; thrT = Math.max(0, n); brkT = Math.max(0, -n); break; }
            case Prof.LOOK: r.v = Draw.cl((x - r.sx) / (W * .5f), -1, 1); r.v2 = Draw.cl((y - r.sy) / (H * .5f), -1, 1); break;
            case Prof.SHIFT: { float n = Draw.cl((y - r.sy) / (H * .26f), -1, 1); if (Math.abs(n) > .62f && !r.on) { r.on = true; pulse(n < 0 ? "gup" : "gdn"); s.hap(1); } if (Math.abs(n) < .30f) r.on = false; r.v = n; break; }
            case Prof.HAND: { float n = Draw.cl((y - (cy - H * .30f)) / (H * .58f), 0, 1); if (n > .97f && r.v <= .97f) s.hap(.6f); r.v = n; hbT = n; break; }
        }
    }
    void free(int i) {
        Prof.W w = p.ws.get(i); Draw.R r = rt[i]; r.pid = -1; switch (w.t) { case Prof.BTN: if (w.mode != 1) set(In.bit(w.act) < 0 ? 31 : In.bit(w.act), false); break; case Prof.WHEEL: stOn = false; break; case Prof.SLIDE: stOn = false; r.v = 0; stTouch = 0; break; case Prof.STICK: stOn = false; r.v = r.v2 = 0; stTouch = 0; if (!has(Prof.GAS) && !has(Prof.COMBO)) thrT = brkT = 0; break; case Prof.GAS: r.v = 0; thrT = 0; break; case Prof.BRAKE: r.v = 0; brkT = 0; break; case Prof.COMBO: r.v = 0; thrT = brkT = 0; break; case Prof.LOOK: r.v = r.v2 = 0; s.mo.looking = false; s.in.lookX = s.in.lookY = 0; break; case Prof.SHIFT: r.v = 0; r.on = false; break; case Prof.HAND: r.v = 0; hbT = 0; break; }
    }
    void touch(MotionEvent e) {
        int a = e.getActionMasked(), ix = e.getActionIndex(); float k = s.u.k;
        if (a == MotionEvent.ACTION_DOWN || a == MotionEvent.ACTION_POINTER_DOWN) { int id = e.getPointerId(ix); float x = e.getX(ix) / k, y = e.getY(ix) / k; int i = find(x, y); if (i >= 0 && rt[i].pid >= 0) i = -1; ptr.put(id, new float[]{i, x, y}); if (i >= 0) press(i, id, x, y); }
        else if (a == MotionEvent.ACTION_MOVE) { int ex = 0; for (int j = 0; j < e.getPointerCount(); j++) { int id = e.getPointerId(j); float[] q = ptr.get(id); if (q == null) continue; float x = e.getX(j) / k, y = e.getY(j) / k; int i = (int) q[0]; if (i < 0 && y - q[2] > 260) ex++; if (i >= 0 && i < rt.length) { Prof.W w = p.ws.get(i); if (p.glide && w.t == Prof.BTN && w.mode == 0) { int n = find(x, y); if (n != i && n >= 0 && p.ws.get(n).t == Prof.BTN && p.ws.get(n).mode == 0 && rt[n].pid < 0) { free(i); q[0] = n; press(n, id, x, y); continue; } } move(i, x, y); } } if (ex >= 2) { ptr.clear(); s.leavePad(); return; } }
        else if (a == MotionEvent.ACTION_UP || a == MotionEvent.ACTION_POINTER_UP) { float[] q = ptr.remove(e.getPointerId(ix)); if (q != null && q[0] >= 0 && q[0] < rt.length) free((int) q[0]); if (a == MotionEvent.ACTION_UP) ptr.clear(); }
        else if (a == MotionEvent.ACTION_CANCEL) { for (float[] q : ptr.values()) if (q[0] >= 0) free((int) q[0]); ptr.clear(); } mix();
    }
    void draw(float dt) {
        Ui u = s.u; Tel t = s.tel; acc = p.carColor && t.fresh() && t.color != 0 ? t.color | 0xFF000000 : Ui.THEME[p.theme]; u.acc = acc; u.back(p.back_, s.pic); long n = System.nanoTime(); boolean menu = t.fresh() && (t.state == 0 || t.state == 2); if (menu != was) { was = menu; remote = menu; forced = false; } if (remote || forced) { remote(t); return; }
        for (int i = 0; i < rt.length; i++) { Prof.W w = p.ws.get(i); Draw.R r = rt[i]; r.e += ((r.pid >= 0 || w.mode == 1 && r.on && w.t == Prof.BTN ? 1 : 0) - r.e) * (1 - (float) Math.exp(-dt * 26)); if (w.t == Prof.WHEEL) { if (r.pid < 0 && r.ang != 0 && p.back > 0) { r.ang *= (float) Math.exp(-dt * p.back * 13); if (Math.abs(r.ang) < .3f) r.ang = 0; stTouch = r.ang / p.wheelDeg; mix(); } } if (w.t == Prof.WHEEL && p.tilt && r.pid < 0) r.ang = s.in.steer * 90; if (w.t == Prof.BTN && w.mode == 2 && r.pid >= 0) { int b = In.bit(w.act); boolean on = (n - r.t) / 90000000L % 2 == 0; if (on != ((bits >>> b & 1) != 0)) { set(b, on); mix(); } }
            if (w.t == Prof.LOOK && r.pid >= 0) { s.in.lookX = Draw.cl(r.v + s.mo.lookX * 1.2f, -1, 1); s.in.lookY = Draw.cl(r.v2 + s.mo.lookY * 1.2f, -1, 1); }
            s.d.part(p, w, r, w.x * u.W, w.y * u.H, w.w * u.S, w.h * u.S, t, s.in, s.mo, acc); }
        if (s.mo.shakeAt > last && !p.shake.isEmpty() && n - last > 900000000L) { last = s.mo.shakeAt; pulse(p.shake); } if (s.mo.flickAt > lastF) { lastF = s.mo.flickAt; String f = s.mo.flick < 0 ? p.flickL : p.flickR; if (!f.isEmpty()) pulse(f); }
        if (p.engine > .02f && t.fresh() && t.state == 1 && n - lastEng > 70000000L) { lastEng = n; float v = t.rpm / Math.max(t.red, 1); s.buzz(60, p.engine * (.10f + .55f * v * v) * (t.has(Tel.LIMIT) ? 1.5f : 1)); } status(t);
    }
    boolean was; long last, lastF;
    void status(Tel t) { Ui u = s.u; boolean ok = s.online(); if (ok && t.fresh()) return; String m = ok ? T.t("on") : s.stateText(); float l = u.width(m, 30, 1) + 90; u.rr(u.W / 2 - l / 2, u.H - 62, l, 50, 25, 0xC0101114); u.c.drawCircle(u.W / 2 - l / 2 + 32, u.H - 37, 9, u.fill(ok ? 0xFF3CE06A : Ui.RED)); u.text(m, u.W / 2 - l / 2 + 56, u.H - 27, 30, 1, Ui.TX, 0); }
    /** while the game shows a menu the phone is a remote: arrows, OK, back */
    void remote(Tel t) {
        Ui u = s.u; float cx = u.W * .27f, cy = u.H * .56f, R = 330; int m = 0; u.glow(cx, cy, R * 1.5f, 0x80000000); u.c.drawCircle(cx, cy, R, u.shade(new android.graphics.RadialGradient(cx, cy, R, 0xFF0C0D0F, 0xFF2A2C31, android.graphics.Shader.TileMode.CLAMP), 1)); u.p.setShader(null); u.c.drawCircle(cx, cy, R, u.line(0x40FFFFFF, 3)); String[] d = {"up", "right", "down", "left"}; int[] b = {30, 3, 31, 2}; int hit = -1;
        for (float[] q : rp.values()) { float dx = q[0] - cx, dy = q[1] - cy, l = (float) Math.hypot(dx, dy); if (l > R * .28f && l < R * 1.25f) hit = Math.abs(dx) > Math.abs(dy) ? (dx > 0 ? 1 : 3) : dy > 0 ? 2 : 0; else if (l <= R * .28f) m |= 1 << 28; float ax = u.W * .76f; if (Math.hypot(q[0] - ax, q[1] - u.H * .47f) < 190) m |= 1 << 28; if (Math.hypot(q[0] - ax, q[1] - u.H * .82f) < 130) m |= 1 << 29; }
        for (int i = 0; i < 4; i++) { double a = Math.toRadians(i * 90 - 90); float x = cx + (float) Math.cos(a) * R * .68f, y = cy + (float) Math.sin(a) * R * .68f; if (hit == i) { u.glow(x, y, R * .55f, Ui.al(acc, .7f)); m |= 1 << b[i]; } u.icon(d[i], x, y, R * .44f, hit == i ? -1 : 0xFFC9CBD0); } u.c.drawCircle(cx, cy, R * .28f, u.fill(0xFF17181B)); u.c.drawCircle(cx, cy, R * .28f, u.line((m >>> 28 & 1) != 0 ? acc : 0x50FFFFFF, 4));
        Draw.R r = new Draw.R(); r.e = (m >>> 28 & 1); Prof q = s.cur; Prof.W o = Prof.W.b("ok", .76f, .47f, .34f); s.d.part(q, o, r, u.W * .76f, u.H * .47f, 360, 360, t, s.in, s.mo, acc); Draw.R r2 = new Draw.R(); r2.e = (m >>> 29 & 1); s.d.part(q, Prof.W.b("back", 0, 0, .2f), r2, u.W * .76f, u.H * .82f, 230, 230, t, s.in, s.mo, acc);
        u.text(T.t(t.state == 2 ? "paused" : "menu_hint"), u.W / 2, 96, 40, 1, Ui.DIM, 1); if ((m & ~rem) != 0) s.hap(.7f); if (m != rem) { rem = m; mix(); }
    }
    final HashMap<Integer, float[]> rp = new HashMap<>();
    void touchRemote(MotionEvent e) { int a = e.getActionMasked(); rp.clear(); if (a != MotionEvent.ACTION_UP && a != MotionEvent.ACTION_CANCEL) for (int i = 0; i < e.getPointerCount(); i++) if (!(a == MotionEvent.ACTION_POINTER_UP && i == e.getActionIndex())) rp.put(e.getPointerId(i), new float[]{e.getX(i) / s.u.k, e.getY(i) / s.u.k}); if (a == MotionEvent.ACTION_MOVE && e.getPointerCount() >= 2) { if (e.getY(0) / s.u.k - ey > 260) { rem = 0; s.leavePad(); } } else if (a == MotionEvent.ACTION_DOWN || a == MotionEvent.ACTION_POINTER_DOWN) ey = e.getY(0) / s.u.k; }
    float ey;
}
