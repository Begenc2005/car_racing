package com.meridianrush.pad;
import android.graphics.*;
/** Paints the parts of a pad. R is what a part is doing at the moment. */
final class Draw {
    static final class R { int pid = -1; float v, v2, e, ang, a0, sx, sy; boolean on; long t; }
    final Ui u; final Bitmap wheel, brake, gas; final Matrix m = new Matrix(); final RectF d = new RectF();
    Draw(Ui u, Bitmap w, Bitmap b, Bitmap g) { this.u = u; wheel = w; brake = b; gas = g; }
    static float cl(float v, float a, float b) { return Math.max(a, Math.min(b, v)); }
    int col(Prof p, Prof.W w, int base) { return w.col < 0 ? base : w.act.equals("nitro") && w.col == 0 ? 0xFF49B6FF : Ui.THEME[w.col % Ui.THEME.length]; }
    /** cx, cy, w, h in design pixels */
    void part(Prof p, Prof.W q, R r, float cx, float cy, float w, float h, Tel t, In in, Motion mo, int acc) {
        Canvas c = u.c; c.save(); c.translate(cx, cy); if (q.rot != 0) c.rotate(q.rot); float a = q.a * p.glass; boolean layer = a < .985f; if (layer) { float q0 = Math.max(w, h) * .75f + 160; d.set(-q0, -q0, q0, q0); c.saveLayerAlpha(d, Math.round(a * 255)); } int k = col(p, q, acc);
        switch (q.t) {
            case Prof.BTN: button(p, q, r, w, h, k, t); break;
            case Prof.WHEEL: { float s = Math.min(w, h); u.glow(0, s * .06f, s * .60f, 0xB0000000); c.save(); c.rotate(r.ang); m.setScale(s / wheel.getWidth(), s / wheel.getHeight()); m.postTranslate(-s / 2, -s / 2); c.drawBitmap(wheel, m, u.fill(-1)); c.restore(); break; }
            case Prof.SLIDE: slide(r.v, w, h, k, r.pid >= 0); break;
            case Prof.STICK: stick(r, Math.min(w, h), k); break;
            case Prof.GAS: case Prof.BRAKE: pedal(q.t == Prof.GAS ? gas : brake, r.v, w, h, k); if (p.labels) u.fit(T.t(q.t == Prof.GAS ? "acc" : "brk"), 0, h / 2 - 2 + Math.min(34, h * .08f), Math.min(30, h * .08f), 1, Ui.al(Ui.TX, .55f), 1, w); break;
            case Prof.COMBO: combo(r, w, h, k); break;
            case Prof.LOOK: u.rr(-w / 2, -h / 2, w, h, 34, 0x14FFFFFF); u.ro(-w / 2, -h / 2, w, h, 34, Ui.al(-1, r.pid >= 0 ? .5f : .16f), 3); u.c.drawLine(-w * .36f, 0, w * .36f, 0, u.line(0x22FFFFFF, 2)); u.c.drawLine(0, -h * .32f, 0, h * .32f, u.line(0x22FFFFFF, 2)); u.glow(r.v * w * .4f, r.v2 * h * .4f, h * .34f, Ui.al(k, r.pid >= 0 ? .55f : .2f)); u.icon("eye", r.v * w * .4f, r.v2 * h * .4f, h * .24f, Ui.TX); break;
            case Prof.DASH: dash(p, w, h, t, k); break;
            case Prof.TILT: tilt(p, in, mo, w, h, k); break;
            case Prof.SHIFT: lever(r, w, h, k, false, t); break;
            case Prof.HAND: lever(r, w, h, Ui.RED, true, t); break;
            case Prof.LIGHTS: lights(t, w, h); break;
            case Prof.NITRO: { float v = t.nitro / 255f; u.rr(-w / 2, -h / 2, w, h, h / 2, 0xB0101114); u.ro(-w / 2, -h / 2, w, h, h / 2, 0x30FFFFFF, 2); int n = 0xFF49B6FF; if (v > .01f) { u.glow(-w / 2 + w * v, 0, h * 2.4f, Ui.al(n, t.has(Tel.NITRO) ? .8f : .35f)); u.grad(-w / 2 + 3, -h / 2 + 3, (w - 6) * v, h - 6, h / 2, 0xFFB5E6FF, 0xFF2486E0); } break; }
            case Prof.INFO: info(w, h, t, k); break;
        } if (layer) c.restore(); c.restore();
    }
    void shape(int s, float w, float h, float in) { float x = w / 2 - in, y = h / 2 - in; d.set(-x, -y, x, y); u.q.reset(); if (s == 0) u.q.addOval(d, Path.Direction.CW); else { float r = s == 2 ? Math.min(x, y) : Math.min(w, h) * .20f - in * .5f; u.q.addRoundRect(d, Math.max(r, 4), Math.max(r, 4), Path.Direction.CW); } }
    void button(Prof p, Prof.W q, R r, float w, float h, int k, Tel t) {
        Canvas c = u.c; float s = Math.min(w, h), e = r.e; boolean lit = r.on || live(q.act, t); int s0 = p.style; c.save(); c.scale(1 - .05f * e, 1 - .05f * e);
        if (s0 != 2) u.glow(0, s * .07f, s * .66f, 0x90000000); if (e > .01f || lit) u.glow(0, 0, s * .80f, Ui.al(k, .55f * Math.max(e, lit ? .55f : 0)));
        float ring = Math.max(3, s * .035f); int fg = Ui.TX;
        if (s0 == 2) { shape(q.shape, w, h, ring / 2); c.drawPath(u.q, u.fill(Ui.al(k, .05f + .30f * e))); c.drawPath(u.q, u.line(e > .05f || lit ? k : Ui.al(k, .75f), ring)); fg = e > .5f ? -1 : k; }
        else {
            shape(q.shape, w, h, 0); int[] sw = s0 == 1 ? new int[]{0xFFEDEFF2, 0xFF6C7077, 0xFFC9CDD3, 0xFF4B4E54, 0xFFEDEFF2} : new int[]{0xFF8A8E95, 0xFF26282C, 0xFF5C6067, 0xFF191A1D, 0xFF8A8E95}; c.drawPath(u.q, u.shade(new SweepGradient(0, 0, sw, null), 1));
            shape(q.shape, w, h, ring);
            if (s0 == 1) c.drawPath(u.q, u.shade(new LinearGradient(0, -h / 2, 0, h / 2, new int[]{0xFFE4E6E9, 0xFFA7ABB1, 0xFF83878E}, new float[]{0, .55f, 1}, Shader.TileMode.CLAMP), 1));
            else if (s0 == 3) { c.drawPath(u.q, u.shade(u.carbon, 1)); c.drawPath(u.q, u.shade(new LinearGradient(0, -h / 2, 0, h / 2, 0x30FFFFFF, 0x80000000, Shader.TileMode.CLAMP), 1)); }
            else c.drawPath(u.q, u.shade(new LinearGradient(0, -h / 2, 0, h / 2, new int[]{0xF0363A40, 0xF01B1D21, 0xF00D0E10}, new float[]{0, .5f, 1}, Shader.TileMode.CLAMP), 1));
            u.p.setShader(null); if (e > .01f || lit) c.drawPath(u.q, u.shade(new RadialGradient(0, 0, s * .6f, Ui.al(k, .95f * Math.max(e, lit ? .45f : 0)), Ui.al(k, .15f), Shader.TileMode.CLAMP), 1)); u.p.setShader(null);
            c.save(); c.clipPath(u.q); d.set(-w * .62f, -h * .95f, w * .62f, -h * .04f); c.drawOval(d, u.shade(new LinearGradient(0, -h / 2, 0, -h * .04f, s0 == 1 ? 0x90FFFFFF : 0x38FFFFFF, 0x05FFFFFF, Shader.TileMode.CLAMP), 1)); c.restore(); c.drawPath(u.q, u.line(Ui.al(k, .25f + .75f * Math.max(e, lit ? .8f : 0)), Math.max(1.5f, s * .012f))); if (s0 == 1) fg = e > .4f ? -1 : 0xFF17181B;
        }
        String lab = q.label.isEmpty() ? T.t(q.act) : q.label; boolean txt = p.labels && h > 96; float is = s * (txt ? .46f : .54f); u.icon(q.act.isEmpty() ? "touch" : q.act, 0, txt ? -s * .085f : 0, is, fg); if (txt) u.fit(lab, 0, s * .285f, s * .135f, 1, Ui.al(fg, .85f), 1, (q.shape == 0 ? .70f : .86f) * w);
        c.restore();
    }
    static boolean live(String a, Tel t) { if (!t.fresh()) return false; boolean b = (System.nanoTime() / 380000000L & 1) == 0; switch (a) { case "lamps": return t.has(Tel.LOW); case "beam": return t.has(Tel.HIGH); case "hazard": return t.has(Tel.HAZ) && b; case "sig_l": return (t.has(Tel.SIG_L) || t.has(Tel.HAZ)) && b; case "sig_r": return (t.has(Tel.SIG_R) || t.has(Tel.HAZ)) && b; case "cruise": return t.has(Tel.CRUISE); case "nitro": return t.has(Tel.NITRO); } return false; }
    void pedal(Bitmap b, float v, float w, float h, int k) {
        Canvas c = u.c; float s = Math.min(w * .80f / b.getWidth(), h * .94f / b.getHeight()), bw = b.getWidth() * s, bh = b.getHeight() * s; u.rr(-w / 2, -h / 2, w, h, Math.min(w, h) * .12f, 0x12FFFFFF); u.ro(-w / 2, -h / 2, w, h, Math.min(w, h) * .12f, 0x1CFFFFFF, 2);
        float gx = -w / 2 + w * .035f, gh = h * .90f; u.rr(gx, -gh / 2, w * .035f, gh, w * .018f, 0xFF1B1C20); if (v > .005f) { u.glow(gx + w * .018f, gh / 2 - gh * v, w * .16f, Ui.al(k, .7f)); u.rr(gx, gh / 2 - gh * v, w * .035f, gh * v, w * .018f, k); }
        float ox = w * .035f; u.glow(ox, bh * .05f, Math.max(bw, bh) * .60f, Ui.al(0xFF000000, .75f - .35f * v)); c.save(); c.translate(ox, 0); float iw = b.getWidth(), ih = b.getHeight(), tx = bw * .07f * v, ty = bh * .11f * v;   // the top edge goes down and away under the finger
        m.setPolyToPoly(new float[]{0, 0, iw, 0, iw, ih, 0, ih}, 0, new float[]{-bw / 2 + tx, -bh / 2 + ty, bw / 2 - tx, -bh / 2 + ty, bw / 2, bh / 2, -bw / 2, bh / 2}, 0, 4);
        u.p.setColorFilter(v > .01f ? new LightingColorFilter(Ui.mix(0xFFFFFFFF, 0xFF9A9A9A, v * .8f), 0) : null); c.drawBitmap(b, m, u.fill(-1)); u.p.setColorFilter(null); c.restore(); if (v > .02f) u.ro(-w / 2, -h / 2, w, h, Math.min(w, h) * .12f, Ui.al(k, v), 4);
    }
    void slide(float v, float w, float h, int k, boolean on) {
        Canvas c = u.c; float g = h * .42f; u.rr(-w / 2, -h / 2, w, h, h * .26f, 0x12FFFFFF); u.ro(-w / 2, -h / 2, w, h, h * .26f, Ui.al(-1, on ? .30f : .13f), 2); u.grad(-w * .47f, -g / 2, w * .94f, g, g / 2, 0xFF08090A, 0xFF22242A); for (int i = -10; i <= 10; i++) { float x = i * w * .040f; c.drawLine(x, h * .30f, x, h * (i % 5 == 0 ? .40f : .35f), u.line(i == 0 ? k : 0x50FFFFFF, i == 0 ? 5 : 3)); }
        float kw = h * .62f, x = v * (w * .47f - kw / 2); if (Math.abs(x) > 2) { u.r.set(Math.min(0, x), -g * .12f, Math.max(0, x), g * .12f); c.drawRect(u.r, u.fill(k)); } u.glow(x, h * .03f, h * .62f, 0xA0000000); u.grad(x - kw / 2, -h * .30f, kw, h * .56f, h * .12f, 0xFFDADDE1, 0xFF72767D); u.ro(x - kw / 2, -h * .30f, kw, h * .56f, h * .12f, 0xA0FFFFFF, 2); for (int i = -2; i <= 2; i++) u.rr(x + i * kw * .14f - 4, -h * .18f, 8, h * .32f, 4, 0xFF3A3D42); if (on) u.ro(x - kw / 2, -h * .30f, kw, h * .56f, h * .12f, k, 5);
    }
    void stick(R r, float s, int k) {
        Canvas c = u.c; float R = s / 2, x = r.v * R * .52f, y = r.v2 * R * .52f; c.drawCircle(0, 0, R, u.shade(new SweepGradient(0, 0, new int[]{0xFF8A8E95, 0xFF26282C, 0xFF5C6067, 0xFF191A1D, 0xFF8A8E95}, null), 1)); c.drawCircle(0, 0, R * .955f, u.shade(new RadialGradient(0, 0, R, 0xFF060607, 0xFF24262B, Shader.TileMode.CLAMP), 1)); u.p.setShader(null);
        for (int i = 0; i < 4; i++) { c.save(); c.rotate(i * 90); u.icon("up", 0, -R * .80f, R * .22f, Ui.al(-1, .5f)); c.restore(); } u.glow(x * .7f, y * .7f + R * .08f, R * .66f, 0xD0000000); float q = R * .50f; c.drawCircle(x, y, q, u.shade(new SweepGradient(x, y, new int[]{0xFF4A4D53, 0xFF141518, 0xFF3A3D42, 0xFF101113, 0xFF4A4D53}, null), 1)); c.drawCircle(x, y, q * .86f, u.shade(new RadialGradient(x, y - q * .3f, q * 1.1f, 0xFF17181B, 0xFF3B3E44, Shader.TileMode.CLAMP), 1)); u.p.setShader(null); c.drawCircle(x, y, q * .93f, u.line(r.pid >= 0 ? k : 0x40FFFFFF, 4)); for (int i = 0; i < 24; i++) { c.save(); c.rotate(i * 15, x, y); c.drawLine(x, y - q * .99f, x, y - q * .90f, u.line(0x80000000, 4)); c.restore(); }
    }
    void combo(R r, float w, float h, int k) {
        Canvas c = u.c; float rad = w * .22f; u.rr(-w / 2, -h / 2, w, h, rad, 0x12FFFFFF); u.ro(-w / 2, -h / 2, w, h, rad, Ui.al(-1, r.pid >= 0 ? .30f : .13f), 2); float z = h * .12f, v = r.v; u.grad(-w * .32f, -h * .46f, w * .64f, h * .92f, rad * .7f, 0xFF0A0B0C, 0xFF202227);
        float top = -h * .46f, bot = h * .46f; if (v > 0) u.grad(-w * .32f, z + (top - z) * v, w * .64f, -(top - z) * v, rad * .5f, k, Ui.al(k, .35f)); else if (v < 0) u.grad(-w * .32f, z, w * .64f, (bot - z) * -v, rad * .5f, Ui.al(Ui.RED, .35f), Ui.RED); c.drawLine(-w * .40f, z, w * .40f, z, u.line(0xB0FFFFFF, 4)); u.icon("up", 0, -h * .36f, w * .30f, Ui.al(-1, .7f)); u.icon("down", 0, h * .38f, w * .26f, Ui.al(-1, .6f)); float y = v > 0 ? z + (top - z) * v : z + (bot - z) * -v; u.glow(0, y, w * .5f, 0x90000000); u.grad(-w * .36f, y - w * .11f, w * .72f, w * .22f, w * .08f, 0xFFDADDE1, 0xFF72767D); for (int i = -1; i <= 1; i++) u.rr(-w * .22f, y + i * w * .055f - 3, w * .44f, 6, 3, 0xFF3A3D42);
    }
    void lever(R r, float w, float h, int k, boolean hand, Tel t) {
        Canvas c = u.c; float g = w * .30f; u.rr(-w / 2, -h / 2, w, h, w * .24f, 0x12FFFFFF); u.ro(-w / 2, -h / 2, w, h, w * .24f, Ui.al(-1, r.pid >= 0 ? .32f : .13f), 2); u.grad(-g / 2, -h * .43f, g, h * .86f, g / 2, 0xFF050506, 0xFF1F2126); float y = hand ? -h * .30f + r.v * h * .58f : r.v * h * .28f; if (!hand) { u.text("+", 0, -h * .34f, w * .26f, 2, Ui.al(-1, .8f), 1); u.text("−", 0, h * .42f, w * .26f, 2, Ui.al(-1, .8f), 1); }
        if (hand && r.v > .01f) u.rr(-g * .22f, -h * .40f, g * .44f, y + h * .40f, g * .2f, Ui.al(k, .8f)); u.glow(0, y + w * .08f, w * .60f, 0xB0000000); float a = w * .36f;
        if (hand) { u.grad(-w * .40f, y - w * .17f, w * .80f, w * .34f, w * .15f, 0xFF3A3D42, 0xFF0F1012); u.ro(-w * .40f, y - w * .17f, w * .80f, w * .34f, w * .15f, r.pid >= 0 ? k : 0x60FFFFFF, 3); for (int i = -2; i <= 2; i++) u.rr(i * w * .13f - 4, y - w * .10f, 8, w * .20f, 4, 0xFF26282C); }
        else { c.drawCircle(0, y, a, u.shade(new RadialGradient(-a * .35f, y - a * .45f, a * 1.5f, new int[]{0xFFFFFFFF, 0xFFA4A8AE, 0xFF3A3D42}, new float[]{0, .35f, 1}, Shader.TileMode.CLAMP), 1)); u.p.setShader(null); c.drawCircle(0, y, a, u.line(r.pid >= 0 ? k : 0x60000000, 4)); u.text(gear(t.gear), 0, y + a * .36f, a * 1.05f, 2, 0xFF17181B, 1); }
    }
    static String gear(int g) { return g < 0 ? "R" : g == 0 ? "N" : String.valueOf(g); }
    static final int[] LED = {0xFF3CE06A, 0xFF3CE06A, 0xFF3CE06A, 0xFF3CE06A, 0xFF3CE06A, 0xFFFFD23A, 0xFFFFD23A, 0xFFFFD23A, 0xFFFFD23A, 0xFFFF4729, 0xFFFF4729, 0xFFFF4729, 0xFF4E9DFF, 0xFF4E9DFF, 0xFF4E9DFF};
    void lights(Tel t, float w, float h) { float v = cl((t.rpm / Math.max(t.red, 1) - .50f) / .47f, 0, 1); boolean fl = v > .985f && (System.nanoTime() / 60000000L & 1) == 0; u.rr(-w / 2, -h / 2, w, h, h / 2, 0xC008090A); u.ro(-w / 2, -h / 2, w, h, h / 2, 0x28FFFFFF, 2); int n = LED.length; for (int i = 0; i < n; i++) { float x = (i - (n - 1) / 2f) * w * .94f / n; boolean on = v * n > i + .2f && !fl; int k = LED[i]; if (on) u.glow(x, 0, h * 1.3f, Ui.al(k, .75f)); u.rr(x - w * .022f, -h * .22f, w * .044f, h * .44f, h * .20f, on ? Ui.mix(k, -1, .35f) : Ui.al(k, .16f)); } }
    void dash(Prof p, float w, float h, Tel t, int k) {
        Canvas c = u.c; float R = Math.min(w * .34f, h * .56f), cy = h * .06f; float red = Math.max(t.red, 1000), top = red * 1.08f, v = cl(t.rpm / top, 0, 1), a0 = 150, a1 = 240; c.drawCircle(0, cy, R * 1.04f, u.shade(new RadialGradient(0, cy, R * 1.04f, new int[]{0xE0101114, 0xC00B0C0E, 0x00000000}, new float[]{0, .88f, 1}, Shader.TileMode.CLAMP), 1)); u.p.setShader(null);
        d.set(-R * .90f, cy - R * .90f, R * .90f, cy + R * .90f); u.line(0xFF24262A, R * .085f); c.drawArc(d, a0, a1, false, u.p); float rz = red * .90f / top; c.drawArc(d, a0 + a1 * rz, a1 * (1 - rz), false, u.line(Ui.al(Ui.RED, .55f), R * .085f));
        if (v > .002f) { int q = v > rz ? Ui.RED : k; u.line(Ui.al(q, .28f), R * .17f); c.drawArc(d, a0, a1 * v, false, u.p); c.drawArc(d, a0, a1 * v, false, u.line(q, R * .085f)); } int n = (int) Math.ceil(top / 1000); for (int i = 0; i <= n; i++) { float g = i * 1000 / top; if (g > 1) break; double a = Math.toRadians(a0 + a1 * g); float sx = (float) Math.cos(a), sy = (float) Math.sin(a); c.drawLine(sx * R * .84f, cy + sy * R * .84f, sx * R * .76f, cy + sy * R * .76f, u.line(g >= rz ? Ui.RED : 0xFFC9CBD0, 4)); u.text(String.valueOf(i), sx * R * .66f, cy + sy * R * .66f + R * .035f, R * .105f, 1, g >= rz ? Ui.RED : 0xFFB0B3B8, 1); }
        double an = Math.toRadians(a0 + a1 * v); float nx = (float) Math.cos(an), ny = (float) Math.sin(an); c.drawLine(nx * R * .70f, cy + ny * R * .70f, nx * R * .97f, cy + ny * R * .97f, u.line(-1, 6)); boolean mph = p.mph || t.has(Tel.MPH); int s = Math.round(t.kmh * (mph ? .621371f : 1)); u.text(gear(t.gear), 0, cy - R * .02f, R * .62f, 2, v > rz ? Ui.RED : Ui.TX, 1); u.text(String.valueOf(s), 0, cy + R * .36f, R * .38f, 2, Ui.TX, 1); u.text(T.t(mph ? "mphu" : "kmh"), 0, cy + R * .49f, R * .10f, 1, Ui.DIM, 1);
        float nv = t.nitro / 255f; d.set(-R * .80f, cy - R * .80f, R * .80f, cy + R * .80f); c.drawArc(d, 62, 56, false, u.line(0xFF1C2A36, R * .05f)); if (nv > .01f) c.drawArc(d, 118 - 56 * nv, 56 * nv, false, u.line(0xFF49B6FF, R * .05f));
        boolean b = (System.nanoTime() / 380000000L & 1) == 0; float ix = R * 1.30f, iy = cy + R * .78f, is = R * .17f; lamp("sig_l", -ix + is * .3f, cy - R * .62f, is, t.has(Tel.SIG_L) || t.has(Tel.HAZ), b, 0xFF3CE06A); lamp("sig_r", ix - is * .3f, cy - R * .62f, is, t.has(Tel.SIG_R) || t.has(Tel.HAZ), b, 0xFF3CE06A); lamp(t.has(Tel.HIGH) ? "beam" : "lamps", -ix + is * .3f, iy - is * 1.25f, is, t.has(Tel.LOW) || t.has(Tel.HIGH), true, t.has(Tel.HIGH) ? 0xFF58A6FF : 0xFF3CE06A); lamp("brk", ix - is * .3f, iy - is * 1.25f, is, t.has(Tel.ABS), true, 0xFFFFC23A);
        if (t.total > 1) { u.text("/" + t.total, -R * 1.06f, cy - R * .14f, R * .17f, 1, Ui.DIM, 2); u.text(t.pos + "", -R * 1.06f - u.width("/" + t.total, R * .17f, 1) - 4, cy - R * .14f, R * .36f, 2, k, 2); } if (t.laps > 0 && t.state > 0) { u.text(T.t("lap") + " " + Math.min(t.lap, t.laps) + "/" + t.laps, R * 1.06f, cy - R * .30f, R * .13f, 1, Ui.DIM, 0); u.text(time(t.timeMs), R * 1.06f, cy - R * .13f, R * .17f, 2, Ui.TX, 0); }
    }
    static String time(int ms) { return String.format(java.util.Locale.US, "%d:%02d.%02d", ms / 60000, ms / 1000 % 60, ms / 10 % 100); }
    void lamp(String ic, float x, float y, float s, boolean on, boolean b, int col) { boolean l = on && b; if (l) u.glow(x, y, s * 1.1f, Ui.al(col, .5f)); u.icon(ic, x, y, s, l ? col : 0x22FFFFFF); }
    void info(float w, float h, Tel t, int k) { u.rr(-w / 2, -h / 2, w, h, h * .18f, 0xB0101114); u.text(t.pos + "/" + t.total, -w * .44f, h * .16f, h * .55f, 2, k, 0); u.text(time(t.timeMs), w * .44f, -h * .02f, h * .30f, 2, Ui.TX, 2); u.text(T.t("lap") + " " + t.lap + "/" + t.laps, w * .44f, h * .30f, h * .24f, 1, Ui.DIM, 2); }
    void tilt(Prof p, In in, Motion mo, float w, float h, int k) {
        Canvas c = u.c; float v = in.steer; u.rr(-w / 2, -h / 2, w, h, h / 2, 0xB0101114); u.ro(-w / 2, -h / 2, w, h, h / 2, 0x28FFFFFF, 2); for (int i = -8; i <= 8; i++) { float x = i * w * .055f; c.drawLine(x, -h * .18f, x, h * .18f, u.line(i == 0 ? 0xB0FFFFFF : 0x28FFFFFF, i == 0 ? 4 : 3)); } float x = v * (w / 2 - h * .5f); u.r.set(Math.min(0, x), -h * .09f, Math.max(0, x), h * .09f); c.drawRect(u.r, u.fill(k)); u.glow(x, 0, h * 1.2f, Ui.al(k, .55f)); c.drawCircle(x, 0, h * .36f, u.shade(new RadialGradient(x - h * .1f, -h * .12f, h * .5f, 0xFFFFFFFF, 0xFF8A8E95, Shader.TileMode.CLAMP), 1)); u.p.setShader(null); c.drawCircle(x, 0, h * .13f, u.fill(k));
    }
}
