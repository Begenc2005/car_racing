package com.meridianrush.pad;
/** What the hands are doing right now. Written by the touch and sensor threads, read by the sender. */
final class In {
    static final String[] ACT = {"acc","brk","left","right","drift","nitro","cam","look","reset","rewind","gup","gdn","mode","lamps","beam","hazard","sig_l","sig_r","cruise","cr_up","cr_dn","height","air","winch","horn","photo","pause","wiper","ok","back","up","down"};
    static int bit(String a) { for (int i = 0; i < 32; i++) if (ACT[i].equals(a)) return i; return -1; }
    volatile float steer, thr, brk, hb, lookX, lookY;   // steer -1..1, pedals 0..1
    volatile int buttons; volatile boolean direct;       // direct: the steering is analogue, the game must not smooth it
    void clear() { steer = thr = brk = hb = lookX = lookY = 0; buttons = 0; }
    synchronized void press(int b, boolean on) { if (b < 0) return; if (on) buttons |= 1 << b; else buttons &= ~(1 << b); }
}
