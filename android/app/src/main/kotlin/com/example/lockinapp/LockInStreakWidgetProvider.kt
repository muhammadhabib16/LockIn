package com.example.lockinapp

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.res.Configuration
import android.graphics.Color
import android.widget.RemoteViews

class LockInStreakWidgetProvider : AppWidgetProvider() {

    companion object {
        private const val PREFS_NAME = "FlutterSharedPreferences"

        fun requestUpdate(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, LockInStreakWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            if (ids.isNotEmpty()) {
                val intent = Intent(context, LockInStreakWidgetProvider::class.java).apply {
                    action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                    putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
                }
                context.sendBroadcast(intent)
            }
        }

        private fun readLong(prefs: SharedPreferences, key: String, fallback: Long): Long {
            return when (val raw = prefs.all[key]) {
                is Long -> raw
                is Int -> raw.toLong()
                is String -> raw.toLongOrNull() ?: fallback
                else -> fallback
            }
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val isBlockerActive = prefs.getBoolean("flutter.is_blocker_active", false)
        val streak = readLong(prefs, "flutter.widget_current_streak", 0L)
        val focusToday = readLong(prefs, "flutter.widget_today_focus_minutes", 0L)
        val streakMet = prefs.getBoolean("flutter.widget_today_streak_met", false)
        val focusMin = readLong(prefs, "flutter.pomodoro_focus_min", 25L).coerceAtLeast(1L)

        val themeStyle = prefs.getString("flutter.app_theme_style", "casual") ?: "casual"
        val themeMode = prefs.getString("flutter.app_theme_mode", "dark") ?: "dark"
        val systemDark = (context.resources.configuration.uiMode and
            Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
        val isEva = themeStyle == "anime"
        val isDark = isEva || when (themeMode) {
            "dark" -> true
            "light" -> false
            else -> systemDark
        }

        val openTimerIntent = Intent(context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra(MainActivity.EXTRA_WIDGET_ACTION, "open_timer")
        }
        val openTimerPending = PendingIntent.getActivity(
            context,
            4301,
            openTimerIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val startFocusIntent = Intent(context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra(MainActivity.EXTRA_WIDGET_ACTION, "start_focus")
        }
        val startFocusPending = PendingIntent.getActivity(
            context,
            4303,
            startFocusIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_streak_focus)

            if (isEva) {
                views.setInt(R.id.widget_streak_root, "setBackgroundResource", R.drawable.widget_bg_card_eva)
                views.setTextViewText(R.id.widget_streak_title, "|| $streak-DAY SYNC ||")
                views.setTextColor(R.id.widget_streak_title, Color.parseColor("#EFE4D4"))
                views.setTextViewText(
                    R.id.widget_streak_subtitle,
                    "TODAY: ${focusToday}M • ${if (streakMet) "SYNCED" else "IN PROGRESS"}"
                )
                views.setTextColor(R.id.widget_streak_subtitle, Color.parseColor("#B5A08B"))
                views.setTextViewText(
                    R.id.widget_blocker_status,
                    if (isBlockerActive) "ACTIVE" else "STANDBY"
                )
                views.setInt(
                    R.id.widget_blocker_status,
                    "setBackgroundResource",
                    if (isBlockerActive) R.drawable.widget_pill_eva_green else R.drawable.widget_pill_eva_muted
                )
                views.setTextColor(
                    R.id.widget_blocker_status,
                    Color.parseColor(if (isBlockerActive) "#7CCB98" else "#B5A08B")
                )
                views.setTextViewText(R.id.widget_start_focus_btn, "▶  ENGAGE ${focusMin}M")
                views.setInt(
                    R.id.widget_start_focus_btn,
                    "setBackgroundResource",
                    R.drawable.widget_pill_eva_orange
                )
                views.setTextColor(R.id.widget_start_focus_btn, Color.parseColor("#120903"))
            } else {
                views.setInt(
                    R.id.widget_streak_root,
                    "setBackgroundResource",
                    if (isDark) R.drawable.widget_bg_card_dark else R.drawable.widget_bg_card
                )
                views.setTextViewText(R.id.widget_streak_title, "🔥 $streak Days Streak")
                views.setTextColor(
                    R.id.widget_streak_title,
                    Color.parseColor(if (isDark) "#E2E6F0" else "#1A1E28")
                )
                views.setTextViewText(
                    R.id.widget_streak_subtitle,
                    "${focusToday}m focused today${if (streakMet) " • Goal met" else ""}"
                )
                views.setTextColor(
                    R.id.widget_streak_subtitle,
                    Color.parseColor(if (isDark) "#8D95A5" else "#5A6272")
                )
                views.setTextViewText(
                    R.id.widget_blocker_status,
                    if (isBlockerActive) "Blocker On" else "Blocker Off"
                )
                views.setInt(
                    R.id.widget_blocker_status,
                    "setBackgroundResource",
                    R.drawable.widget_pill_mint
                )
                views.setTextColor(
                    R.id.widget_blocker_status,
                    Color.parseColor(if (isBlockerActive) "#0E523C" else "#5A6272")
                )
                views.setTextViewText(R.id.widget_start_focus_btn, "▶  Start ${focusMin}m Focus")
                views.setInt(
                    R.id.widget_start_focus_btn,
                    "setBackgroundResource",
                    R.drawable.widget_pill_periwinkle
                )
                views.setTextColor(R.id.widget_start_focus_btn, Color.parseColor("#FFFFFF"))
            }

            views.setOnClickPendingIntent(R.id.widget_streak_root, openTimerPending)
            views.setOnClickPendingIntent(R.id.widget_start_focus_btn, startFocusPending)
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
