package com.example.lockinapp

import android.app.AppOpsManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.Process
import android.os.SystemClock
import android.provider.Settings
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat

/**
 * Foreground Service berbasis UsageStatsManager (tanpa AccessibilityService).
 * 100% aman berdampingan dengan semua aplikasi perbankan (Livin', BRImo, myBCA, BCA mobile, dll.).
 * Otomatis berhenti polling (0% CPU) saat layar dimatikan (ACTION_SCREEN_OFF).
 */
class AppBlockerService : Service() {

    companion object {
        private const val TAG = "LockInBlocker"
        private const val CHANNEL_ID = "lockin_blocker_guard_channel"
        private const val TIMER_CHANNEL_ID = "lockin_active_timer_channel"
        private const val NOTIFICATION_ID = 4100
        private const val POLL_INTERVAL_MS = 1500L
        private const val MAX_WAKELOCK_TIMEOUT_MS = 4L * 60L * 60L * 1000L

        fun hasUsageAccessPermission(context: Context): Boolean {
            val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
            val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                appOps.unsafeCheckOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName
                )
            } else {
                @Suppress("DEPRECATION")
                appOps.checkOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName
                )
            }
            return mode == AppOpsManager.MODE_ALLOWED
        }

        fun hasBlockerPermissions(context: Context): Boolean {
            return hasUsageAccessPermission(context) && Settings.canDrawOverlays(context)
        }

        private fun readLongPref(context: Context, key: String): Long {
            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val raw = prefs.all[key]
            return when (raw) {
                is Long -> raw
                is Int -> raw.toLong()
                is String -> raw.toLongOrNull() ?: 0L
                else -> 0L
            }
        }

        fun readPomodoroEndAtMs(context: Context): Long {
            return maxOf(
                readLongPref(context, "flutter.pomodoro_end_at"),
                readLongPref(context, "flutter.pomodoro_focus_until")
            )
        }

        fun isPomodoroActive(context: Context): Boolean {
            return readPomodoroEndAtMs(context) > System.currentTimeMillis()
        }

        fun shouldRun(context: Context): Boolean {
            if (isPomodoroActive(context)) {
                return true
            }
            if (!hasBlockerPermissions(context)) {
                return false
            }
            return ScheduleEvaluator(context).isBlockerActive()
        }

        fun syncServiceState(context: Context) {
            if (shouldRun(context)) {
                start(context)
            } else {
                stop(context)
            }
        }

        fun start(context: Context) {
            val intent = Intent(context, AppBlockerService::class.java)
            try {
                ContextCompat.startForegroundService(context, intent)
            } catch (e: Exception) {
                Log.w(TAG, "Failed to start AppBlockerService", e)
            }
        }

        fun stop(context: Context) {
            try {
                context.stopService(Intent(context, AppBlockerService::class.java))
            } catch (e: Exception) {
                Log.w(TAG, "Failed to stop AppBlockerService", e)
            }
        }
    }

    private lateinit var evaluator: ScheduleEvaluator
    private lateinit var overlayManager: OverlayManager
    private lateinit var usageStatsManager: UsageStatsManager

    private val mainHandler = Handler(Looper.getMainLooper())
    private var pollRunnable: Runnable? = null
    private var timerWakeLock: PowerManager.WakeLock? = null
    private var timerExpiryRunnable: Runnable? = null

    private var lastKnownForegroundPkg: String? = null
    private var trackedTargetPackage: String? = null
    private var targetSessionStartElapsedMs: Long = 0L
    private var lastDailyFlushElapsedMs: Long = 0L
    private var waitingForUserDismiss: Boolean = false
    private var isScreenInteractive: Boolean = true
    private var isScreenReceiverRegistered: Boolean = false

    private val screenStateReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            when (intent?.action) {
                Intent.ACTION_SCREEN_OFF -> {
                    isScreenInteractive = false
                    flushDailyUsageIfNeeded()
                    stopPolling()
                    resetTrackingSession()
                    waitingForUserDismiss = false
                    overlayManager.hideOverlay()
                }
                Intent.ACTION_SCREEN_ON, Intent.ACTION_USER_PRESENT -> {
                    isScreenInteractive = true
                    if (hasBlockerPermissions(this@AppBlockerService)) {
                        startPolling()
                    }
                }
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        evaluator = ScheduleEvaluator(this)
        overlayManager = OverlayManager(this)
        usageStatsManager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager

        val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        isScreenInteractive = powerManager.isInteractive

        registerScreenReceiver()
        syncTimerKeepAlive()
        startForegroundSafe()
        if (isScreenInteractive && hasBlockerPermissions(this)) {
            startPolling()
        }
        Log.d(TAG, "AppBlockerService (UsageStats + Timer KeepAlive FGS) created")
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        syncTimerKeepAlive()
        startForegroundSafe()
        if (!shouldRun(this)) {
            stopSelf()
            return START_NOT_STICKY
        }
        if (isScreenInteractive && hasBlockerPermissions(this) && pollRunnable == null) {
            startPolling()
        } else if (!hasBlockerPermissions(this)) {
            stopPolling()
        }
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        timerExpiryRunnable?.let { mainHandler.removeCallbacks(it) }
        timerExpiryRunnable = null
        releaseTimerWakeLock()
        flushDailyUsageIfNeeded()
        stopPolling()
        resetTrackingSession()
        waitingForUserDismiss = false
        if (::overlayManager.isInitialized) {
            overlayManager.hideOverlay()
        }
        unregisterScreenReceiver()
        super.onDestroy()
    }

    private fun syncTimerKeepAlive() {
        timerExpiryRunnable?.let { mainHandler.removeCallbacks(it) }
        timerExpiryRunnable = null

        val endAtMs = readPomodoroEndAtMs(this)
        val remainingMs = endAtMs - System.currentTimeMillis()
        if (remainingMs > 0L) {
            val timeoutMs = (remainingMs + 15_000L).coerceIn(15_000L, MAX_WAKELOCK_TIMEOUT_MS)
            try {
                val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
                val wakeLock = timerWakeLock ?: powerManager.newWakeLock(
                    PowerManager.PARTIAL_WAKE_LOCK,
                    "LockIn:FocusTimerKeepAlive"
                ).apply {
                    setReferenceCounted(false)
                    timerWakeLock = this
                }
                wakeLock.acquire(timeoutMs)
            } catch (e: Exception) {
                Log.w(TAG, "Failed to acquire timer WakeLock", e)
            }

            val runnable = Runnable {
                timerExpiryRunnable = null
                syncTimerKeepAlive()
                if (!shouldRun(this@AppBlockerService)) {
                    stopSelf()
                } else {
                    startForegroundSafe()
                }
            }
            timerExpiryRunnable = runnable
            mainHandler.postDelayed(runnable, remainingMs + 1_500L)
        } else {
            releaseTimerWakeLock()
        }
    }

    private fun releaseTimerWakeLock() {
        try {
            if (timerWakeLock?.isHeld == true) {
                timerWakeLock?.release()
            }
        } catch (e: Exception) {
            Log.w(TAG, "Failed to release timer WakeLock", e)
        } finally {
            timerWakeLock = null
        }
    }

    private fun startForegroundSafe() {
        val notification = buildGuardNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun buildGuardNotification(): Notification {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val endAtMs = readPomodoroEndAtMs(this)
        val isTimerActive = endAtMs > System.currentTimeMillis()

        if (isTimerActive) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val timerChannel = NotificationChannel(
                    TIMER_CHANNEL_ID,
                    "LockIn Active Timer",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Menjaga timer fokus LockIn tetap hidup di latar belakang."
                    setShowBadge(false)
                    enableLights(false)
                    enableVibration(false)
                    setSound(null, null)
                }
                manager.createNotificationChannel(timerChannel)
            }

            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val phaseRaw = prefs.getString("flutter.pomodoro_phase", "focus")
            val phaseLabel = when (phaseRaw) {
                "shortBreak" -> "Istirahat Pendek"
                "longBreak" -> "Istirahat Panjang"
                else -> "Sesi Fokus"
            }
            val sessionLabel = prefs.getString("flutter.pomodoro_session_label", "")?.trim().orEmpty()
            val title = if (sessionLabel.isNotEmpty()) {
                "$phaseLabel • $sessionLabel"
            } else {
                "LockIn • $phaseLabel Aktif"
            }
            val contentText = if (hasBlockerPermissions(this)) {
                "Aplikasi terblokir & sesi tetap aktif"
            } else {
                "Menjaga timer & sesi fokus tetap hidup"
            }

            val launchIntent = Intent(this, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                putExtra(MainActivity.EXTRA_WIDGET_ACTION, "open_timer")
            }
            val pendingIntent = PendingIntent.getActivity(
                this,
                1,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            return NotificationCompat.Builder(this, TIMER_CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(contentText)
                .setPriority(NotificationCompat.PRIORITY_LOW)
                .setWhen(endAtMs)
                .setShowWhen(true)
                .setUsesChronometer(true)
                .setOnlyAlertOnce(true)
                .setOngoing(true)
                .setSilent(true)
                .setContentIntent(pendingIntent)
                .apply {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                        setChronometerCountDown(true)
                    }
                }
                .build()
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "LockIn Focus Guard",
                NotificationManager.IMPORTANCE_MIN
            ).apply {
                description = "Menjaga pemantau App Blocker aktif di latar belakang tanpa mengganggu."
                setShowBadge(false)
                enableLights(false)
                enableVibration(false)
                setSound(null, null)
            }
            manager.createNotificationChannel(channel)
        }

        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        val pendingIntent = if (launchIntent != null) {
            PendingIntent.getActivity(
                this,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        } else {
            null
        }

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("LockIn Focus Guard Active")
            .setContentText("Melindungi fokusmu di latar belakang")
            .setPriority(NotificationCompat.PRIORITY_MIN)
            .setOngoing(true)
            .setSilent(true)
            .apply {
                if (pendingIntent != null) setContentIntent(pendingIntent)
            }
            .build()
    }

    private fun startPolling() {
        if (!hasBlockerPermissions(this) || pollRunnable != null) return
        val runnable = object : Runnable {
            override fun run() {
                if (!isScreenInteractive) {
                    pollRunnable = null
                    return
                }
                if (!shouldRun(this@AppBlockerService)) {
                    stopSelf()
                    return
                }
                if (!hasBlockerPermissions(this@AppBlockerService)) {
                    pollRunnable = null
                    return
                }

                pollForegroundApp()
                mainHandler.postDelayed(this, POLL_INTERVAL_MS)
            }
        }
        pollRunnable = runnable
        mainHandler.post(runnable)
    }

    private fun stopPolling() {
        pollRunnable?.let { mainHandler.removeCallbacks(it) }
        pollRunnable = null
    }

    private fun pollForegroundApp() {
        if (overlayManager.isShowing && waitingForUserDismiss) {
            return
        }

        val detectedPkg = queryLatestForegroundPackage()
        if (!detectedPkg.isNullOrBlank() && !isTransientSystemOverlay(detectedPkg)) {
            lastKnownForegroundPkg = detectedPkg
        }

        val activePkg = lastKnownForegroundPkg ?: return

        // Jika berpindah keluar dari aplikasi target sebelumnya
        if (trackedTargetPackage != null && trackedTargetPackage != activePkg) {
            flushDailyUsageIfNeeded()
            resetTrackingSession()
        }

        // Jangan blokir LockIn sendiri
        if (activePkg == packageName) {
            if (overlayManager.isShowing && !waitingForUserDismiss) {
                overlayManager.hideOverlay()
            }
            return
        }

        when (val decision = evaluator.evaluateApp(activePkg)) {
            is BlockDecision.NotTargeted -> {
                resetTrackingSession()
                if (overlayManager.isShowing && !waitingForUserDismiss) {
                    overlayManager.hideOverlay()
                }
            }
            is BlockDecision.BlockNow -> {
                resetTrackingSession()
                showBlockOverlay(decision.reasonBadge)
            }
            is BlockDecision.AllowWithTimer -> {
                val nowElapsed = SystemClock.elapsedRealtime()
                if (trackedTargetPackage != activePkg) {
                    trackedTargetPackage = activePkg
                    targetSessionStartElapsedMs = nowElapsed
                    lastDailyFlushElapsedMs = nowElapsed
                    Log.d(TAG, "Tracking target app: $activePkg (limit ${evaluator.getUsageLimitMinutes()}m)")
                }

                // Flush akumulasi harian tiap 6 detik
                if (nowElapsed - lastDailyFlushElapsedMs >= 6000L) {
                    flushDailyUsageIfNeeded()
                }

                val sessionElapsedSec = (nowElapsed - targetSessionStartElapsedMs) / 1000L
                val pendingDailySec = (nowElapsed - lastDailyFlushElapsedMs) / 1000L
                val limitSeconds = evaluator.getUsageLimitMinutes() * 60L

                val totalUsedSec =
                    if (evaluator.getUsageLimitMode() == ScheduleEvaluator.MODE_DAILY_TOTAL) {
                        evaluator.getDailyUsageSeconds(activePkg) + pendingDailySec
                    } else {
                        sessionElapsedSec
                    }

                if (totalUsedSec >= limitSeconds) {
                    Log.d(TAG, "Limit reached for $activePkg ($totalUsedSec / $limitSeconds s)")
                    flushDailyUsageIfNeeded()
                    resetTrackingSession()
                    evaluator.triggerCooldown(activePkg)
                    val cooldownMin = evaluator.getCooldownDurationMinutes()
                    showBlockOverlay("🔒 Unlocked in ${cooldownMin}m")
                }
            }
        }
    }

    /**
     * Membaca UsageEvents dalam 10 detik terakhir untuk menemukan aplikasi foreground terbaru.
     */
    private fun queryLatestForegroundPackage(): String? {
        return try {
            val now = System.currentTimeMillis()
            val windowMs = if (lastKnownForegroundPkg == null) 60_000L else 10_000L
            val events = usageStatsManager.queryEvents(now - windowMs, now)
            val event = UsageEvents.Event()
            var latestPkg: String? = null
            var latestTime = 0L

            while (events.hasNextEvent()) {
                events.getNextEvent(event)
                val isResumed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    event.eventType == UsageEvents.Event.ACTIVITY_RESUMED
                } else {
                    @Suppress("DEPRECATION")
                    event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND
                }
                if (isResumed && event.timeStamp >= latestTime) {
                    val pkg = event.packageName
                    if (!pkg.isNullOrBlank() && !isTransientSystemOverlay(pkg)) {
                        latestPkg = pkg
                        latestTime = event.timeStamp
                    }
                }
            }
            latestPkg
        } catch (e: Exception) {
            Log.w(TAG, "Failed to query usage events", e)
            null
        }
    }

    private fun showBlockOverlay(reasonBadge: String) {
        val wasAlreadyShowing = overlayManager.isShowing
        waitingForUserDismiss = true

        val content = evaluator.buildPopupContent(reasonBadge)
        overlayManager.showOverlay(
            content = content,
            onGoHome = {
                waitingForUserDismiss = false
                lastKnownForegroundPkg = null
                navigateToHome()
            },
            onOpenApp = {
                waitingForUserDismiss = false
                lastKnownForegroundPkg = packageName
                val launchIntent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                }
                if (launchIntent != null) {
                    startActivity(launchIntent)
                }
            }
        )

        // Dorong TikTok / IG Reels / YouTube Shorts ke background agar video & audio 100% berhenti
        if (!wasAlreadyShowing) {
            mainHandler.postDelayed({
                if (overlayManager.isShowing && waitingForUserDismiss) {
                    navigateToHome()
                }
            }, 80L)
        }
    }

    private fun navigateToHome() {
        try {
            val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                addCategory(Intent.CATEGORY_HOME)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(homeIntent)
        } catch (e: Exception) {
            Log.w(TAG, "Could not navigate to Home", e)
        }
    }

    private fun resetTrackingSession() {
        trackedTargetPackage = null
        targetSessionStartElapsedMs = 0L
        lastDailyFlushElapsedMs = 0L
    }

    private fun flushDailyUsageIfNeeded() {
        val pkg = trackedTargetPackage ?: return
        if (lastDailyFlushElapsedMs <= 0L) return
        val nowElapsed = SystemClock.elapsedRealtime()
        val deltaSec = (nowElapsed - lastDailyFlushElapsedMs) / 1000L
        lastDailyFlushElapsedMs = nowElapsed
        if (deltaSec > 0L && evaluator.getUsageLimitMode() == ScheduleEvaluator.MODE_DAILY_TOTAL) {
            evaluator.addDailyUsageSeconds(pkg, deltaSec)
        }
    }

    private fun isTransientSystemOverlay(pkg: String): Boolean {
        if (pkg == "android" ||
            pkg == "com.android.systemui" ||
            pkg == "com.google.android.permissioncontroller" ||
            pkg == "com.android.permissioncontroller" ||
            pkg.startsWith("com.transsion.smartpanel") ||
            pkg.startsWith("com.transsion.kolun")
        ) {
            return true
        }
        val defaultIme = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.DEFAULT_INPUT_METHOD
        )
        if (!defaultIme.isNullOrBlank()) {
            val imePackage = defaultIme.substringBefore('/')
            if (pkg == imePackage) return true
        }
        return false
    }

    private fun registerScreenReceiver() {
        if (isScreenReceiverRegistered) return
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_SCREEN_OFF)
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_USER_PRESENT)
        }
        registerReceiver(screenStateReceiver, filter)
        isScreenReceiverRegistered = true
    }

    private fun unregisterScreenReceiver() {
        if (!isScreenReceiverRegistered) return
        try {
            unregisterReceiver(screenStateReceiver)
        } catch (_: Exception) {
        } finally {
            isScreenReceiverRegistered = false
        }
    }
}
