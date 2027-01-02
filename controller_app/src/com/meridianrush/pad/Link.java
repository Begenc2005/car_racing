package com.meridianrush.pad;
import java.net.*; import java.nio.*; import java.nio.charset.StandardCharsets; import java.util.*;
/** Talks to the game over the network: Wi-Fi, a phone hotspot or a USB cable with tethering. No Android classes here, so it can be tested on a desk. */
final class Link {
    static final int PHONE = 47815, GAME = 47816; static final byte[] MAGIC = {'M', 'R', 'P', '1'};
    static final int INPUT = 1, HELLO = 2, BYE = 3, QUERY = 4, BEACON = 10, OK = 11, WAIT = 12, TEL = 13, NO = 14, GONE = 15;
    static final class Host { String name; InetAddress ip; int port; long seen; boolean usb; String id; }
    interface Feel { void rumble(float low, float high, int ms); }
    final Map<String, Host> hosts = Collections.synchronizedMap(new LinkedHashMap<String, Host>()); final Tel tel; final In in; final String name; final long uid; Feel feel;
    volatile Host want; volatile int st; volatile int token; volatile float ping = -1, loss; volatile int rate = 120, battery = 100; volatile boolean alive; volatile String err = "";
    static final int IDLE = 0, ASK = 1, WAITING = 2, ON = 3, REFUSED = 4;
    DatagramSocket so; int seq; long lastRx, t0 = System.nanoTime(); long rxCount, lostCount; int lastSeq = -1; Thread a, b;
    Link(String name, long uid, In in, Tel tel) { this.name = name; this.uid = uid; this.in = in; this.tel = tel; }
    synchronized void start() {
        if (alive) return; alive = true;
        try { so = new DatagramSocket(null); so.setReuseAddress(true); so.setBroadcast(true); so.bind(new InetSocketAddress(PHONE)); try { so.setTrafficClass(0xB8); so.setReceiveBufferSize(65536); } catch (Exception e) { } err = ""; }
        catch (Exception e) { err = String.valueOf(e.getMessage()); try { so = new DatagramSocket(); so.setBroadcast(true); } catch (Exception f) { alive = false; return; } }
        a = new Thread(this::rx, "pad-rx"); b = new Thread(this::tx, "pad-tx"); a.setDaemon(true); b.setDaemon(true); a.start(); b.setPriority(Thread.MAX_PRIORITY); b.start();
    }
    synchronized void stop() { if (!alive) return; if (st == ON || st == WAITING) send(pack(BYE, 0, null), want); alive = false; st = IDLE; if (so != null) so.close(); }
    void connect(Host h) { want = h; st = ASK; token = 0; ping = -1; lastRx = System.nanoTime(); }
    void disconnect() { if (want != null) send(pack(BYE, 0, null), want); want = null; st = IDLE; ping = -1; }
    private int now() { return (int) ((System.nanoTime() - t0) / 1000000L); }
    private byte[] pack(int type, int fl, byte[] tail) {
        int n = type == INPUT ? 40 : 24 + (tail == null ? 0 : tail.length); ByteBuffer o = ByteBuffer.allocate(n).order(ByteOrder.LITTLE_ENDIAN); o.put(MAGIC).put((byte) type).put((byte) fl).putShort((short) seq++).putInt(token).putInt(now());
        if (type == INPUT) { o.putInt(in.buttons).putShort(s(in.steer)).putShort(p(in.thr)).putShort(p(in.brk)).putShort(p(in.hb)).putShort(s(in.lookX)).putShort(s(in.lookY)).putShort((short) 0).putShort((short) 0).put((byte) battery).put((byte) 0).putShort((short) 0); }
        else { o.putLong(uid); if (tail != null) o.put(tail); } return o.array();
    }
    private static short s(float v) { return (short) Math.round(Math.max(-1, Math.min(1, v)) * 32767); } private static short p(float v) { return (short) Math.round(Math.max(0, Math.min(1, v)) * 65535); }
    private void send(byte[] d, Host h) { if (h != null) send(d, h.ip, h.port); }
    private void send(byte[] d, InetAddress ip, int port) { try { so.send(new DatagramPacket(d, d.length, ip, port)); } catch (Exception e) { } }
    private void tx() {
        long next = System.nanoTime(), lastQ = 0; byte[] nm = name.getBytes(StandardCharsets.UTF_8); int lastB = 0; float ls = 0, lt = 0, lb = 0; long lastS = 0;
        while (alive) {
            long t = System.nanoTime(); Host w = want;
            if (st == ON && w != null) {
                if (t - lastRx > 3000000000L) { st = ASK; tel.at = 0; }
                boolean ch = in.buttons != lastB || Math.abs(in.steer - ls) > .0005f || Math.abs(in.thr - lt) > .002f || Math.abs(in.brk - lb) > .002f;
                if (ch || t - lastS > 15000000L) { send(pack(INPUT, in.direct ? 1 : 0, null), w); if (in.buttons != lastB) send(pack(INPUT, in.direct ? 1 : 0, null), w); lastB = in.buttons; ls = in.steer; lt = in.thr; lb = in.brk; lastS = t; }   // a button goes out twice: a lost packet must not lose a gear
                next += 1000000000L / Math.max(rate, 30);
            } else {
                if ((st == ASK || st == WAITING) && w != null) { send(pack(HELLO, 0, nm), w); if (st == ASK && t - lastRx > 9000000000L) lastRx = t; }
                if (t - lastQ > 900000000L) { lastQ = t; query(nm); }
                next += 250000000L;
            }
            long d = next - System.nanoTime(); if (d < -200000000L) next = System.nanoTime(); if (d > 0) try { Thread.sleep(d / 1000000L, (int) (d % 1000000L)); } catch (InterruptedException e) { }
        }
    }
    private void query(byte[] nm) {
        byte[] q = pack(QUERY, 0, nm);
        try {
            send(q, InetAddress.getByName("255.255.255.255"), GAME);
            for (Enumeration<NetworkInterface> e = NetworkInterface.getNetworkInterfaces(); e != null && e.hasMoreElements(); ) { NetworkInterface i = e.nextElement(); if (!i.isUp()) continue; for (InterfaceAddress x : i.getInterfaceAddresses()) if (x.getBroadcast() != null) send(q, x.getBroadcast(), GAME); }
        } catch (Exception e) { }
    }
    /** the cable shows up as a network card of its own */
    static boolean usb(InetAddress ip) {
        try { for (Enumeration<NetworkInterface> e = NetworkInterface.getNetworkInterfaces(); e != null && e.hasMoreElements(); ) { NetworkInterface i = e.nextElement(); String n = i.getName().toLowerCase(Locale.US); if (!(n.startsWith("rndis") || n.startsWith("usb") || n.startsWith("ncm"))) continue;
            for (InterfaceAddress x : i.getInterfaceAddresses()) if (x.getAddress() instanceof Inet4Address && ip instanceof Inet4Address) { int k = x.getNetworkPrefixLength(); int m = k == 0 ? 0 : -1 << (32 - k); if ((ByteBuffer.wrap(x.getAddress().getAddress()).getInt() & m) == (ByteBuffer.wrap(ip.getAddress()).getInt() & m)) return true; } } } catch (Exception e) { }
        return false;
    }
    static boolean tethered() { try { for (Enumeration<NetworkInterface> e = NetworkInterface.getNetworkInterfaces(); e != null && e.hasMoreElements(); ) { NetworkInterface i = e.nextElement(); String n = i.getName().toLowerCase(Locale.US); if ((n.startsWith("rndis") || n.startsWith("usb") || n.startsWith("ncm")) && i.isUp()) return true; } } catch (Exception e) { } return false; }
    private static String str(ByteBuffer b, int n) { byte[] s = new byte[Math.max(0, Math.min(n, b.remaining()))]; b.get(s); return new String(s, StandardCharsets.UTF_8); }
    private void rx() {
        byte[] buf = new byte[1500];
        while (alive) try {
            DatagramPacket d = new DatagramPacket(buf, buf.length); so.receive(d); if (d.getLength() < 8) continue; ByteBuffer b = ByteBuffer.wrap(buf, 0, d.getLength()).order(ByteOrder.LITTLE_ENDIAN); boolean ok = true; for (byte m : MAGIC) ok &= b.get() == m; if (!ok) continue;
            int type = b.get() & 255; b.get(); int sq = b.getShort() & 0xffff; long t = System.nanoTime(); Host w = want; boolean mine = w != null && w.ip.equals(d.getAddress());
            if (type == BEACON) {
                String id = Long.toHexString(b.getLong()); String nm = str(b, b.get() & 255); String key = id + (usb(d.getAddress()) ? "u" : ""); Host h = hosts.get(key); boolean fresh = h == null; if (fresh) { h = new Host(); h.id = id; } h.name = nm; h.ip = d.getAddress(); h.port = d.getPort(); h.seen = t; h.usb = key.endsWith("u"); if (fresh) hosts.put(key, h);
                if (t - lastAns > 400000000L) { lastAns = t; send(pack(QUERY, 1, name.getBytes(StandardCharsets.UTF_8)), h); }   // an answer opens the way back through the firewall of the PC
            } else if (!mine) continue;
            else if (type == OK) { token = b.getInt(); if (st != ON) { st = ON; lastSeq = -1; } lastRx = t; }
            else if (type == WAIT) { if (st == ASK) st = WAITING; lastRx = t; }
            else if (type == NO) { st = REFUSED; want = null; }
            else if (type == GONE) { st = ASK; token = 0; tel.at = 0; }
            else if (type == TEL && st == ON) {
                lastRx = t; int echo = b.getInt(); float p = now() - echo; if (echo != 0 && p >= 0 && p < 3000) ping = ping < 0 ? p : ping + (p - ping) * .1f;
                if (lastSeq >= 0) { int g = (sq - lastSeq) & 0xffff; if (g > 0 && g < 400) { float l = (g - 1f) / g; loss += (l - loss) * .03f; } else if (g > 32768) continue; } lastSeq = sq;
                Tel q = tel; q.state = b.get() & 255; q.gear = b.get(); q.nitro = b.get() & 255; q.pos = b.get() & 255; q.total = b.get() & 255; q.lap = b.get() & 255; q.laps = b.get() & 255; q.modeId = b.get() & 255;
                q.kmh = (b.getShort() & 0xffff) / 10f; q.rpm = b.getShort() & 0xffff; q.red = b.getShort() & 0xffff; q.flags = b.getShort() & 0xffff; q.timeMs = b.getInt(); q.color = b.getInt(); q.prog = (b.getShort() & 0xffff) / 65535f; q.gLat = b.getShort() / 1000f; q.gLon = b.getShort() / 1000f;
                int lo = b.get() & 255, hi = b.get() & 255, ms = b.getShort() & 0xffff; q.car = str(b, b.get() & 255); q.at = t; if (ms > 0 && feel != null) feel.rumble(lo / 255f, hi / 255f, ms);
            }
        } catch (SocketException e) { if (!alive) return; } catch (Exception e) { }
    }
    long lastAns;
}
