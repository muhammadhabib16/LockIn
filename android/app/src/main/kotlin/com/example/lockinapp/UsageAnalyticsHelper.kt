package com.example.lockinapp

import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.pm.ApplicationInfo
import android.os.Build
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/**
 * Helper native untuk menghitung Screen Time & Launch Count secara on-demand
 * menggunakan UsageStatsManager (0% beban baterai di background).
 */
class UsageAnalyticsHelper(private val context: Context) {

    fun getScreenTimeAnalytics(days: Int = 1): Map<String, Any> {
        if (!AppBlockerService.hasUsageAccessPermission(context)) {
            return mapOf(
                "hasPermission" to false,
                "totalMs" to 0L,
                "yesterdayTotalMs" to 0L,
                "apps" to emptyList<Map<String, Any>>(),
                "dailyTotals" to emptyList<Map<String, Any>>()
            )
        }

        val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val now = System.currentTimeMillis()
        val cal = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val startOfToday = cal.timeInMillis
        val startOfYesterday = startOfToday - 24L * 60L * 60L * 1000L
        val startOf7Days = startOfToday - 6L * 24L * 60L * 60L * 1000L

        val rangeStart = if (days > 1) startOf7Days else startOfToday
        val queryStart = minOf(rangeStart, startOf7Days)

        val dayBuckets = LinkedHashMap<String, Long>()
        val dayLabels = HashMap<String, String>()
        val keyFmt = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        val shortDayFmt = SimpleDateFormat("EEEEE", Locale.US)
        for (i in 6 downTo 0) {
            val dMs = startOfToday - i * 24L * 60L * 60L * 1000L
            val date = Date(dMs)
            val key = keyFmt.format(date)
            dayBuckets[key] = 0L
            dayLabels[key] = shortDayFmt.format(date)
        }

        val appDurationMs = HashMap<String, Long>()
        val appLaunches = HashMap<String, Int>()
        val activeStartByPkg = HashMap<String, Long>()
        var yesterdayTotalMs = 0L

        val events = usm.queryEvents(queryStart, now)
        val event = UsageEvents.Event()
        val myPkg = context.packageName

        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            val pkg = event.packageName ?: continue
            if (pkg == myPkg || isIgnoredSystemPackage(pkg)) continue

            val ts = event.timeStamp
            val isResumed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                event.eventType == UsageEvents.Event.ACTIVITY_RESUMED
            } else {
                @Suppress("DEPRECATION")
                event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND
            }
            val isPaused = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                event.eventType == UsageEvents.Event.ACTIVITY_PAUSED ||
                    event.eventType == UsageEvents.Event.ACTIVITY_STOPPED
            } else {
                @Suppress("DEPRECATION")
                event.eventType == UsageEvents.Event.MOVE_TO_BACKGROUND
            }

            if (isResumed) {
                if (!activeStartByPkg.containsKey(pkg)) {
                    activeStartByPkg[pkg] = ts
                    if (ts >= rangeStart) {
                        appLaunches[pkg] = (appLaunches[pkg] ?: 0) + 1
                    }
                }
            } else if (isPaused) {
                val startTs = activeStartByPkg.remove(pkg) ?: continue
                val delta = (ts - startTs).coerceIn(0L, 4L * 60L * 60L * 1000L)
                if (delta <= 0L) continue

                val key = keyFmt.format(Date(startTs))
                if (dayBuckets.containsKey(key)) {
                    dayBuckets[key] = (dayBuckets[key] ?: 0L) + delta
                }
                if (startTs in startOfYesterday until startOfToday) {
                    yesterdayTotalMs += delta
                }
                if (ts >= rangeStart) {
                    val effectiveDelta = if (startTs < rangeStart) ts - rangeStart else delta
                    appDurationMs[pkg] = (appDurationMs[pkg] ?: 0L) + effectiveDelta
                }
            }
        }

        val pm = context.packageManager
        val appItems = appDurationMs.entries
            .filter { it.value >= 10_000L } // Minimal 10 detik agar bersih
            .sortedByDescending { it.value }
            .take(25)
            .map { (pkg, durationMs) ->
                val label = try {
                    val ai: ApplicationInfo = pm.getApplicationInfo(pkg, 0)
                    pm.getApplicationLabel(ai).toString()
                } catch (_: Exception) {
                    pkg.substringAfterLast('.')
                }
                mapOf(
                    "packageName" to pkg,
                    "appName" to label,
                    "totalMs" to durationMs,
                    "launchCount" to (appLaunches[pkg] ?: 1)
                )
            }

        val totalRangeMs = appDurationMs.values.sum()
        val dailyTotals = dayBuckets.entries.map { (dateKey, ms) ->
            mapOf(
                "dateKey" to dateKey,
                "dayLabel" to (dayLabels[dateKey] ?: ""),
                "totalMinutes" to (ms / 60_000L).toInt()
            )
        }

        return mapOf(
            "hasPermission" to true,
            "totalMs" to totalRangeMs,
            "yesterdayTotalMs" to yesterdayTotalMs,
            "apps" to appItems,
            "dailyTotals" to dailyTotals
        )
    }

    private fun isIgnoredSystemPackage(pkg: String): Boolean {
        return pkg == "android" ||
            pkg == "com.android.systemui" ||
            pkg.contains("launcher", ignoreCase = true) ||
            pkg.contains("inputmethod", ignoreCase = true) ||
            pkg.startsWith("com.transsion.hilauncher") ||
            pkg.startsWith("com.transsion.smartpanel")
    }
}
