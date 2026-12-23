package com.ahmet.zad_almumin

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import kotlin.math.sqrt

/**
 * Lightweight, zero-permission accelerometer shake detector used to immediately
 * silence active Adhan playback or ringing reminder notifications when the user
 * shakes their phone.
 *
 * Only registered during active Adhan/notification ringing windows so idle
 * battery consumption is strictly zero.
 */
class ShakeDetector(
    private val context: Context,
    private val onShakeDetected: () -> Unit,
) : SensorEventListener {

    companion object {
        private const val PREFS_NAME = "zad_shake_prefs"
        private const val KEY_ENABLED = "shake_to_silence_enabled"

        // Thresholds tuned so normal handling doesn't false-trigger while a firm
        // shake silences instantaneously.
        private const val DOUBLE_SHAKE_G_THRESHOLD = 2.15f
        private const val STRONG_SINGLE_SHAKE_G_THRESHOLD = 2.75f
        private const val MIN_GAP_BETWEEN_PEAKS_MS = 120L
        private const val DOUBLE_SHAKE_WINDOW_MS = 650L
        private const val STARTUP_GRACE_MS = 350L

        fun isEnabled(context: Context): Boolean {
            return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getBoolean(KEY_ENABLED, true)
        }

        fun setEnabled(context: Context, enabled: Boolean) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_ENABLED, enabled)
                .apply()
        }
    }

    private var sensorManager: SensorManager? = null
    private var startedAtMs: Long = 0L
    private var lastPeakMs: Long = 0L
    private var peakCount: Int = 0
    private var triggered: Boolean = false
    private var active: Boolean = false

    fun start(): Boolean {
        if (active) return true
        val sm = context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager ?: return false
        val accel = sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) ?: return false

        sensorManager = sm
        startedAtMs = System.currentTimeMillis()
        lastPeakMs = 0L
        peakCount = 0
        triggered = false

        val ok = sm.registerListener(this, accel, SensorManager.SENSOR_DELAY_UI)
        active = ok
        return ok
    }

    fun stop() {
        if (!active) return
        try {
            sensorManager?.unregisterListener(this)
        } catch (_: Exception) {
            // Ignore sensor teardown errors
        } finally {
            active = false
            sensorManager = null
        }
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (!active || triggered || event == null || event.values.size < 3) return

        val now = System.currentTimeMillis()
        if (now - startedAtMs < STARTUP_GRACE_MS) return

        val gx = event.values[0] / SensorManager.GRAVITY_EARTH
        val gy = event.values[1] / SensorManager.GRAVITY_EARTH
        val gz = event.values[2] / SensorManager.GRAVITY_EARTH
        val gForce = sqrt((gx * gx + gy * gy + gz * gz).toDouble()).toFloat()

        if (gForce >= STRONG_SINGLE_SHAKE_G_THRESHOLD) {
            fireShake()
            return
        }

        if (gForce >= DOUBLE_SHAKE_G_THRESHOLD) {
            if (lastPeakMs == 0L || (now - lastPeakMs) > DOUBLE_SHAKE_WINDOW_MS) {
                peakCount = 1
                lastPeakMs = now
            } else if ((now - lastPeakMs) >= MIN_GAP_BETWEEN_PEAKS_MS) {
                peakCount++
                lastPeakMs = now
                if (peakCount >= 2) {
                    fireShake()
                }
            }
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

    private fun fireShake() {
        if (triggered) return
        triggered = true
        stop()
        vibrateAck()
        onShakeDetected()
    }

    private fun vibrateAck() {
        try {
            val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                vm?.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            } ?: return

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(VibrationEffect.createOneShot(45L, VibrationEffect.DEFAULT_AMPLITUDE))
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(45L)
            }
        } catch (_: Exception) {
            // Optional haptic ack
        }
    }
}
