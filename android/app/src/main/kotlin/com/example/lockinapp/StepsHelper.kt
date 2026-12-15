package com.example.lockinapp

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import androidx.core.content.ContextCompat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Membaca sensor hardware TYPE_STEP_COUNTER secara on-demand (0% beban baterai background)
 * dan menghitung selisih langkah sejak baseline hari ini.
 */
class StepsHelper(private val context: Context) {

    companion object {
        private const val PREFS_NAME = "LockInStepsPrefs"
        private const val KEY_DATE = "baseline_date"
        private const val KEY_BASELINE = "baseline_sensor_steps"
        private const val KEY_LAST_TODAY = "last_today_steps"
    }

    fun hasActivityPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.ACTIVITY_RECOGNITION
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    fun hasStepSensor(): Boolean {
        val sm = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
        return sm.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) != null
    }

    fun readTodaySteps(callback: (Int) -> Unit) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

        if (!hasActivityPermission() || !hasStepSensor()) {
            val saved = if (prefs.getString(KEY_DATE, "") == today) {
                prefs.getInt(KEY_LAST_TODAY, 0)
            } else {
                0
            }
            callback(saved)
            return
        }

        val sm = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val sensor = sm.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        if (sensor == null) {
            callback(0)
            return
        }

        var delivered = false
        val listener = object : SensorEventListener {
            override fun onSensorChanged(event: SensorEvent?) {
                if (delivered) return
                delivered = true
                sm.unregisterListener(this)

                val totalSinceBoot = event?.values?.firstOrNull()?.toInt() ?: 0
                val storedDate = prefs.getString(KEY_DATE, "")
                val baseline = if (storedDate == today) {
                    prefs.getInt(KEY_BASELINE, totalSinceBoot)
                } else {
                    prefs.edit()
                        .putString(KEY_DATE, today)
                        .putInt(KEY_BASELINE, totalSinceBoot)
                        .putInt(KEY_LAST_TODAY, 0)
                        .apply()
                    totalSinceBoot
                }
                val todaySteps = if (totalSinceBoot >= baseline) {
                    totalSinceBoot - baseline
                } else {
                    // Perangkat baru di-reboot
                    prefs.edit()
                        .putString(KEY_DATE, today)
                        .putInt(KEY_BASELINE, 0)
                        .apply()
                    totalSinceBoot
                }
                prefs.edit().putInt(KEY_LAST_TODAY, todaySteps).apply()
                callback(todaySteps)
            }

            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
        }

        sm.registerListener(listener, sensor, SensorManager.SENSOR_DELAY_NORMAL)
        // Timeout fallback jika sensor belum mengirim nilai dalam 900ms
        android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
            if (!delivered) {
                delivered = true
                sm.unregisterListener(listener)
                val saved = if (prefs.getString(KEY_DATE, "") == today) {
                    prefs.getInt(KEY_LAST_TODAY, 0)
                } else {
                    0
                }
                callback(saved)
            }
        }, 900L)
    }
}
