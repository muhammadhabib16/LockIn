package com.example.lockinapp

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class LockInStreakWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val isBlockerActive = prefs.getBoolean("flutter.is_blocker_active", false)

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val pendingIntent = PendingIntent.getActivity(
            context,
            4301,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_streak_focus)
            views.setTextViewText(
                R.id.widget_blocker_status,
                if (isBlockerActive) "Blocker On" else "Blocker Off"
            )
            views.setOnClickPendingIntent(R.id.widget_streak_root, pendingIntent)
            views.setOnClickPendingIntent(R.id.widget_start_focus_btn, pendingIntent)
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
