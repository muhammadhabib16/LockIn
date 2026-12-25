package com.example.lockinapp

import android.Manifest
import android.annotation.SuppressLint
import android.app.AlarmManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {

    companion object {
        const val EXTRA_WIDGET_ACTION = "extra_widget_action"
        private const val CHANNEL_NAME = "com.bos.productivity/blocker"
        private const val CALENDAR_CHANNEL_NAME = "com.bos.productivity/calendar"
        private const val REQ_CALENDAR_PERMISSIONS = 4201
        private const val REQ_ACTIVITY_PERMISSION = 4202
    }

    private val backgroundExecutor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private lateinit var calendarHelper: CalendarHelper
    private lateinit var usageAnalyticsHelper: UsageAnalyticsHelper
    private lateinit var stepsHelper: StepsHelper
    private lateinit var ambiencePlayer: AmbienceAudioPlayer
    private var blockerChannel: MethodChannel? = null
    private var pendingWidgetAction: String? = null
    private var pendingCalendarPermissionResult: MethodChannel.Result? = null
    private var pendingActivityPermissionResult: MethodChannel.Result? = null
    private var keepScreenOnOverride: Boolean? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        captureWidgetAction(intent, notifyLive = false)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureWidgetAction(intent, notifyLive = true)
    }

    private fun captureWidgetAction(intent: Intent?, notifyLive: Boolean) {
        val action = intent?.getStringExtra(EXTRA_WIDGET_ACTION) ?: return
        intent.removeExtra(EXTRA_WIDGET_ACTION)
        pendingWidgetAction = action
        if (notifyLive) {
            mainHandler.post {
                blockerChannel?.invokeMethod("onWidgetAction", action)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        calendarHelper = CalendarHelper(this)
        usageAnalyticsHelper = UsageAnalyticsHelper(this)
        stepsHelper = StepsHelper(this)
        ambiencePlayer = AmbienceAudioPlayer()

        val channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_NAME
        )
        blockerChannel = channel
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "hasOverlayPermission" -> {
                    result.success(hasOverlayPermission())
                }
                "requestOverlayPermission" -> {
                    requestOverlayPermission()
                    result.success(true)
                }
                "hasUsageAccessPermission" -> {
                    result.success(AppBlockerService.hasUsageAccessPermission(this))
                }
                "openUsageAccessSettings" -> {
                    openUsageAccessSettings()
                    result.success(true)
                }
                "syncBlockerService" -> {
                    AppBlockerService.syncServiceState(this)
                    result.success(true)
                }
                "hasExactAlarmPermission" -> {
                    result.success(hasExactAlarmPermission())
                }
                "requestExactAlarmPermission" -> {
                    requestExactAlarmPermission()
                    result.success(true)
                }
                "setKeepScreenOn" -> {
                    val keepOn = call.argument<Boolean>("enabled") ?: false
                    keepScreenOnOverride = keepOn
                    applyKeepScreenOn(keepOn)
                    result.success(true)
                }
                "hasNotificationPermission" -> {
                    result.success(hasNotificationPermission())
                }
                "openNotificationSettings" -> {
                    openNotificationSettings()
                    result.success(true)
                }
                "getLocalTimezone" -> {
                    result.success(java.util.TimeZone.getDefault().id)
                }
                "setAmbienceAudio" -> {
                    val mode = call.argument<String>("mode") ?: "mute"
                    val volume = (call.argument<Number>("volume"))?.toFloat() ?: 0.65f
                    if (::ambiencePlayer.isInitialized) {
                        ambiencePlayer.setAmbience(mode, volume)
                    }
                    result.success(true)
                }
                "refreshHomeWidgets" -> {
                    LockInStreakWidgetProvider.requestUpdate(this)
                    LockInTasksWidgetProvider.requestUpdate(this)
                    result.success(true)
                }
                "consumePendingWidgetAction" -> {
                    val action = pendingWidgetAction
                    pendingWidgetAction = null
                    result.success(action)
                }
                "isBatteryOptimizationIgnored" -> {
                    result.success(isBatteryOptimizationIgnored())
                }
                "requestIgnoreBatteryOptimization" -> {
                    requestIgnoreBatteryOptimization()
                    result.success(true)
                }
                "getInstalledApps" -> {
                    loadInstalledAppsAsync(result)
                }
                "getScreenTimeAnalytics" -> {
                    val days = (call.argument<Number>("days"))?.toInt() ?: 1
                    backgroundExecutor.execute {
                        try {
                            val data = usageAnalyticsHelper.getScreenTimeAnalytics(days)
                            mainHandler.post { result.success(data) }
                        } catch (e: Exception) {
                            mainHandler.post {
                                result.error("ANALYTICS_ERROR", e.message, null)
                            }
                        }
                    }
                }
                "hasActivityPermission" -> {
                    result.success(stepsHelper.hasActivityPermission())
                }
                "requestActivityPermission" -> {
                    if (stepsHelper.hasActivityPermission()) {
                        result.success(true)
                    } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        pendingActivityPermissionResult = result
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(Manifest.permission.ACTIVITY_RECOGNITION),
                            REQ_ACTIVITY_PERMISSION
                        )
                    } else {
                        result.success(true)
                    }
                }
                "getTodaySensorSteps" -> {
                    stepsHelper.readTodaySteps { steps ->
                        mainHandler.post {
                            result.success(
                                mapOf(
                                    "steps" to steps,
                                    "hasSensor" to stepsHelper.hasStepSensor(),
                                    "hasPermission" to stepsHelper.hasActivityPermission()
                                )
                            )
                        }
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CALENDAR_CHANNEL_NAME
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasCalendarPermission" -> {
                    result.success(calendarHelper.hasPermissions())
                }
                "requestCalendarPermission" -> {
                    if (calendarHelper.hasPermissions()) {
                        result.success(true)
                    } else {
                        pendingCalendarPermissionResult = result
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(
                                Manifest.permission.READ_CALENDAR,
                                Manifest.permission.WRITE_CALENDAR
                            ),
                            REQ_CALENDAR_PERMISSIONS
                        )
                    }
                }
                "getCalendars" -> {
                    backgroundExecutor.execute {
                        try {
                            val calendars = calendarHelper.getCalendars()
                            mainHandler.post { result.success(calendars) }
                        } catch (e: Exception) {
                            mainHandler.post {
                                result.error("CALENDAR_LIST_ERROR", e.message, null)
                            }
                        }
                    }
                }
                "getEvents" -> {
                    val startMs = (call.argument<Number>("startMs"))?.toLong() ?: 0L
                    val endMs = (call.argument<Number>("endMs"))?.toLong() ?: 0L
                    backgroundExecutor.execute {
                        try {
                            val events = calendarHelper.getEvents(startMs, endMs)
                            mainHandler.post { result.success(events) }
                        } catch (e: Exception) {
                            mainHandler.post {
                                result.error("CALENDAR_EVENTS_ERROR", e.message, null)
                            }
                        }
                    }
                }
                "createEvent" -> {
                    val calendarId = call.argument<String>("calendarId")?.toLongOrNull()
                    val title = call.argument<String>("title") ?: ""
                    val description = call.argument<String>("description") ?: ""
                    val startMs = (call.argument<Number>("startMs"))?.toLong() ?: 0L
                    val endMs = (call.argument<Number>("endMs"))?.toLong() ?: 0L
                    val allDay = call.argument<Boolean>("allDay") ?: false

                    if (calendarId == null || title.isBlank()) {
                        result.error("INVALID_ARGS", "calendarId dan title wajib diisi", null)
                        return@setMethodCallHandler
                    }
                    backgroundExecutor.execute {
                        try {
                            val eventId = calendarHelper.createEvent(
                                calendarId = calendarId,
                                title = title,
                                description = description,
                                startMs = startMs,
                                endMs = endMs,
                                allDay = allDay
                            )
                            mainHandler.post { result.success(eventId) }
                        } catch (e: Exception) {
                            mainHandler.post {
                                result.error("CALENDAR_CREATE_ERROR", e.message, null)
                            }
                        }
                    }
                }
                "updateEvent" -> {
                    val eventId = call.argument<String>("eventId")?.toLongOrNull()
                    val title = call.argument<String>("title") ?: ""
                    val description = call.argument<String>("description") ?: ""
                    val startMs = (call.argument<Number>("startMs"))?.toLong() ?: 0L
                    val endMs = (call.argument<Number>("endMs"))?.toLong() ?: 0L
                    val allDay = call.argument<Boolean>("allDay") ?: false

                    if (eventId == null || title.isBlank()) {
                        result.error("INVALID_ARGS", "eventId dan title wajib diisi", null)
                        return@setMethodCallHandler
                    }
                    backgroundExecutor.execute {
                        try {
                            val updated = calendarHelper.updateEvent(
                                eventId = eventId,
                                title = title,
                                description = description,
                                startMs = startMs,
                                endMs = endMs,
                                allDay = allDay
                            )
                            mainHandler.post { result.success(updated) }
                        } catch (e: Exception) {
                            mainHandler.post {
                                result.error("CALENDAR_UPDATE_ERROR", e.message, null)
                            }
                        }
                    }
                }
                "deleteEvent" -> {
                    val eventId = call.argument<String>("eventId")?.toLongOrNull()
                    if (eventId == null) {
                        result.error("INVALID_ARGS", "eventId wajib diisi", null)
                        return@setMethodCallHandler
                    }
                    backgroundExecutor.execute {
                        try {
                            val deleted = calendarHelper.deleteEvent(eventId)
                            mainHandler.post { result.success(deleted) }
                        } catch (e: Exception) {
                            mainHandler.post {
                                result.error("CALENDAR_DELETE_ERROR", e.message, null)
                            }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_CALENDAR_PERMISSIONS) {
            val granted = grantResults.isNotEmpty() &&
                grantResults.all { it == PackageManager.PERMISSION_GRANTED }
            pendingCalendarPermissionResult?.success(granted)
            pendingCalendarPermissionResult = null
        } else if (requestCode == REQ_ACTIVITY_PERMISSION) {
            val granted = grantResults.isNotEmpty() &&
                grantResults.all { it == PackageManager.PERMISSION_GRANTED }
            pendingActivityPermissionResult?.success(granted)
            pendingActivityPermissionResult = null
        }
    }

    override fun onResume() {
        super.onResume()
        applyKeepScreenOn(shouldKeepScreenOnNow())
        AppBlockerService.syncServiceState(this)
        LockInStreakWidgetProvider.requestUpdate(this)
        LockInTasksWidgetProvider.requestUpdate(this)
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) {
            applyKeepScreenOn(shouldKeepScreenOnNow())
        }
    }

    override fun onDestroy() {
        applyKeepScreenOn(false)
        if (::ambiencePlayer.isInitialized) {
            ambiencePlayer.release()
        }
        blockerChannel = null
        backgroundExecutor.shutdown()
        super.onDestroy()
    }

    private fun applyKeepScreenOn(enabled: Boolean) {
        runOnUiThread {
            if (enabled) {
                window.addFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                window.decorView.keepScreenOn = true
                findViewById<android.view.View>(android.R.id.content)?.keepScreenOn = true
            } else {
                window.clearFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                window.decorView.keepScreenOn = false
                findViewById<android.view.View>(android.R.id.content)?.keepScreenOn = false
            }
        }
    }

    private fun shouldKeepScreenOnNow(): Boolean {
        keepScreenOnOverride?.let { return it }
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val enabled = prefs.getBoolean("flutter.pomodoro_keep_screen_on", true)
        if (!enabled) return false
        val raw = prefs.all["flutter.pomodoro_end_at"]
        val endAtMs = when (raw) {
            is Long -> raw
            is Int -> raw.toLong()
            is String -> raw.toLongOrNull() ?: 0L
            else -> 0L
        }
        return endAtMs > System.currentTimeMillis()
    }

    private fun hasOverlayPermission(): Boolean {
        return Settings.canDrawOverlays(this)
    }

    private fun requestOverlayPermission() {
        val intent = Intent(
            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
            Uri.parse("package:$packageName")
        ).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
    }

    private fun openUsageAccessSettings() {
        try {
            val intent = Intent(
                Settings.ACTION_USAGE_ACCESS_SETTINGS,
                Uri.parse("package:$packageName")
            ).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
        } catch (_: Exception) {
            val fallback = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(fallback)
        }
    }

    private fun hasExactAlarmPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarmManager.canScheduleExactAlarms()
        } else {
            true
        }
    }

    private fun requestExactAlarmPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            try {
                val intent = Intent(
                    Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                    Uri.parse("package:$packageName")
                ).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
            } catch (_: Exception) {
                try {
                    val fallback = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    startActivity(fallback)
                } catch (_: Exception) {
                    val details = Intent(
                        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.parse("package:$packageName")
                    ).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    startActivity(details)
                }
            }
        }
    }

    private fun hasNotificationPermission(): Boolean {
        val enabledInSystem = NotificationManagerCompat.from(this).areNotificationsEnabled()
        if (!enabledInSystem) return false
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    private fun openNotificationSettings() {
        try {
            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                    putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
            } else {
                Intent(
                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    Uri.parse("package:$packageName")
                ).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
            }
            startActivity(intent)
        } catch (_: Exception) {
            val fallback = Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.parse("package:$packageName")
            ).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(fallback)
        }
    }

    private fun isBatteryOptimizationIgnored(): Boolean {
        val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        return powerManager.isIgnoringBatteryOptimizations(packageName)
    }

    @SuppressLint("BatteryLife")
    private fun requestIgnoreBatteryOptimization() {
        try {
            val intent = Intent(
                Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                Uri.parse("package:$packageName")
            ).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
        } catch (_: Exception) {
            val fallbackIntent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(fallbackIntent)
        }
    }

    private fun loadInstalledAppsAsync(result: MethodChannel.Result) {
        backgroundExecutor.execute {
            try {
                val pm = packageManager
                val launcherIntent = Intent(Intent.ACTION_MAIN, null).apply {
                    addCategory(Intent.CATEGORY_LAUNCHER)
                }
                val resolveInfos = pm.queryIntentActivities(launcherIntent, 0)
                val seenPackages = mutableSetOf<String>()
                val apps = mutableListOf<Map<String, String>>()

                for (info in resolveInfos) {
                    val pkg = info.activityInfo.packageName
                    if (pkg == packageName || !seenPackages.add(pkg)) continue
                    val label = info.loadLabel(pm).toString()
                    apps.add(
                        mapOf(
                            "name" to label,
                            "packageName" to pkg
                        )
                    )
                }

                apps.sortBy { it["name"]?.lowercase() }
                mainHandler.post { result.success(apps) }
            } catch (e: Exception) {
                mainHandler.post {
                    result.error("INSTALLED_APPS_ERROR", e.message, null)
                }
            }
        }
    }
}
