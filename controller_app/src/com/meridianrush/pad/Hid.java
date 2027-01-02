package com.meridianrush.pad;
import android.annotation.SuppressLint; import android.bluetooth.*; import android.bluetooth.le.*; import android.content.Context; import android.os.*; import java.util.*; import java.util.concurrent.Executors;
/** The phone as a real Bluetooth gamepad: 24 buttons, a hat, two sticks, two analogue pedals. Works with any game, without this one's help. */
@SuppressLint("MissingPermission")
final class Hid {
    /** report 1: X Y Z Rz (16 bit sticks), Rx Ry (16 bit pedals), hat + 24 buttons */
    static final byte[] MAP = b(0x05,0x01, 0x09,0x05, 0xA1,0x01, 0x85,0x01, 0x05,0x01, 0x09,0x30, 0x09,0x31, 0x09,0x32, 0x09,0x35, 0x16,0x01,0x80, 0x26,0xFF,0x7F, 0x75,0x10, 0x95,0x04, 0x81,0x02,
        0x09,0x33, 0x09,0x34, 0x15,0x00, 0x26,0xFF,0x7F, 0x75,0x10, 0x95,0x02, 0x81,0x02, 0x09,0x39, 0x15,0x01, 0x25,0x08, 0x35,0x00, 0x46,0x3B,0x01, 0x65,0x14, 0x75,0x04, 0x95,0x01, 0x81,0x42, 0x65,0x00, 0x75,0x04, 0x95,0x01, 0x81,0x03,
        0x05,0x09, 0x19,0x01, 0x29,0x18, 0x15,0x00, 0x25,0x01, 0x75,0x01, 0x95,0x18, 0x81,0x02, 0xC0);
    static byte[] b(int... v) { byte[] r = new byte[v.length]; for (int i = 0; i < v.length; i++) r[i] = (byte) v[i]; return r; }
    /** action bit to gamepad button (0 = none); directions go to the hat */
    static final int[] BTN = new int[32]; static { int[][] m = {{5,1},{28,1},{29,2},{4,3},{6,4},{9,5},{8,7},{26,8},{24,9},{7,10},{14,11},{15,12},{16,13},{17,14},{18,15},{25,16},{19,17},{20,18},{21,19},{22,20},{23,21},{27,24}}; for (int[] q : m) BTN[q[0]] = q[1]; }
    static byte[] report(In in) {
        int k = in.buttons, bt = 0; for (int i = 0; i < 32; i++) if ((k >>> i & 1) != 0 && BTN[i] > 0) bt |= 1 << (BTN[i] - 1);
        boolean u = (k & (1 << 30 | 1 << 10)) != 0, d = (k & (1 << 31 | 1 << 11)) != 0, l = (k & (4 | 1 << 13)) != 0, r = (k & (8 | 1 << 12)) != 0; int h = u ? (r ? 2 : l ? 8 : 1) : d ? (r ? 4 : l ? 6 : 5) : r ? 3 : l ? 7 : 0;
        int[] v = {Math.round(c(in.steer, -1) * 32767), 0, Math.round(c(in.lookX, -1) * 32767), Math.round(c(in.lookY, -1) * 32767), Math.round(c(in.brk, 0) * 32767), Math.round(c(in.thr, 0) * 32767)}; byte[] o = new byte[16]; for (int i = 0; i < 6; i++) { o[i * 2] = (byte) v[i]; o[i * 2 + 1] = (byte) (v[i] >> 8); } o[12] = (byte) h; o[13] = (byte) bt; o[14] = (byte) (bt >> 8); o[15] = (byte) (bt >> 16); return o;
    }
    static float c(float v, float lo) { return Math.max(lo, Math.min(1, v)); }
    static final int OFF = 0, NO_BT = 1, NO_SUPPORT = 2, READY = 3, CONNECTING = 4, ON = 5, FAILED = 6;
    final Context c; final In in; volatile int st; volatile String host = ""; volatile boolean ble; BluetoothAdapter ad; volatile boolean alive; byte[] last;
    Hid(Context c, In in) { this.c = c; this.in = in; BluetoothManager m = (BluetoothManager) c.getSystemService(Context.BLUETOOTH_SERVICE); ad = m == null ? null : m.getAdapter(); }
    void start(boolean le) { stop(); ble = le; host = ""; if (ad == null) { st = NO_SUPPORT; return; } try { if (!ad.isEnabled()) { st = NO_BT; return; } alive = true; if (le) startLe(); else startClassic(); } catch (SecurityException e) { st = FAILED; alive = false; } catch (RuntimeException e) { st = FAILED; alive = false; } }
    void stop() { alive = false; try { if (hd != null) { if (dev != null) hd.disconnect(dev); hd.unregisterApp(); ad.closeProfileProxy(BluetoothProfile.HID_DEVICE, hd); } if (adv != null) adv.stopAdvertising(ac); if (gs != null) { if (dev != null) gs.cancelConnection(dev); gs.close(); } } catch (RuntimeException e) { } hd = null; adv = null; gs = null; dev = null; st = OFF; }
    private void pump() { Thread t = new Thread(() -> { long force = 0; while (alive) { byte[] r = report(in); long n = System.nanoTime(); if (st == ON && dev != null && (!Arrays.equals(r, last) || n - force > 500000000L)) { last = r; force = n; try { if (ble) leSend(r); else if (hd != null) hd.sendReport(dev, 1, r); } catch (RuntimeException e) { } } try { Thread.sleep(8); } catch (InterruptedException e) { } } }, "pad-hid"); t.setDaemon(true); t.setPriority(Thread.MAX_PRIORITY); t.start(); }
    // ---- classic Bluetooth (Android 9 and newer)
    BluetoothHidDevice hd; volatile BluetoothDevice dev;
    private void startClassic() {
        if (Build.VERSION.SDK_INT < 28) { st = NO_SUPPORT; return; } st = CONNECTING;
        boolean ok = ad.getProfileProxy(c, new BluetoothProfile.ServiceListener() {
            @Override public void onServiceDisconnected(int p) { st = FAILED; }
            @Override public void onServiceConnected(int p, BluetoothProfile x) {
                if (!alive) return; hd = (BluetoothHidDevice) x; BluetoothHidDeviceAppSdpSettings sdp = new BluetoothHidDeviceAppSdpSettings("Meridian Pad", "Game controller", "Meridian Rush", (byte) 0x08, MAP);
                BluetoothHidDeviceAppQosSettings q = new BluetoothHidDeviceAppQosSettings(BluetoothHidDeviceAppQosSettings.SERVICE_BEST_EFFORT, 800, 9, 0, 11250, BluetoothHidDeviceAppQosSettings.MAX);
                try { if (!hd.registerApp(sdp, null, q, Executors.newSingleThreadExecutor(), new BluetoothHidDevice.Callback() {
                    @Override public void onAppStatusChanged(BluetoothDevice d, boolean reg) { st = reg ? READY : st == OFF ? OFF : FAILED; if (reg && d != null && d.getBondState() == BluetoothDevice.BOND_BONDED) hd.connect(d); }
                    @Override public void onConnectionStateChanged(BluetoothDevice d, int s) { if (s == BluetoothProfile.STATE_CONNECTED) { dev = d; host = nm(d); last = null; st = ON; } else if (s == BluetoothProfile.STATE_CONNECTING) st = CONNECTING; else { dev = null; if (st != OFF) st = READY; } }
                    @Override public void onGetReport(BluetoothDevice d, byte type, byte id, int n) { hd.replyReport(d, type, id, report(in)); }
                })) st = FAILED; } catch (RuntimeException e) { st = FAILED; }
            }
        }, BluetoothProfile.HID_DEVICE); if (!ok) st = NO_SUPPORT; else pump();
    }
    String nm(BluetoothDevice d) { try { String n = d.getName(); return n == null ? d.getAddress() : n; } catch (SecurityException e) { return ""; } }
    List<BluetoothDevice> bonded() { ArrayList<BluetoothDevice> o = new ArrayList<>(); try { if (ad != null) for (BluetoothDevice d : ad.getBondedDevices()) { BluetoothClass k = d.getBluetoothClass(); if (k == null || k.getMajorDeviceClass() == BluetoothClass.Device.Major.COMPUTER || k.getMajorDeviceClass() == BluetoothClass.Device.Major.UNCATEGORIZED) o.add(d); } } catch (RuntimeException e) { } return o; }
    void connect(BluetoothDevice d) { try { if (!ble && hd != null) { st = CONNECTING; hd.connect(d); } } catch (RuntimeException e) { st = FAILED; } }
    // ---- Bluetooth Low Energy: HID over GATT
    static UUID u(int s) { return new UUID(0x0000000000001000L | ((long) s << 32), 0x800000805F9B34FBL); }
    BluetoothGattServer gs; BluetoothLeAdvertiser adv; BluetoothGattCharacteristic rep; volatile boolean sub; final ArrayDeque<BluetoothGattService> todo = new ArrayDeque<>();
    final AdvertiseCallback ac = new AdvertiseCallback() { @Override public void onStartSuccess(AdvertiseSettings s) { if (st == CONNECTING) st = READY; } @Override public void onStartFailure(int e) { st = e == ADVERTISE_FAILED_FEATURE_UNSUPPORTED ? NO_SUPPORT : FAILED; } };
    private static BluetoothGattCharacteristic ch(int id, int prop, int perm, byte[] v) { BluetoothGattCharacteristic x = new BluetoothGattCharacteristic(u(id), prop, perm); x.setValue(v); return x; }
    private void startLe() {
        adv = ad.getBluetoothLeAdvertiser(); if (adv == null) { st = NO_SUPPORT; return; } st = CONNECTING; sub = false; int R = BluetoothGattCharacteristic.PROPERTY_READ, N = BluetoothGattCharacteristic.PROPERTY_NOTIFY, WN = BluetoothGattCharacteristic.PROPERTY_WRITE_NO_RESPONSE, RE = BluetoothGattCharacteristic.PERMISSION_READ_ENCRYPTED, WE = BluetoothGattCharacteristic.PERMISSION_WRITE_ENCRYPTED, RP = BluetoothGattCharacteristic.PERMISSION_READ;
        gs = ((BluetoothManager) c.getSystemService(Context.BLUETOOTH_SERVICE)).openGattServer(c, cb); if (gs == null) { st = FAILED; return; }
        BluetoothGattService inf = new BluetoothGattService(u(0x180A), 0); inf.addCharacteristic(ch(0x2A29, R, RP, "Meridian Rush".getBytes())); inf.addCharacteristic(ch(0x2A24, R, RP, "Meridian Pad".getBytes())); inf.addCharacteristic(ch(0x2A50, R, RP, b(0x02, 0x09, 0x12, 0x01, 0x00, 0x00, 0x01)));   // 1209:0001, the open test number
        BluetoothGattService bat = new BluetoothGattService(u(0x180F), 0); BluetoothGattCharacteristic lv = ch(0x2A19, R | N, RP, b(100)); lv.addDescriptor(ccc(BluetoothGattDescriptor.PERMISSION_READ | BluetoothGattDescriptor.PERMISSION_WRITE)); bat.addCharacteristic(lv);
        BluetoothGattService hid = new BluetoothGattService(u(0x1812), 0); hid.addCharacteristic(ch(0x2A4A, R, RE, b(0x11, 0x01, 0x00, 0x02))); hid.addCharacteristic(ch(0x2A4B, R, RE, MAP)); hid.addCharacteristic(ch(0x2A4C, WN, WE, b(0))); hid.addCharacteristic(ch(0x2A4E, R | WN, RE | WE, b(1)));
        rep = ch(0x2A4D, R | N, RE, new byte[16]); rep.addDescriptor(ccc(BluetoothGattDescriptor.PERMISSION_READ_ENCRYPTED | BluetoothGattDescriptor.PERMISSION_WRITE_ENCRYPTED)); BluetoothGattDescriptor rr = new BluetoothGattDescriptor(u(0x2908), BluetoothGattDescriptor.PERMISSION_READ_ENCRYPTED); rr.setValue(b(1, 1)); rep.addDescriptor(rr); hid.addCharacteristic(rep);
        todo.clear(); todo.add(bat); todo.add(hid); gs.addService(inf); pump();
    }
    private static BluetoothGattDescriptor ccc(int p) { BluetoothGattDescriptor d = new BluetoothGattDescriptor(u(0x2902), p); d.setValue(b(0, 0)); return d; }
    private void advertise() { adv.startAdvertising(new AdvertiseSettings.Builder().setAdvertiseMode(AdvertiseSettings.ADVERTISE_MODE_LOW_LATENCY).setTxPowerLevel(AdvertiseSettings.ADVERTISE_TX_POWER_HIGH).setConnectable(true).setTimeout(0).build(), new AdvertiseData.Builder().setIncludeDeviceName(false).addServiceUuid(new ParcelUuid(u(0x1812))).addServiceUuid(new ParcelUuid(u(0x180F))).build(), new AdvertiseData.Builder().setIncludeDeviceName(true).build(), ac); }
    private void leSend(byte[] r) { if (!sub || gs == null) return; if (Build.VERSION.SDK_INT >= 33) gs.notifyCharacteristicChanged(dev, rep, false, r); else { rep.setValue(r); gs.notifyCharacteristicChanged(dev, rep, false); } }
    final BluetoothGattServerCallback cb = new BluetoothGattServerCallback() {
        @Override public void onServiceAdded(int s, BluetoothGattService x) { if (s != BluetoothGatt.GATT_SUCCESS) { st = FAILED; return; } BluetoothGattService n = todo.poll(); if (n != null) gs.addService(n); else advertise(); }
        @Override public void onConnectionStateChange(BluetoothDevice d, int s, int n) { if (n == BluetoothProfile.STATE_CONNECTED) { dev = d; host = nm(d); if (d.getBondState() == BluetoothDevice.BOND_NONE) d.createBond(); } else { dev = null; sub = false; if (st != OFF) st = READY; } }
        private void part(BluetoothDevice d, int id, int o, byte[] v) { byte[] q = v == null ? new byte[0] : v; gs.sendResponse(d, id, BluetoothGatt.GATT_SUCCESS, o, o > q.length ? new byte[0] : Arrays.copyOfRange(q, o, q.length)); }
        @Override public void onCharacteristicReadRequest(BluetoothDevice d, int id, int o, BluetoothGattCharacteristic x) { part(d, id, o, x == rep ? report(in) : x.getValue()); }
        @Override public void onDescriptorReadRequest(BluetoothDevice d, int id, int o, BluetoothGattDescriptor x) { part(d, id, o, x.getValue()); }
        @Override public void onDescriptorWriteRequest(BluetoothDevice d, int id, BluetoothGattDescriptor x, boolean p, boolean r, int o, byte[] v) { x.setValue(v); if (x.getCharacteristic() == rep) { sub = v.length > 0 && (v[0] & 1) != 0; dev = d; last = null; st = sub ? ON : CONNECTING; } if (r) gs.sendResponse(d, id, BluetoothGatt.GATT_SUCCESS, o, v); }
        @Override public void onCharacteristicWriteRequest(BluetoothDevice d, int id, BluetoothGattCharacteristic x, boolean p, boolean r, int o, byte[] v) { if (r) gs.sendResponse(d, id, BluetoothGatt.GATT_SUCCESS, o, v); }
    };
}
