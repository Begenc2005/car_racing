package com.meridianrush.pad;
import org.json.*; import java.util.*;
/** One layout with all its driving settings. Places are fractions of the screen, sizes are fractions of its height, so a layout fits every phone. */
final class Prof {
    static final int BTN = 0, WHEEL = 1, SLIDE = 2, STICK = 3, GAS = 4, BRAKE = 5, LOOK = 6, DASH = 7, TILT = 8, SHIFT = 9, HAND = 10, LIGHTS = 11, NITRO = 12, INFO = 13, COMBO = 14;
    static final String[] KIND = {"w_btn","w_wheel","w_slide","w_stick","w_gas","w_brake","w_look","w_dash","w_tilt","w_shift","w_hand","w_lights","w_nitro","w_info","w_combo"}, KICO = {"touch","wheel","slider","stick","pedal","brk","eye","dash","tilt","gup","drift","star","nitro","flag","cr_up"};
    static final class W implements Cloneable {
        int t, shape, mode, col = -1; float x, y, w, h, rot, a = 1; String act = "", label = "";      // mode: 0 hold, 1 latch, 2 pulse
        W() { } W(int t, float x, float y, float w, float h) { this.t = t; this.x = x; this.y = y; this.w = w; this.h = h; }
        static W b(String act, float x, float y, float s) { W q = new W(BTN, x, y, s, s); q.act = act; return q; }
        W sh(int s) { shape = s; return this; } W sz(float w, float h) { this.w = w; this.h = h; return this; } W md(int m) { mode = m; return this; } W cl(int c) { col = c; return this; }
        W copy() { try { return (W) clone(); } catch (CloneNotSupportedException e) { return null; } }
        JSONObject js() throws JSONException { return new JSONObject().put("t", t).put("x", r(x)).put("y", r(y)).put("w", r(w)).put("h", r(h)).put("r", r(rot)).put("a", r(a)).put("s", shape).put("m", mode).put("c", col).put("k", act).put("l", label); }
        static double r(float v) { return Math.round(v * 10000) / 10000.0; }
        static W of(JSONObject j) { W q = new W(Math.max(0, Math.min(COMBO, j.optInt("t"))), f(j, "x", .5f), f(j, "y", .5f), f(j, "w", .15f), f(j, "h", .15f)); q.rot = f(j, "r", 0); q.a = f(j, "a", 1); q.shape = j.optInt("s"); q.mode = j.optInt("m"); q.col = j.optInt("c", -1); q.act = j.optString("k"); q.label = j.optString("l"); return q; }
    }
    static float f(JSONObject j, String k, float d) { return (float) j.optDouble(k, d); }
    String id = UUID.randomUUID().toString().substring(0, 8), name = ""; boolean own; final ArrayList<W> ws = new ArrayList<>();
    // steering
    boolean tilt; float range = 42, dead = .03f, curve = 1.25f, smooth = .25f, wheelDeg = 200, back = .8f; boolean invert; 
    // pedals
    float pedCurve = 1.2f; int auto; boolean pitch; float pitchRange = 25;   // auto: 0 none, 1 throttle held for you; pitch: lean the phone for gas and brake
    // shortcuts
    String volUp = "gup", volDn = "gdn", shake = "", flickL = "", flickR = ""; boolean glide = true;
    // feel
    float hap = .8f, engine = .25f, crash = 1; boolean click;
    // look
    int theme, style, back_ = 0; float glass = .9f; boolean carColor, mph, labels = true; int rate = 120;
    Prof copy() { try { Prof p = of(js()); p.id = UUID.randomUUID().toString().substring(0, 8); return p; } catch (JSONException e) { return this; } }
    JSONObject js() throws JSONException {
        JSONArray a = new JSONArray(); for (W w : ws) a.put(w.js());
        return new JSONObject().put("mrpad", 1).put("id", id).put("name", name).put("own", own).put("ws", a).put("tilt", tilt).put("range", range).put("dead", dead).put("curve", curve).put("smooth", smooth).put("wheelDeg", wheelDeg).put("back", back).put("invert", invert)
            .put("pedCurve", pedCurve).put("auto", auto).put("pitch", pitch).put("pitchRange", pitchRange).put("volUp", volUp).put("volDn", volDn).put("shake", shake).put("flickL", flickL).put("flickR", flickR).put("glide", glide).put("hap", hap).put("engine", engine).put("crash", crash).put("click", click)
            .put("theme", theme).put("style", style).put("bg", back_).put("glass", glass).put("carColor", carColor).put("mph", mph).put("labels", labels).put("rate", rate);
    }
    static Prof of(JSONObject j) throws JSONException {
        if (j.optInt("mrpad") != 1) throw new JSONException("not a pad layout"); Prof p = new Prof(); p.id = j.optString("id", p.id); p.name = j.optString("name"); p.own = j.optBoolean("own"); JSONArray a = j.getJSONArray("ws"); for (int i = 0; i < a.length() && i < 60; i++) p.ws.add(W.of(a.getJSONObject(i)));
        p.tilt = j.optBoolean("tilt"); p.range = f(j, "range", 42); p.dead = f(j, "dead", .03f); p.curve = f(j, "curve", 1.25f); p.smooth = f(j, "smooth", .25f); p.wheelDeg = f(j, "wheelDeg", 200); p.back = f(j, "back", .8f); p.invert = j.optBoolean("invert"); p.pedCurve = f(j, "pedCurve", 1.2f); p.auto = j.optInt("auto"); p.pitch = j.optBoolean("pitch"); p.pitchRange = f(j, "pitchRange", 25);
        p.volUp = j.optString("volUp"); p.volDn = j.optString("volDn"); p.shake = j.optString("shake"); p.flickL = j.optString("flickL"); p.flickR = j.optString("flickR"); p.glide = j.optBoolean("glide", true); p.hap = f(j, "hap", .8f); p.engine = f(j, "engine", .25f); p.crash = f(j, "crash", 1); p.click = j.optBoolean("click");
        p.theme = j.optInt("theme"); p.style = j.optInt("style"); p.back_ = j.optInt("bg"); p.glass = f(j, "glass", .9f); p.carColor = j.optBoolean("carColor"); p.mph = j.optBoolean("mph"); p.labels = j.optBoolean("labels", true); p.rate = j.optInt("rate", 120); return p;
    }
    private Prof add(W... a) { ws.addAll(Arrays.asList(a)); return this; } private static W w(int t, float x, float y, float w, float h) { return new W(t, x, y, w, h); }
    private Prof top(boolean dash) {
        add(W.b("pause", .955f, .085f, .095f), W.b("cam", .885f, .085f, .095f), W.b("rewind", .815f, .085f, .095f), W.b("reset", .745f, .085f, .095f));
        add(W.b("lamps", .045f, .085f, .095f), W.b("horn", .115f, .085f, .095f), W.b("sig_l", .185f, .085f, .095f).sz(.095f, .095f), W.b("sig_r", .255f, .085f, .095f)); return dash ? add(w(LIGHTS, .5f, .05f, .62f, .045f)) : this;
    }
    /** the layouts that come with the app */
    static ArrayList<Prof> stock() {
        ArrayList<Prof> o = new ArrayList<>(); Prof p;
        p = new Prof(); p.id = "s_tilt"; p.name = "@p_tilt"; p.tilt = true; p.top(true); p.add(w(DASH, .5f, .40f, .80f, .56f), w(TILT, .5f, .80f, .74f, .07f), w(BRAKE, .125f, .62f, .46f, .50f), w(GAS, .895f, .60f, .29f, .66f), W.b("nitro", .765f, .76f, .20f).cl(0), W.b("drift", .765f, .47f, .17f), W.b("gup", .285f, .47f, .15f), W.b("gdn", .285f, .72f, .15f), w(NITRO, .5f, .92f, .74f, .035f)); o.add(p);
        p = new Prof(); p.id = "s_wheel"; p.name = "@p_wheel"; p.top(true); p.add(w(WHEEL, .225f, .60f, .76f, .76f), w(DASH, .565f, .36f, .62f, .44f), w(BRAKE, .755f, .76f, .36f, .38f), w(GAS, .925f, .63f, .25f, .62f), W.b("nitro", .785f, .375f, .17f).cl(0), W.b("drift", .625f, .80f, .17f), W.b("gup", .535f, .72f, .14f), W.b("gdn", .455f, .84f, .14f)); o.add(p);
        p = new Prof(); p.id = "s_slide"; p.name = "@p_slide"; p.top(true); p.add(w(SLIDE, .195f, .77f, .72f, .30f), w(DASH, .5f, .38f, .76f, .52f), w(COMBO, .90f, .60f, .30f, .70f), W.b("nitro", .765f, .78f, .19f).cl(0), W.b("drift", .765f, .50f, .16f), W.b("gup", .135f, .44f, .14f), W.b("gdn", .245f, .44f, .14f), w(NITRO, .5f, .74f, .46f, .04f)); o.add(p);
        p = new Prof(); p.id = "s_keys"; p.name = "@p_keys"; p.top(true); p.add(W.b("left", .085f, .70f, .30f).sz(.30f, .40f).sh(1), W.b("right", .245f, .70f, .30f).sz(.30f, .40f).sh(1), w(DASH, .5f, .42f, .78f, .54f), W.b("brk", .765f, .74f, .26f).sz(.25f, .34f).sh(1), W.b("acc", .91f, .66f, .28f).sz(.28f, .50f).sh(1), W.b("nitro", .765f, .42f, .18f).cl(0), W.b("drift", .375f, .84f, .16f), w(NITRO, .55f, .88f, .46f, .04f)); o.add(p);
        p = new Prof(); p.id = "s_stick"; p.name = "@p_stick"; p.top(true); p.add(w(STICK, .17f, .62f, .56f, .56f), w(DASH, .5f, .38f, .74f, .48f), w(BRAKE, .765f, .76f, .33f, .36f), w(GAS, .92f, .64f, .26f, .60f), W.b("nitro", .765f, .41f, .18f).cl(0), W.b("drift", .375f, .84f, .16f), w(LOOK, .55f, .83f, .44f, .22f)); o.add(p);
        p = new Prof(); p.id = "s_one"; p.name = "@p_one"; p.tilt = true; p.auto = 1; p.shake = "rewind"; p.volUp = "nitro"; p.volDn = "drift"; p.add(w(LIGHTS, .5f, .05f, .62f, .045f), w(DASH, .42f, .45f, 1.02f, .70f), w(TILT, .42f, .90f, .74f, .06f), w(BRAKE, .865f, .72f, .48f, .46f), W.b("nitro", .865f, .30f, .24f).cl(0), W.b("pause", .06f, .09f, .11f)); o.add(p);
        p = new Prof(); p.id = "s_off"; p.name = "@p_off"; p.tilt = true; p.range = 55; p.curve = 1.5f; p.style = 1; p.top(false); p.add(w(DASH, .5f, .34f, .64f, .44f), w(TILT, .5f, .62f, .60f, .06f), w(BRAKE, .115f, .70f, .40f, .42f), w(GAS, .90f, .64f, .27f, .62f), w(HAND, .765f, .60f, .15f, .56f), W.b("mode", .29f, .80f, .17f), W.b("height", .395f, .80f, .17f), W.b("air", .5f, .80f, .17f), W.b("winch", .605f, .80f, .17f), W.b("gup", .285f, .36f, .14f), W.b("gdn", .285f, .55f, .14f)); o.add(p);
        p = new Prof(); p.id = "s_sim"; p.name = "@p_sim"; p.wheelDeg = 450; p.curve = 1; p.style = 1; p.add(w(LIGHTS, .5f, .045f, .9f, .045f), w(WHEEL, .30f, .57f, .82f, .82f), w(SHIFT, .555f, .70f, .17f, .46f), w(HAND, .645f, .70f, .15f, .46f), w(BRAKE, .775f, .77f, .33f, .36f), w(GAS, .93f, .70f, .23f, .52f), w(DASH, .605f, .27f, .48f, .33f),
            W.b("lamps", .775f, .17f, .11f), W.b("beam", .835f, .17f, .11f), W.b("wiper", .895f, .17f, .11f), W.b("pause", .955f, .17f, .11f), W.b("horn", .775f, .34f, .11f), W.b("cam", .835f, .34f, .11f), W.b("look", .895f, .34f, .11f), W.b("rewind", .955f, .34f, .11f), W.b("sig_l", .05f, .15f, .11f), W.b("sig_r", .05f, .31f, .11f), W.b("hazard", .05f, .47f, .11f), W.b("reset", .05f, .90f, .11f)); o.add(p);
        return o;
    }
    String title() { return name.startsWith("@") ? T.t(name.substring(1)) : name; }
}
