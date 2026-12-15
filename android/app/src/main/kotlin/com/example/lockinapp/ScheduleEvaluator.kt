package com.example.lockinapp

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import kotlin.math.ceil

data class PopupContent(
    val reasonBadge: String,
    val title: String,
    val message: String,
    val mediaType: String,
    val mediaPath: String,
    val videoMuted: Boolean,
    val pinnedTasks: List<String>,
    val themeMode: String,
    val themeStyle: String
)

sealed class BlockDecision {
    data object NotTargeted : BlockDecision()
    data class AllowWithTimer(val remainingSeconds: Long) : BlockDecision()
    data class BlockNow(val reasonBadge: String) : BlockDecision()
}

/**
 * Membaca konfigurasi SharedPreferences Flutter ("FlutterSharedPreferences")
 * dan mengevaluasi status blokir (Pomodoro, Jadwal Fokus, Cooldown, & Batas Pemakaian).
 */
class ScheduleEvaluator(context: Context) {

    companion object {
        private const val PREFS_NAME = "FlutterSharedPreferences"
        private const val PREFIX = "flutter."

        private const val KEY_IS_ACTIVE = "${PREFIX}is_blocker_active"
        private const val KEY_BLOCKED_PACKAGES = "${PREFIX}blocked_packages_json"
        private const val KEY_USAGE_LIMIT_MINUTES = "${PREFIX}usage_limit_minutes"
        private const val KEY_USAGE_LIMIT_MODE = "${PREFIX}usage_limit_mode"
        private const val KEY_COOLDOWN_MINUTES = "${PREFIX}cooldown_duration_minutes"
        private const val KEY_UNLOCK_TIMESTAMPS = "${PREFIX}unlock_timestamps_json"
        private const val KEY_DAILY_USAGE_TRACKER = "${PREFIX}daily_usage_tracker_json"
        private const val KEY_POMODORO_FOCUS_UNTIL = "${PREFIX}pomodoro_focus_until"
        private const val KEY_POPUP_TITLE = "${PREFIX}custom_popup_title"
        private const val KEY_POPUP_MESSAGE = "${PREFIX}custom_popup_message"
        private const val KEY_POPUP_MEDIA_TYPE = "${PREFIX}popup_media_type"
        private const val KEY_POPUP_MEDIA_PATH = "${PREFIX}popup_media_path"
        private const val KEY_POPUP_VIDEO_MUTED = "${PREFIX}popup_video_muted"
        private const val KEY_SHOW_PINNED_TASKS = "${PREFIX}show_pinned_tasks_on_popup"
        private const val KEY_PINNED_TASKS = "${PREFIX}pinned_tasks_json"
        private const val KEY_SCHEDULES = "${PREFIX}schedules_json"
        private const val KEY_THEME_MODE = "${PREFIX}app_theme_mode"
        private const val KEY_THEME_STYLE = "${PREFIX}app_theme_style"
        private const val KEY_SYNC_BLOCK_ACROSS_APPS = "${PREFIX}sync_block_across_apps"

        const val MODE_PER_SESSION = "PER_SESSION"
        const val MODE_DAILY_TOTAL = "DAILY_TOTAL"
    }

    private val prefs: SharedPreferences =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun isBlockerActive(): Boolean {
        return prefs.getBoolean(KEY_IS_ACTIVE, false)
    }

    fun isSyncBlockAcrossApps(): Boolean {
        return prefs.getBoolean(KEY_SYNC_BLOCK_ACROSS_APPS, true)
    }

    fun getBlockedPackages(): Set<String> {
        val raw = prefs.getString(KEY_BLOCKED_PACKAGES, null) ?: return emptySet()
        return try {
            val array = JSONArray(raw)
            val set = mutableSetOf<String>()
            for (i in 0 until array.length()) {
                val pkg = array.optString(i)
                if (pkg.isNotEmpty()) set.add(pkg)
            }
            set
        } catch (_: Exception) {
            emptySet()
        }
    }

    fun getUsageLimitMode(): String {
        return prefs.getString(KEY_USAGE_LIMIT_MODE, MODE_PER_SESSION) ?: MODE_PER_SESSION
    }

    fun getUsageLimitMinutes(): Int {
        return getSafeLong(KEY_USAGE_LIMIT_MINUTES, 10L).toInt().coerceAtLeast(1)
    }

    fun getCooldownDurationMinutes(): Int {
        return getSafeLong(KEY_COOLDOWN_MINUTES, 30L).toInt().coerceAtLeast(1)
    }

    fun evaluateApp(packageName: String, nowMs: Long = System.currentTimeMillis()): BlockDecision {
        val blockedPackages = getBlockedPackages()
        if (!blockedPackages.contains(packageName)) {
            return BlockDecision.NotTargeted
        }

        // 1. Cek sesi fokus Pomodoro (strict block bahkan jika saklar umum nonaktif)
        val pomodoroUntil = getSafeLong(KEY_POMODORO_FOCUS_UNTIL, 0L)
        if (nowMs < pomodoroUntil) {
            val remainingMin = ceil((pomodoroUntil - nowMs) / 60000.0).toLong().coerceAtLeast(1)
            return BlockDecision.BlockNow("🔒 Focus Session • ${remainingMin}m left")
        }

        if (!isBlockerActive()) {
            return BlockDecision.NotTargeted
        }

        // 2. Cek jadwal fokus rutin
        val activeScheduleName = findActiveScheduleName(nowMs)
        if (activeScheduleName != null) {
            return BlockDecision.BlockNow("🔒 Focus Schedule • $activeScheduleName")
        }

        // 3. Cek cooldown aktif
        val unlockAt = getUnlockTimestamp(packageName)
        if (nowMs < unlockAt) {
            val remainingMin = ceil((unlockAt - nowMs) / 60000.0).toLong().coerceAtLeast(1)
            return BlockDecision.BlockNow("🔒 Unlocked in ${remainingMin}m")
        }

        // 4. Evaluasi batas waktu pemakaian
        val limitSeconds = getUsageLimitMinutes() * 60L
        return if (getUsageLimitMode() == MODE_DAILY_TOTAL) {
            val usedToday = getDailyUsageSeconds(packageName)
            val remaining = limitSeconds - usedToday
            if (remaining <= 0L) {
                triggerCooldown(packageName, nowMs)
                val cooldownMin = getCooldownDurationMinutes()
                BlockDecision.BlockNow("🔒 Unlocked in ${cooldownMin}m")
            } else {
                BlockDecision.AllowWithTimer(remaining)
            }
        } else {
            BlockDecision.AllowWithTimer(limitSeconds)
        }
    }

    fun triggerCooldown(packageName: String, nowMs: Long = System.currentTimeMillis()): Long {
        val cooldownMs = getCooldownDurationMinutes() * 60_000L
        val unlockAt = nowMs + cooldownMs
        val mapObj = readJsonObject(KEY_UNLOCK_TIMESTAMPS)
        if (isSyncBlockAcrossApps()) {
            val targets = getBlockedPackages().toMutableSet()
            targets.add(packageName)
            for (pkg in targets) {
                mapObj.put(pkg, unlockAt)
            }
        } else {
            mapObj.put(packageName, unlockAt)
        }
        prefs.edit().putString(KEY_UNLOCK_TIMESTAMPS, mapObj.toString()).apply()
        return unlockAt
    }

    fun addDailyUsageSeconds(packageName: String, deltaSeconds: Long) {
        if (deltaSeconds <= 0L) return
        val today = todayDateKey()
        val root = readJsonObject(KEY_DAILY_USAGE_TRACKER)
        val storedDate = root.optString("date_key", "")
        val usageObj = if (storedDate == today) {
            root.optJSONObject("usage") ?: JSONObject()
        } else {
            JSONObject()
        }

        val current = usageObj.optLong(packageName, 0L)
        usageObj.put(packageName, current + deltaSeconds)

        val updated = JSONObject().apply {
            put("date_key", today)
            put("usage", usageObj)
        }
        prefs.edit().putString(KEY_DAILY_USAGE_TRACKER, updated.toString()).apply()
    }

    fun getDailyUsageSeconds(packageName: String): Long {
        val today = todayDateKey()
        val root = readJsonObject(KEY_DAILY_USAGE_TRACKER)
        if (root.optString("date_key", "") != today) {
            return 0L
        }
        val usageObj = root.optJSONObject("usage") ?: return 0L
        return usageObj.optLong(packageName, 0L)
    }

    fun buildPopupContent(reasonBadge: String): PopupContent {
        val title = prefs.getString(KEY_POPUP_TITLE, null)
            ?.takeIf { it.isNotBlank() }
            ?: "Take a Breather!"
        val themeStyle = prefs.getString(KEY_THEME_STYLE, "casual") ?: "casual"
        val message = prefs.getString(KEY_POPUP_MESSAGE, null)
            ?.takeIf { it.isNotBlank() }
            ?: if (themeStyle == "anime") {
                "\"Pattern Orange detected on social feed. Returning to mission.\""
            } else {
                "Time's up for scrolling. Let's get back to your rhythm."
            }
        val mediaType = prefs.getString(KEY_POPUP_MEDIA_TYPE, "NONE") ?: "NONE"
        val mediaPath = prefs.getString(KEY_POPUP_MEDIA_PATH, "") ?: ""
        val videoMuted = prefs.getBoolean(KEY_POPUP_VIDEO_MUTED, true)
        val showPinned = prefs.getBoolean(KEY_SHOW_PINNED_TASKS, true)
        val pinnedTasks = if (showPinned) getPinnedTasks() else emptyList()
        val themeMode = prefs.getString(KEY_THEME_MODE, "dark") ?: "dark"

        return PopupContent(
            reasonBadge = reasonBadge,
            title = title,
            message = message,
            mediaType = mediaType,
            mediaPath = mediaPath,
            videoMuted = videoMuted,
            pinnedTasks = pinnedTasks,
            themeMode = themeMode,
            themeStyle = themeStyle
        )
    }

    private fun getUnlockTimestamp(packageName: String): Long {
        val mapObj = readJsonObject(KEY_UNLOCK_TIMESTAMPS)
        if (!isSyncBlockAcrossApps()) {
            return mapObj.optLong(packageName, 0L)
        }
        var maxUnlockAt = mapObj.optLong(packageName, 0L)
        for (pkg in getBlockedPackages()) {
            val ts = mapObj.optLong(pkg, 0L)
            if (ts > maxUnlockAt) {
                maxUnlockAt = ts
            }
        }
        return maxUnlockAt
    }

    private fun getPinnedTasks(): List<String> {
        val raw = prefs.getString(KEY_PINNED_TASKS, null) ?: return emptyList()
        return try {
            val array = JSONArray(raw)
            val result = mutableListOf<String>()
            for (i in 0 until minOf(array.length(), 3)) {
                val item = array.optString(i)
                if (item.isNotBlank()) result.add(item)
            }
            result
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun findActiveScheduleName(nowMs: Long): String? {
        val raw = prefs.getString(KEY_SCHEDULES, null) ?: return null
        return try {
            val array = JSONArray(raw)
            val cal = Calendar.getInstance().apply { timeInMillis = nowMs }
            // Konversi Calendar.DAY_OF_WEEK (Sun=1..Sat=7) ke ISO (Mon=1..Sun=7)
            val isoDay = when (cal.get(Calendar.DAY_OF_WEEK)) {
                Calendar.MONDAY -> 1
                Calendar.TUESDAY -> 2
                Calendar.WEDNESDAY -> 3
                Calendar.THURSDAY -> 4
                Calendar.FRIDAY -> 5
                Calendar.SATURDAY -> 6
                Calendar.SUNDAY -> 7
                else -> 1
            }
            val currentMinutes = cal.get(Calendar.HOUR_OF_DAY) * 60 + cal.get(Calendar.MINUTE)

            for (i in 0 until array.length()) {
                val obj = array.optJSONObject(i) ?: continue
                if (!obj.optBoolean("enabled", true)) continue

                val startMinutes = obj.optInt("startHour", 0) * 60 + obj.optInt("startMinute", 0)
                val endMinutes = obj.optInt("endHour", 0) * 60 + obj.optInt("endMinute", 0)
                val daysArray = obj.optJSONArray("days") ?: continue

                val days = mutableSetOf<Int>()
                for (d in 0 until daysArray.length()) {
                    days.add(daysArray.optInt(d))
                }

                val isMatch = if (startMinutes <= endMinutes) {
                    days.contains(isoDay) && currentMinutes in startMinutes until endMinutes
                } else {
                    // Jadwal lintas tengah malam (misal 22:00 - 06:00)
                    val prevIsoDay = if (isoDay == 1) 7 else isoDay - 1
                    (days.contains(isoDay) && currentMinutes >= startMinutes) ||
                        (days.contains(prevIsoDay) && currentMinutes < endMinutes)
                }

                if (isMatch) {
                    return obj.optString("name", "Fokus")
                }
            }
            null
        } catch (_: Exception) {
            null
        }
    }

    private fun readJsonObject(key: String): JSONObject {
        val raw = prefs.getString(key, null) ?: return JSONObject()
        return try {
            JSONObject(raw)
        } catch (_: Exception) {
            JSONObject()
        }
    }

    private fun getSafeLong(key: String, defaultValue: Long): Long {
        val all = prefs.all
        val value = all[key] ?: return defaultValue
        return when (value) {
            is Long -> value
            is Int -> value.toLong()
            is String -> value.toLongOrNull() ?: defaultValue
            else -> defaultValue
        }
    }

    private fun todayDateKey(): String {
        val sdf = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        return sdf.format(Date())
    }
}
