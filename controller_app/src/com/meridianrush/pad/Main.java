package com.meridianrush.pad;
import android.app.*; import android.content.*; import android.content.pm.*; import android.graphics.*; import android.net.Uri; import android.net.wifi.WifiManager; import android.os.*; import android.view.*; import android.widget.EditText; import java.io.InputStream; import java.util.function.Consumer;
public final class Main extends Activity implements Stage.Host {
    Stage s; Runnable after; WifiManager.MulticastLock ml; WifiManager.WifiLock wl; boolean tried;
    @Override protected void onCreate(Bundle b) {
        super.onCreate(b); Window w = getWindow(); w.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON); if (Build.VERSION.SDK_INT >= 28) { WindowManager.LayoutParams p = w.getAttributes(); p.layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES; w.setAttributes(p); }
        s = new Stage(this, this); setContentView(s); s.db.load(s.mo); s.mo.sync = s.pad::mix; s.setOnApplyWindowInsetsListener((v, i) -> { if (Build.VERSION.SDK_INT >= 28 && i.getDisplayCutout() != null) { s.padL = i.getDisplayCutout().getSafeInsetLeft(); s.padR = i.getDisplayCutout().getSafeInsetRight(); } return i; });
        try { WifiManager m = (WifiManager) getApplicationContext().getSystemService(WIFI_SERVICE); ml = m.createMulticastLock("pad"); ml.setReferenceCounted(false); wl = m.createWifiLock(Build.VERSION.SDK_INT >= 29 ? WifiManager.WIFI_MODE_FULL_LOW_LATENCY : WifiManager.WIFI_MODE_FULL_HIGH_PERF, "pad"); wl.setReferenceCounted(false); } catch (RuntimeException e) { }
        load(); intent(getIntent()); if (Build.VERSION.SDK_INT >= 33) getOnBackInvokedDispatcher().registerOnBackInvokedCallback(0, () -> { if (!s.onBack()) finish(); });
    }
    @Override protected void onNewIntent(Intent i) { super.onNewIntent(i); intent(i); }
    void intent(Intent i) { if (i != null && Intent.ACTION_SEND.equals(i.getAction()) && i.getStringExtra(Intent.EXTRA_TEXT) != null) { s.imp(i.getStringExtra(Intent.EXTRA_TEXT)); i.setAction(""); } }
    @Override protected void onResume() { super.onResume(); immersive(); try { ml.acquire(); wl.acquire(); } catch (RuntimeException e) { } if (s.hid == null || s.hid.st == Hid.OFF) { s.net(); s.h.postDelayed(this::again, 1500); } if (s.scr == Stage.PAD) s.mo.start(); rot(); battery(); }
    /** the last computer is joined by itself as soon as it is seen */
    void again() { if (s.link == null || s.link.st != Link.IDLE || s.db.last().isEmpty() || isFinishing()) return; synchronized (s.link.hosts) { for (Link.Host h : s.link.hosts.values()) if (h.id.equals(s.db.last())) { s.link.connect(h); return; } } s.h.postDelayed(this::again, 2000); }
    void battery() { BatteryManager m = (BatteryManager) getSystemService(BATTERY_SERVICE); if (m != null && s.link != null) s.link.battery = m.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY); s.h.removeCallbacks(bt); s.h.postDelayed(bt, 30000); } final Runnable bt = this::battery;
    @Override protected void onPause() { super.onPause(); s.in.clear(); s.pad.bits = 0; s.mo.stop(); s.h.removeCallbacks(bt); s.db.save(s.cur); try { ml.release(); wl.release(); } catch (RuntimeException e) { } }
    @Override protected void onDestroy() { if (s.link != null) s.link.stop(); if (s.hid != null) s.hid.stop(); super.onDestroy(); }
    void rot() { s.mo.rotation = getWindowManager().getDefaultDisplay().getRotation(); }
    @Override public void onConfigurationChanged(android.content.res.Configuration c) { super.onConfigurationChanged(c); rot(); }
    @Override public void onWindowFocusChanged(boolean f) { super.onWindowFocusChanged(f); if (f) immersive(); }
    void immersive() { getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_LAYOUT_STABLE | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION); }
    @Override public boolean dispatchKeyEvent(KeyEvent e) { int k = e.getKeyCode(); if (s.scr == Stage.PAD && (k == KeyEvent.KEYCODE_VOLUME_UP || k == KeyEvent.KEYCODE_VOLUME_DOWN)) { String a = k == KeyEvent.KEYCODE_VOLUME_UP ? s.cur.volUp : s.cur.volDn; if (!a.isEmpty()) { if (e.getRepeatCount() == 0) s.pad.key(a, e.getAction() == KeyEvent.ACTION_DOWN); return true; } } return super.dispatchKeyEvent(e); }
    @Override public void onBackPressed() { if (!s.onBack()) super.onBackPressed(); }
    // ---- what the screens ask of the system
    @Override public void keep(boolean drive) { setRequestedOrientation(drive ? ActivityInfo.SCREEN_ORIENTATION_LOCKED : ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE); rot(); }
    @Override public void sound(boolean on) { }
    @Override public void tether() { try { startActivity(new Intent().setClassName("com.android.settings", "com.android.settings.TetherSettings").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); } catch (RuntimeException e) { try { startActivity(new Intent(android.provider.Settings.ACTION_WIRELESS_SETTINGS)); } catch (RuntimeException f) { } } }
    static final String[] P31 = {"android.permission.BLUETOOTH_CONNECT", "android.permission.BLUETOOTH_ADVERTISE"};
    @Override public boolean allowed() { if (Build.VERSION.SDK_INT < 31) return true; for (String p : P31) if (checkSelfPermission(p) != PackageManager.PERMISSION_GRANTED) return false; return true; }
    @Override public void perms(Runnable ok) { if (allowed()) { ok.run(); return; } after = ok; requestPermissions(P31, 1); }
    @Override public void onRequestPermissionsResult(int c, String[] p, int[] r) { if (allowed() && after != null) after.run(); after = null; s.invalidate(); }
    @Override public void visible() { try { startActivity(new Intent(android.bluetooth.BluetoothAdapter.ACTION_REQUEST_DISCOVERABLE).putExtra(android.bluetooth.BluetoothAdapter.EXTRA_DISCOVERABLE_DURATION, 180)); } catch (RuntimeException e) { } }
    @Override public void share(String t) { startActivity(Intent.createChooser(new Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, t), null)); }
    @Override public void ask(String title, String text, Consumer<String> ok) { EditText e = new EditText(this); e.setText(text); e.setSelectAllOnFocus(true); e.setMaxLines(4); new AlertDialog.Builder(this, android.R.style.Theme_Material_Dialog_Alert).setTitle(title).setView(e).setPositiveButton(T.t("ok"), (d, i) -> ok.accept(e.getText().toString())).setNegativeButton(T.t("cancel"), null).show(); }
    @Override public void confirm(String q, Runnable ok) { new AlertDialog.Builder(this, android.R.style.Theme_Material_Dialog_Alert).setMessage(q).setPositiveButton(T.t("yes"), (d, i) -> { ok.run(); s.invalidate(); }).setNegativeButton(T.t("cancel"), null).show(); }
    @Override public void picture() { try { startActivityForResult(new Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("image/*"), 7); } catch (RuntimeException e) { } }
    @Override protected void onActivityResult(int q, int r, Intent d) { super.onActivityResult(q, r, d); if (q == 7 && r == RESULT_OK && d != null && d.getData() != null) { try { getContentResolver().takePersistableUriPermission(d.getData(), Intent.FLAG_GRANT_READ_URI_PERMISSION); } catch (RuntimeException e) { } s.db.pic(d.getData().toString()); load(); } }
    void load() { String u = s.db.pic(); if (u.isEmpty()) return; try { BitmapFactory.Options o = new BitmapFactory.Options(); o.inJustDecodeBounds = true; try (InputStream i = getContentResolver().openInputStream(Uri.parse(u))) { BitmapFactory.decodeStream(i, null, o); } int k = 1; while (o.outWidth / (k * 2) >= 1600) k *= 2; BitmapFactory.Options b = new BitmapFactory.Options(); b.inSampleSize = k; try (InputStream i = getContentResolver().openInputStream(Uri.parse(u))) { s.pic = BitmapFactory.decodeStream(i, null, b); } } catch (Exception e) { s.pic = null; } }
}
