package com.meridianrush.pad;
import android.content.*; import java.util.*; import org.json.*;
final class Store {
    final SharedPreferences s; final ArrayList<Prof> all = new ArrayList<>();
    Store(Context c) { s = c.getSharedPreferences("pad", 0); int l = s.getInt("lang", -1); if (l >= 0) T.lang = l; else T.auto(Locale.getDefault().getLanguage()); HashMap<String, Prof> m = new HashMap<>(); ArrayList<Prof> mine = new ArrayList<>(); try { JSONArray a = new JSONArray(s.getString("profs", "[]")); for (int i = 0; i < a.length(); i++) { Prof p = Prof.of(a.getJSONObject(i)); if (p.own) mine.add(p); else m.put(p.id, p); } } catch (JSONException e) { } for (Prof p : Prof.stock()) all.add(m.containsKey(p.id) ? m.get(p.id) : p); all.addAll(mine); }
    Prof cur() { String i = s.getString("cur", ""); for (Prof p : all) if (p.id.equals(i)) return p; return all.get(0); } int mine() { int n = 0; for (Prof p : all) if (p.own) n++; return n; }
    void save(Prof c) { JSONArray a = new JSONArray(); try { for (Prof p : all) a.put(p.js()); } catch (JSONException e) { return; } s.edit().putString("profs", a.toString()).putString("cur", c.id).apply(); }
    void lang(int l) { s.edit().putInt("lang", l).apply(); } void last(String h) { s.edit().putString("host", h).apply(); } String last() { return s.getString("host", ""); } void pic(String u) { s.edit().putString("pic", u).apply(); } String pic() { return s.getString("pic", ""); }
    void zero(Motion m) { s.edit().putFloat("zr", m.zeroRoll).putFloat("zp", m.zeroPitch).apply(); } void load(Motion m) { m.zeroRoll = s.getFloat("zr", 0); m.zeroPitch = s.getFloat("zp", 35); }
    long uid() { long v = s.getLong("uid", 0); if (v == 0) { v = new java.security.SecureRandom().nextLong() | 1; s.edit().putLong("uid", v).apply(); } return v; }
}
