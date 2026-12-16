package com.example.lockinapp

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

/**
 * Menjadwalkan ulang alarm akhir sesi Pomodoro setelah perangkat di-restart
 * apabila masih ada sesi Pomodoro aktif di FlutterSharedPreferences.
 */
class BootReceiver : BroadcastReceiver() {

    companion object {
        private const val PREFS_NAME = "FlutterSharedPreferences"
        private const val KEY_END_AT = "flutter.pomodoro_end_at"
        private const val KEY_PHASE = "flutter.pomodoro_phase"
        private const val REQUEST_CODE = 4102
    }

    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        val isBoot = action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_LOCKED_BOOT_COMPLETED
        val isExactAlarmGranted = Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            action == AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED
        if (!isBoot && !isExactAlarmGranted) {
            return
        }

        if (isBoot) {
            // Hidupkan kembali Foreground Service App Blocker jika sedang aktif
            AppBlockerService.syncServiceState(context)
        }

        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val endAtRaw = prefs.all[KEY_END_AT]
        val endAtMs = when (endAtRaw) {
            is Long -> endAtRaw
            is Int -> endAtRaw.toLong()
            is String -> endAtRaw.toLongOrNull() ?: 0L
            else -> 0L
        }

        if (endAtMs <= System.currentTimeMillis()) return

        val phase = prefs.getString(KEY_PHASE, "focus") ?: "focus"
        val (title, body) = when (phase) {
            "shortBreak" -> "Istirahat Pendek Selesai" to "Siap kembali ke sesi fokus berikutnya?"
            "longBreak" -> "Istirahat Panjang Selesai" to "Energi terisi! Mari mulai siklus fokus baru."
            else -> "Sesi Fokus Selesai!" to "Kerja bagus! Waktunya istirahat sejenak."
        }

        val alarmIntent = Intent(context, PomodoroAlarmReceiver::class.java).apply {
            putExtra(PomodoroAlarmReceiver.EXTRA_TITLE, title)
            putExtra(PomodoroAlarmReceiver.EXTRA_BODY, body)
        }
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            REQUEST_CODE,
            alarmIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val canExact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
            alarmManager.canScheduleExactAlarms()

        try {
            if (canExact) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    endAtMs,
                    pendingIntent
                )
            } else {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    endAtMs,
                    pendingIntent
                )
            }
        } catch (_: SecurityException) {
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                endAtMs,
                pendingIntent
            )
        }
    }
}
