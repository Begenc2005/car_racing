package com.meridianrush.pad;
/** What the game tells the phone, thirty times a second. */
final class Tel {
    volatile int state, gear, nitro, pos, total, lap, laps, flags, modeId; volatile float kmh, rpm, red = 7000, prog, throttle, brake, gLat, gLon, wear; volatile int timeMs, color; volatile String car = ""; volatile long at;
    static final int SIG_L = 1, SIG_R = 2, LOW = 4, HIGH = 8, ABS = 16, TCS = 32, NITRO = 64, DRIFT = 128, LIMIT = 256, MPH = 512, WET = 1024, CRUISE = 2048, AIR = 4096, WRONG = 8192, ESC = 16384, HAZ = 32768;
    boolean has(int f) { return (flags & f) != 0; }
    boolean fresh() { return System.nanoTime() - at < 1500000000L; }
}
