package com.meridianrush.pad;
import android.content.res.AssetManager; import android.graphics.*; import java.io.*; import java.nio.charset.StandardCharsets; import java.util.*;
/** Small immediate-mode toolkit. Everything is measured on a screen 1080 high. */
final class Ui {
    static final int[] THEME = {0xFFFA9929, 0xFF58D3FF, 0xFFFF4A3A, 0xFF8BE04E, 0xFFB98CFF, 0xFFFFD34A, 0xFFF1F1EF, 0xFFFF6FB0}; static final int TX = 0xFFF2F2F0, DIM = 0xFF9DA0A6, RED = 0xFFFF4729, CYAN = 0xFF8CDBFF;
    int acc = THEME[0]; Canvas c; float W = 2400, H = 1080, S = 1080, k = 1, dt = .016f; long now; final Paint p = new Paint(Paint.ANTI_ALIAS_FLAG | Paint.FILTER_BITMAP_FLAG | Paint.DITHER_FLAG), tp = new Paint(Paint.ANTI_ALIAS_FLAG | Paint.SUBPIXEL_TEXT_FLAG); final RectF r = new RectF(); final Path q = new Path();
    final HashMap<String, Path> ico = new HashMap<>(); final Typeface[] f = new Typeface[3], cy = new Typeface[3]; BitmapShader carbon, asphalt; final Matrix mx = new Matrix(); float sl, st, sr, sb;
    // touch
    float x, y, x0, y0, lx, ly; boolean down, hit, up, moved; String hot = ""; final HashMap<String, Float> anim = new HashMap<>(), scroll = new HashMap<>(); boolean busy; Runnable tick = () -> { };
    Ui(AssetManager a) {
        String[] w = {"Medium", "SemiBold", "Bold"}; for (int i = 0; i < 3; i++) { f[i] = Typeface.createFromAsset(a, "Rajdhani-" + w[i] + ".ttf"); cy[i] = Typeface.createFromAsset(a, "Cyr-" + w[i] + ".ttf"); }
        try (BufferedReader b = new BufferedReader(new InputStreamReader(a.open("icons.txt"), StandardCharsets.UTF_8))) { String s; while ((s = b.readLine()) != null) { int i = s.indexOf('='); if (i > 0) ico.put(s.substring(0, i), path(s.substring(i + 1))); } } catch (IOException e) { }
        carbon = weave(); asphalt = grain();
    }
    static Path path(String s) {
        Path o = new Path(); o.setFillType(Path.FillType.WINDING); int i = 0, n = s.length(); float[] v = new float[6];
        while (i < n) { char t = s.charAt(i++); int m = t == 'C' ? 6 : t == 'Q' ? 4 : t == 'Z' ? 0 : 2; for (int j = 0; j < m; j++) { while (i < n && s.charAt(i) == ' ') i++; int b = i; while (i < n && (s.charAt(i) == '-' && i == b || s.charAt(i) == '.' || Character.isDigit(s.charAt(i)))) i++; v[j] = Float.parseFloat(s.substring(b, i)); }
            if (t == 'M') o.moveTo(v[0], v[1]); else if (t == 'L') o.lineTo(v[0], v[1]); else if (t == 'C') o.cubicTo(v[0], v[1], v[2], v[3], v[4], v[5]); else if (t == 'Q') o.quadTo(v[0], v[1], v[2], v[3]); else o.close(); } return o;
    }
    private static BitmapShader weave() { int n = 24; Bitmap b = Bitmap.createBitmap(n, n, Bitmap.Config.ARGB_8888); for (int y = 0; y < n; y++) for (int x = 0; x < n; x++) { boolean a = ((x / 6 + y / 6) & 2) == 0; float t = a ? (x % 12) / 11f : (y % 12) / 11f; float v = (a ? 30 : 20) + 20 * (float) Math.sin(t * Math.PI) + ((a ? y : x) % 2) * 3; int g = (int) v; b.setPixel(x, y, Color.rgb(g, g, g + 2)); } return new BitmapShader(b, Shader.TileMode.REPEAT, Shader.TileMode.REPEAT); }
    private static BitmapShader grain() { int n = 256; Random z = new Random(5); Bitmap b = Bitmap.createBitmap(n, n, Bitmap.Config.ARGB_8888); int[] px = new int[n * n]; for (int i = 0; i < px.length; i++) { int g = 24 + (int) (z.nextGaussian() * 2.6); if (z.nextInt(70) == 0) g += 10 + z.nextInt(16); g = Math.max(8, Math.min(70, g)); px[i] = Color.rgb(g, g, g + 1); } b.setPixels(px, 0, n, 0, 0, n, n); return new BitmapShader(b, Shader.TileMode.REPEAT, Shader.TileMode.REPEAT); }
    static int al(int c, float a) { return (c & 0xFFFFFF) | Math.round(Math.max(0, Math.min(1, a)) * (c >>> 24)) << 24; }
    static int mix(int a, int b, float t) { t = Math.max(0, Math.min(1, t)); int o = 0; for (int s = 0; s < 32; s += 8) { int u = a >>> s & 255, v = b >>> s & 255; o |= Math.round(u + (v - u) * t) << s; } return o; }
    Paint fill(int col) { p.setShader(null); p.setStyle(Paint.Style.FILL); p.setStrokeCap(Paint.Cap.BUTT); p.setColor(col); return p; }
    Paint line(int col, float w) { p.setShader(null); p.setStyle(Paint.Style.STROKE); p.setStrokeWidth(w); p.setColor(col); return p; }
    Paint shade(Shader s, float a) { p.setStyle(Paint.Style.FILL); p.setColor(Color.argb(Math.round(a * 255), 255, 255, 255)); p.setShader(s); return p; }
    void rr(float x, float y, float w, float h, float rad, int col) { r.set(x, y, x + w, y + h); c.drawRoundRect(r, rad, rad, fill(col)); }
    void ro(float x, float y, float w, float h, float rad, int col, float lw) { r.set(x + lw / 2, y + lw / 2, x + w - lw / 2, y + h - lw / 2); c.drawRoundRect(r, rad, rad, line(col, lw)); }
    void grad(float x, float y, float w, float h, float rad, int a, int b) { r.set(x, y, x + w, y + h); c.drawRoundRect(r, rad, rad, shade(new LinearGradient(0, y, 0, y + h, a, b, Shader.TileMode.CLAMP), 1)); p.setShader(null); }
    void glow(float x, float y, float rad, int col) { if (rad < 1) return; c.drawCircle(x, y, rad, shade(new RadialGradient(x, y, rad, new int[]{col, al(col, .35f), 0}, new float[]{0, .45f, 1}, Shader.TileMode.CLAMP), 1)); p.setShader(null); }
    void icon(String n, float x, float y, float s, int col) { Path o = ico.get(n); if (o == null) return; c.save(); c.translate(x - s / 2, y - s / 2); c.scale(s / 24f, s / 24f); c.drawPath(o, fill(col)); c.restore(); }
    private static boolean cyr(char h) { return h >= 0x400 && h < 0x530; }
    private float run(String s, float x, float y, int w, boolean draw) { float o = 0; int i = 0, n = s.length(); while (i < n) { boolean k = cyr(s.charAt(i)); int j = i; while (j < n && (cyr(s.charAt(j)) == k || s.charAt(j) == ' ' && k)) j++; tp.setTypeface(k ? cy[w] : f[w]); String t = s.substring(i, j); if (draw) c.drawText(t, x + o, y, tp); o += tp.measureText(t); i = j; } return o; }
    /** w: 0 medium, 1 semibold, 2 bold; a: 0 left, 1 middle, 2 right; y is the baseline */
    float text(String s, float x, float y, float size, int w, int col, int a) { tp.setTextSize(size); tp.setColor(col); tp.setTextAlign(Paint.Align.LEFT); tp.setTextScaleX(1.04f); float l = run(s, 0, 0, w, false); run(s, x - (a == 1 ? l / 2 : a == 2 ? l : 0), y, w, true); return l; }
    float width(String s, float size, int w) { tp.setTextSize(size); tp.setTextScaleX(1.04f); return run(s, 0, 0, w, false); }
    float fit(String s, float x, float y, float size, int w, int col, int a, float max) { float l = width(s, size, w); return text(s, x, y, l > max ? size * max / l : size, w, col, a); }
    float para(String s, float x, float y, float size, int w, int col, float max, float lead) { String[] v = s.split(" "); String l = ""; for (String t : v) { String n = l.isEmpty() ? t : l + " " + t; if (width(n, size, w) > max && !l.isEmpty()) { text(l, x, y, size, w, col, 0); y += lead; l = t; } else l = n; } if (!l.isEmpty()) text(l, x, y, size, w, col, 0); return y + lead; }
    float ease(String id, float to) { Float v = anim.get(id); float o = v == null ? to : v; if (Math.abs(o - to) > .002f) { o += (to - o) * (1 - (float) Math.exp(-dt * 16)); busy = true; } else o = to; anim.put(id, o); return o; }
    boolean in(float X, float Y, float w, float h) { return x >= X && x <= X + w && y >= Y && y <= Y + h; } boolean in0(float X, float Y, float w, float h) { return x0 >= X && x0 <= X + w && y0 >= Y && y0 <= Y + h; }
    boolean clipOn; float cT, cB;
    private boolean vis(float Y, float h) { return !clipOn || y0 >= cT && y0 <= cB; }
    /** an invisible button; true at the moment it is let go */
    boolean tap(String id, float X, float Y, float w, float h) { if (hit && in(X, Y, w, h) && vis(Y, h) && hot.isEmpty()) hot = id; if (up && hot.equals(id) && !moved && in(X - 20, Y - 20, w + 40, h + 40)) { tick.run(); return true; } return false; }
    boolean held(String id) { return down && hot.equals(id) && !moved; }
    /** st: 0 quiet, 1 strong (accent), 2 danger */
    boolean btn(String id, String ic, String s, float X, float Y, float w, float h, int style) {
        boolean t = tap(id, X, Y, w, h); float e = ease(id, held(id) ? 1 : 0), rad = Math.min(h / 2, 26); int a = style == 2 ? RED : acc; c.save(); c.scale(1 - .03f * e, 1 - .03f * e, X + w / 2, Y + h / 2);
        if (style == 1) { c.save(); c.scale(1, h * 1.5f / w, X + w / 2, Y + h / 2); glow(X + w / 2, Y + h / 2, w * .62f, al(a, .22f + .14f * e)); c.restore(); grad(X, Y, w, h, rad, mix(a, 0xFFFFFFFF, .16f), mix(a, 0xFF000000, .16f)); ro(X, Y, w, h, rad, 0x55FFFFFF, 2); } else { rr(X, Y, w, h, rad, al(0xFFFFFFFF, .07f + .09f * e)); ro(X, Y, w, h, rad, al(style == 2 ? RED : 0xFFFFFFFF, style == 2 ? .55f : .13f), 2); }
        int fg = style == 1 ? 0xFF140C02 : style == 2 ? RED : TX; float sz = Math.min(h * .40f, 46), is = ic == null ? 0 : sz * 1.15f, l = s == null ? 0 : Math.min(width(s, sz, 2), w - is - (ic == null ? 30 : 60)), g = ic != null && s != null ? sz * .36f : 0, bx = X + (w - is - g - l) / 2; if (ic != null) icon(ic, bx + is / 2, Y + h / 2, is, fg); if (s != null) fit(s, bx + is + g, Y + h / 2 + sz * .33f, sz, 2, fg, 0, l + 1); c.restore(); return t;
    }
    boolean toggle(String id, String s, boolean v, float X, float Y, float w) { boolean t = tap(id, X, Y, w, 84); float e = ease(id, v ? 1 : 0); rr(X, Y, w, 84, 22, 0x0DFFFFFF); fit(s, X + 30, Y + 54, 36, 1, TX, 0, w - 180); float tx = X + w - 128; rr(tx, Y + 20, 98, 44, 22, mix(0xFF2B2D31, acc, e)); c.drawCircle(tx + 22 + 54 * e, Y + 42, 17, fill(mix(0xFF9DA0A6, 0xFF140C02, e))); return t ? !v : v; }
    float slider(String id, String s, float v, float a, float b, float X, float Y, float w, String val) {
        rr(X, Y, w, 108, 22, 0x0DFFFFFF); fit(s, X + 30, Y + 45, 34, 1, TX, 0, w - 220); text(val, X + w - 30, Y + 45, 36, 2, acc, 2); float l = X + 34, n = w - 68, ty = Y + 78; if (hit && in(X, Y + 8, w, 100) && vis(Y, 108) && hot.isEmpty()) hot = id;
        if (down && hot.equals(id)) { boolean side = Math.abs(x - x0) > Math.abs(y - y0) * 1.1f && Math.abs(x - x0) > 10 || Math.abs(y0 - ty) < 34 && Math.abs(y - y0) < 24; if (side || grab) { grab = true; v = a + (b - a) * Math.max(0, Math.min(1, (x - l) / n)); } }
        float t = (v - a) / (b - a); rr(l, ty - 5, n, 10, 5, 0xFF2B2D31); rr(l, ty - 5, n * t, 10, 5, acc); glow(l + n * t, ty, 44, al(acc, .30f)); c.drawCircle(l + n * t, ty, 19, fill(0xFFF2F2F0)); c.drawCircle(l + n * t, ty, 8, fill(acc)); return v;
    }
    boolean grab;
    int pick(String id, String s, int v, String[] o, float X, float Y, float w) {
        rr(X, Y, w, 108, 22, 0x0DFFFFFF); float lw = s == null ? 0 : Math.min(w * .34f, width(s, 34, 1) + 50); if (s != null) fit(s, X + 30, Y + 65, 34, 1, TX, 0, lw - 40); float bx = X + lw + 14, bw = (w - lw - 28) / o.length; rr(bx, Y + 16, bw * o.length, 76, 20, 0xFF191A1D); float e = ease(id, v); rr(bx + bw * e + 4, Y + 20, bw - 8, 68, 17, acc);
        for (int i = 0; i < o.length; i++) { if (tap(id + i, bx + bw * i, Y + 10, bw, 88)) v = i; fit(o[i], bx + bw * (i + .5f), Y + 66, 32, 2, Math.abs(e - i) < .5f ? 0xFF140C02 : DIM, 1, bw - 22); } return v;
    }
    /** a list that is pulled up and down; gives back the shift. Call end() after drawing what is inside. */
    float list(String id, float X, float Y, float w, float h, float content) {
        Float o = scroll.get(id); float s = o == null ? 0 : o; if (hit && in(X, Y, w, h)) drag = id; if (down && id.equals(drag) && !grab && Math.abs(y - y0) > 16) { moved = true; s += y - ly; } float lo = Math.min(0, h - content); s = Math.max(lo, Math.min(0, s)); scroll.put(id, s); c.save(); c.clipRect(X, Y, X + w, Y + h); clipOn = true; cT = Y; cB = Y + h;
        if (content > h) { float bh = h * h / content; rr(X + w - 8, Y + (h - bh) * (lo == 0 ? 0 : s / lo), 6, bh, 3, 0x33FFFFFF); } return s;
    }
    String drag = ""; void end() { c.restore(); clipOn = false; }
    void back(int kind, Bitmap pic) {
        if (kind == 3 && pic != null) { float s = Math.max(W / pic.getWidth(), H / pic.getHeight()); mx.setScale(s, s); mx.postTranslate((W - pic.getWidth() * s) / 2, (H - pic.getHeight() * s) / 2); c.drawBitmap(pic, mx, fill(0xFFFFFFFF)); c.drawRect(0, 0, W, H, fill(0x80000000)); return; }
        if (kind == 2) { c.drawColor(0xFF000000); return; } p.setColor(0xFFFFFFFF); c.drawRect(0, 0, W, H, shade(kind == 1 ? carbon : asphalt, 1)); c.drawRect(0, 0, W, H, shade(new RadialGradient(W / 2, H * .35f, W * .62f, new int[]{0x00000000, 0xB0000000}, null, Shader.TileMode.CLAMP), 1)); p.setShader(null);
    }
}
