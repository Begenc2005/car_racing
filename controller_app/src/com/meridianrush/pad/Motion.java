package com.meridianrush.pad;
import android.content.Context; import android.hardware.*; import android.os.Handler; import android.os.HandlerThread; import android.view.Surface;
/** Turns the phone into a steering wheel: the gyroscope gives the speed of the hand, gravity keeps the centre from drifting. */
final class Motion implements SensorEventListener {
    final SensorManager sm; final Sensor gy, ac; HandlerThread th; volatile int rotation = Surface.ROTATION_90;
    volatile float roll, pitch, shake, rateRoll, lookX, lookY; volatile boolean looking; volatile float zeroRoll, zeroPitch; float gx, gyv, gz; long tg; boolean init; long lastAcc; final float[] u = {0, 1, 0};
    volatile long shakeAt, flickAt; Runnable sync; volatile int flick; float lp;
    Motion(Context c) { sm = (SensorManager) c.getSystemService(Context.SENSOR_SERVICE); gy = sm.getDefaultSensor(Sensor.TYPE_GYROSCOPE); ac = sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER); }
    boolean gyro() { return gy != null; } boolean any() { return ac != null; }
    void start() { if (th != null || ac == null) return; init = false; th = new HandlerThread("motion", -8); th.start(); Handler h = new Handler(th.getLooper()); sm.registerListener(this, ac, 5000, 0, h); if (gy != null) sm.registerListener(this, gy, 5000, 0, h); }
    void stop() { if (th == null) return; sm.unregisterListener(this); th.quitSafely(); th = null; }
    void center() { zeroRoll = roll; zeroPitch = pitch; lookX = lookY = 0; }
    private float sx(float x, float y) { return rotation == Surface.ROTATION_270 ? y : rotation == Surface.ROTATION_0 ? x : -y; }
    private float sy(float x, float y) { return rotation == Surface.ROTATION_270 ? -x : rotation == Surface.ROTATION_0 ? y : x; }
    @Override public void onAccuracyChanged(Sensor s, int a) { }
    @Override public void onSensorChanged(SensorEvent e) { if (e.sensor.getType() == Sensor.TYPE_GYROSCOPE) gyro(sx(e.values[0], e.values[1]), sy(e.values[0], e.values[1]), e.values[2], e.timestamp); else accel(sx(e.values[0], e.values[1]), sy(e.values[0], e.values[1]), e.values[2], e.timestamp); }
    /** u is "up" seen from the screen: x to the right, y to the top edge, z towards the eyes. */
    void accel(float x, float y, float z, long t) {
        float n = (float) Math.sqrt(x * x + y * y + z * z); if (n < 1e-3f) return; float dt = lastAcc == 0 ? .01f : Math.min((t - lastAcc) * 1e-9f, .1f); lastAcc = t;
        shake += (Math.abs(n - 9.81f) - shake) * Math.min(dt * 14f, 1f); if (shake > 9f) shakeAt = System.nanoTime();
        if (!init) { u[0] = x / n; u[1] = y / n; u[2] = z / n; init = true; out(); return; }
        float calm = (float) Math.exp(-Math.pow((n - 9.81f) / 2.2f, 2)); float k = gy != null ? Math.min(dt / .45f, 1f) * calm : Math.min(dt / .055f, 1f) * (.25f + .75f * calm);   // without a gyroscope gravity has to do all the work
        for (int i = 0; i < 3; i++) u[i] += ((i == 0 ? x : i == 1 ? y : z) / n - u[i]) * k; norm(); out();
    }
    void gyro(float wx, float wy, float wz, long t) {
        if (tg != 0 && init) {
            float dt = Math.min((t - tg) * 1e-9f, .05f); float a = u[0], b = u[1], c = u[2];       // u' = u x w
            u[0] += (b * wz - c * wy) * dt; u[1] += (c * wx - a * wz) * dt; u[2] += (a * wy - b * wx) * dt; norm(); rateRoll = -wz; out();
            if (looking) { lookX += (wy * b + wz * c) * dt * -1f; lookY += wx * dt; }
            if (Math.abs(wy) > 7.5f && System.nanoTime() - flickAt > 500000000L) { flickAt = System.nanoTime(); flick = wy > 0 ? 1 : -1; }
        } tg = t;
    }
    private void norm() { float n = (float) Math.sqrt(u[0] * u[0] + u[1] * u[1] + u[2] * u[2]); if (n > 1e-4f) for (int i = 0; i < 3; i++) u[i] /= n; }
    private void out() { roll = (float) Math.toDegrees(Math.atan2(-u[0], Math.sqrt(u[1] * u[1] + u[2] * u[2]))); pitch = (float) Math.toDegrees(Math.atan2(u[2], Math.max(u[1], -.2f) + .0001f)); Runnable r = sync; if (r != null) r.run(); }
}
