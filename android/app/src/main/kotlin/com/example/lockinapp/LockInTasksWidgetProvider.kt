package com.example.lockinapp

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray

class LockInTasksWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val raw = prefs.getString("flutter.pinned_tasks_json", null)
        val tasks = mutableListOf<String>()
        if (!raw.isNullOrBlank()) {
            try {
                val arr = JSONArray(raw)
                for (i in 0 until minOf(arr.length(), 3)) {
                    val t = arr.optString(i)
                    if (t.isNotBlank()) tasks.add(t)
                }
            } catch (_: Exception) {}
        }

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val pendingIntent = PendingIntent.getActivity(
            context,
            4302,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_priority_tasks)
            views.setTextViewText(R.id.widget_tasks_count, "${tasks.size} Pinned")

            if (tasks.isEmpty()) {
                views.setTextViewText(R.id.widget_task_1, "• Open LockIn to pin your priority tasks")
                views.setViewVisibility(R.id.widget_task_1, View.VISIBLE)
                views.setViewVisibility(R.id.widget_task_2, View.GONE)
                views.setViewVisibility(R.id.widget_task_3, View.GONE)
            } else {
                val ids = intArrayOf(R.id.widget_task_1, R.id.widget_task_2, R.id.widget_task_3)
                for (i in ids.indices) {
                    if (i < tasks.size) {
                        views.setTextViewText(ids[i], "☐  ${tasks[i]}")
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
