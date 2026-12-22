package com.example.lockinapp

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray

class LockInTasksWidgetProvider : AppWidgetProvider() {

    companion object {
        private const val PREFS_NAME = "FlutterSharedPreferences"

        fun requestUpdate(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, LockInTasksWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            if (ids.isNotEmpty()) {
                val intent = Intent(context, LockInTasksWidgetProvider::class.java).apply {
                    action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                    putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
                }
                context.sendBroadcast(intent)
            }
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString("flutter.pinned_tasks_json", null)
        val tasks = mutableListOf<String>()
        if (!raw.isNullOrBlank()) {
            try {
                val arr = JSONArray(raw)
                for (i in 0 until minOf(arr.length(), 3)) {
                    val t = arr.optString(i)
                    if (t.isNotBlank()) tasks.add(t)
                }
            } catch (_: Exception) {
            }
        }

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

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra(MainActivity.EXTRA_WIDGET_ACTION, "open_notes")
        }
        val pendingIntent = PendingIntent.getActivity(
            context,
            4302,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val textPrimary = Color.parseColor(
            when {
                isEva -> "#EFE4D4"
                isDark -> "#E2E6F0"
                else -> "#1A1E28"
            }
        )
        val textMuted = Color.parseColor(
            when {
                isEva -> "#B5A08B"
                isDark -> "#8D95A5"
                else -> "#5A6272"
            }
        )

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_priority_tasks)

            if (isEva) {
                views.setInt(R.id.widget_tasks_root, "setBackgroundResource", R.drawable.widget_bg_card_eva)
                views.setTextViewText(R.id.widget_tasks_title, "|| PRIORITY DIRECTIVES ||")
                views.setTextColor(R.id.widget_tasks_title, Color.parseColor("#D4773B"))
                views.setTextViewText(R.id.widget_tasks_count, "${tasks.size} PINNED")
                views.setInt(
                    R.id.widget_tasks_count,
                    "setBackgroundResource",
                    R.drawable.widget_pill_eva_muted
                )
                views.setTextColor(R.id.widget_tasks_count, Color.parseColor("#E09B6B"))
            } else {
                views.setInt(
                    R.id.widget_tasks_root,
                    "setBackgroundResource",
                    if (isDark) R.drawable.widget_bg_card_dark else R.drawable.widget_bg_card
                )
                views.setTextViewText(R.id.widget_tasks_title, "📌 Priority Tasks")
                views.setTextColor(R.id.widget_tasks_title, textPrimary)
                views.setTextViewText(R.id.widget_tasks_count, "${tasks.size} Pinned")
                views.setInt(
                    R.id.widget_tasks_count,
                    "setBackgroundResource",
                    R.drawable.widget_pill_mint
                )
                views.setTextColor(R.id.widget_tasks_count, Color.parseColor("#0E523C"))
            }

            if (tasks.isEmpty()) {
                views.setTextViewText(
                    R.id.widget_task_1,
                    if (isEva) "• Open LockIn to pin directives" else "• Open LockIn to pin your priority tasks"
                )
                views.setTextColor(R.id.widget_task_1, textMuted)
                views.setViewVisibility(R.id.widget_task_1, View.VISIBLE)
                views.setViewVisibility(R.id.widget_task_2, View.GONE)
                views.setViewVisibility(R.id.widget_task_3, View.GONE)
            } else {
                val ids = intArrayOf(R.id.widget_task_1, R.id.widget_task_2, R.id.widget_task_3)
                for (i in ids.indices) {
                    if (i < tasks.size) {
                        val prefix = if (isEva) "▢  " else "☐  "
                        views.setTextViewText(ids[i], "$prefix${tasks[i]}")
                        views.setTextColor(ids[i], textPrimary)
                        views.setViewVisibility(ids[i], View.VISIBLE)
                    } else {
                        views.setViewVisibility(ids[i], View.GONE)
                    }
                }
            }

            views.setOnClickPendingIntent(R.id.widget_tasks_root, pendingIntent)
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
