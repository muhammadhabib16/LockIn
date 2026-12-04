package com.example.lockinapp

import android.accessibilityservice.AccessibilityService
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.Log
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityWindowInfo

/**
 * Mesin deteksi aplikasi aktif secara real-time di latar belakang.
 * Kebal terhadap loop kedap-kedip (self-overlay event) dan gangguan window transient OEM.
 */
class AppBlockerService : AccessibilityService() {

    companion object {
        private const val TAG = "LockInBlocker"
    }

    private lateinit var evaluator: ScheduleEvaluator
    private lateinit var overlayManager: OverlayManager

    private val mainHandler = Handler(Looper.getMainLooper())
    private var heartbeatRunnable: Runnable? = null

    private var currentActivePackage: String? = null
    private var trackedTargetPackage: String? = null
    private var currentlyBlockedPackage: String? = null
    private var waitingForUserDismiss: Boolean = false
    private var sessionElapsedSeconds: Long = 0L
    private var unpersistedDailySeconds: Long = 0L
    private var isScreenInteractive: Boolean = true
    private var isScreenReceiverRegistered = false

    private val screenStateReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            when (intent?.action) {
                Intent.ACTION_SCREEN_OFF -> {
                    isScreenInteractive = false
                    flushDailyUsageIfNeeded()
                    stopHeartbeat()
                    currentlyBlockedPackage = null
                    waitingForUserDismiss = false
                    overlayManager.hideOverlay()
                }
                Intent.ACTION_USER_PRESENT, Intent.ACTION_SCREEN_ON -> {
                    isScreenInteractive = true
                    val fg = resolveForegroundAppPackage() ?: currentActivePackage
                    if (fg != null && !isTransientSystemOverlay(fg)) {
                        handleForegroundPackage(fg, forceEvaluate = true)
                    }
                }
            }
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        evaluator = ScheduleEvaluator(this)
        overlayManager = OverlayManager(this)
        registerScreenReceiver()
        Log.d(TAG, "AppBlockerService connected and active")

        val initialPkg = resolveForegroundAppPackage()
        if (initialPkg != null && !isTransientSystemOverlay(initialPkg)) {
            handleForegroundPackage(initialPkg, forceEvaluate = true)
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (!isScreenInteractive) return
        val type = event?.eventType ?: return
        if (type != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED &&
            type != AccessibilityEvent.TYPE_WINDOWS_CHANGED
        ) {
            return
        }

        val eventPkg = event.packageName?.toString()
        val eventClass = event.className?.toString() ?: ""

        // PENTING: Saat pop-up overlay kita sendiri muncul, Android menembak event dengan
        // packageName == com.example.lockinapp (FrameLayout/Button). Jangan anggap itu sebagai
        // perpindahan aplikasi agar overlay tidak menutup dirinya sendiri (penyebab kedap-kedip)!
        if (eventPkg == packageName) {
            val isOpeningMainApp =
                type == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED &&
                    eventClass == MainActivity::class.java.name
            if (!isOpeningMainApp) {
                return
            }
        }

        // Saat overlay sedang tampil, pertahankan overlay sampai pengguna menekan tombol tutup/Kembali ke Home
        if (overlayManager.isShowing) {
            if (waitingForUserDismiss) {
                return
            }
            val underlyingApp = resolveForegroundAppPackage() ?: return
            if (underlyingApp == currentlyBlockedPackage) {
                return
            }
            handleForegroundPackage(underlyingApp, forceEvaluate = true)
            return
        }

        val resolvedPkg = if (eventPkg == null || isTransientSystemOverlay(eventPkg)) {
            resolveForegroundAppPackage() ?: return
        } else {
            eventPkg
        }

        if (isTransientSystemOverlay(resolvedPkg)) return
        handleForegroundPackage(resolvedPkg, forceEvaluate = false)
    }

    override fun onInterrupt() {
        flushDailyUsageIfNeeded()
        stopHeartbeat()
        currentlyBlockedPackage = null
        if (::overlayManager.isInitialized) {
            overlayManager.hideOverlay()
        }
    }

    override fun onDestroy() {
        flushDailyUsageIfNeeded()
        stopHeartbeat()
        currentlyBlockedPackage = null
        if (::overlayManager.isInitialized) {
            overlayManager.hideOverlay()
        }
        unregisterScreenReceiver()
        super.onDestroy()
    }

    private fun handleForegroundPackage(pkg: String, forceEvaluate: Boolean) {
        if (!::evaluator.isInitialized || !::overlayManager.isInitialized) return

        if (!forceEvaluate &&
            pkg == currentActivePackage &&
            (heartbeatRunnable != null ||
                (overlayManager.isShowing && currentlyBlockedPackage == pkg))
        ) {
            return
        }

        if (trackedTargetPackage != null && trackedTargetPackage != pkg) {
            Log.d(TAG, "Left target app $trackedTargetPackage -> $pkg")
            flushDailyUsageIfNeeded()
            stopHeartbeat()
        }

        currentActivePackage = pkg

        // Jika pengguna benar-benar membuka MainActivity aplikasi LockIn sendiri
        if (pkg == packageName) {
            currentlyBlockedPackage = null
            if (overlayManager.isShowing) {
                overlayManager.hideOverlay()
            }
            return
        }

        when (val decision = evaluator.evaluateApp(pkg)) {
            is BlockDecision.NotTargeted -> {
                stopHeartbeat()
                currentlyBlockedPackage = null
                if (overlayManager.isShowing) {
                    overlayManager.hideOverlay()
                }
            }
            is BlockDecision.BlockNow -> {
                Log.d(TAG, "Blocking $pkg immediately: ${decision.reasonBadge}")
                stopHeartbeat()
                showBlockOverlay(pkg, decision.reasonBadge)
            }
            is BlockDecision.AllowWithTimer -> {
                currentlyBlockedPackage = null
                if (overlayManager.isShowing) {
                    overlayManager.hideOverlay()
                }
                Log.d(TAG, "Target app $pkg allowed for ${decision.remainingSeconds}s")
                startHeartbeat(pkg)
            }
        }
    }

    private fun startHeartbeat(pkg: String) {
        if (trackedTargetPackage != pkg) {
            trackedTargetPackage = pkg
            sessionElapsedSeconds = 0L
            unpersistedDailySeconds = 0L
        }
        heartbeatRunnable?.let { mainHandler.removeCallbacks(it) }

        val runnable = object : Runnable {
            override fun run() {
                if (!isScreenInteractive) return

                val actualFg = resolveForegroundAppPackage() ?: currentActivePackage
                if (actualFg != null && actualFg != pkg && !isTransientSystemOverlay(actualFg)) {
                    handleForegroundPackage(actualFg, forceEvaluate = true)
                    return
                }

                when (val liveDecision = evaluator.evaluateApp(pkg)) {
                    is BlockDecision.NotTargeted -> {
                        stopHeartbeat()
                        return
                    }
                    is BlockDecision.BlockNow -> {
                        flushDailyUsageIfNeeded()
                        stopHeartbeat()
                        showBlockOverlay(pkg, liveDecision.reasonBadge)
                        return
                    }
                    is BlockDecision.AllowWithTimer -> {
                    }
                }

                sessionElapsedSeconds += 1L
                unpersistedDailySeconds += 1L

                if (unpersistedDailySeconds >= 5L) {
                    flushDailyUsageIfNeeded()
                }

                val limitSeconds = evaluator.getUsageLimitMinutes() * 60L
                val totalUsed =
                    if (evaluator.getUsageLimitMode() == ScheduleEvaluator.MODE_DAILY_TOTAL) {
                        evaluator.getDailyUsageSeconds(pkg) + unpersistedDailySeconds
                    } else {
                        sessionElapsedSeconds
                    }

                if (totalUsed >= limitSeconds) {
                    Log.d(TAG, "Limit reached for $pkg ($totalUsed / $limitSeconds s) -> showing overlay")
                    flushDailyUsageIfNeeded()
                    stopHeartbeat()
                    evaluator.triggerCooldown(pkg)
                    val cooldownMin = evaluator.getCooldownDurationMinutes()
                    showBlockOverlay(pkg, "🔒 Unlocked in ${cooldownMin}m")
                    return
                }

                mainHandler.postDelayed(this, 1000L)
            }
        }

        heartbeatRunnable = runnable
        mainHandler.postDelayed(runnable, 1000L)
    }

    private fun stopHeartbeat() {
        heartbeatRunnable?.let { mainHandler.removeCallbacks(it) }
        heartbeatRunnable = null
        trackedTargetPackage = null
        sessionElapsedSeconds = 0L
        unpersistedDailySeconds = 0L
    }

    private fun flushDailyUsageIfNeeded() {
        val pkg = trackedTargetPackage ?: return
        if (unpersistedDailySeconds <= 0L) return
        val delta = unpersistedDailySeconds
        unpersistedDailySeconds = 0L
        if (evaluator.getUsageLimitMode() == ScheduleEvaluator.MODE_DAILY_TOTAL) {
            evaluator.addDailyUsageSeconds(pkg, delta)
        }
    }

    private fun showBlockOverlay(pkg: String, reasonBadge: String) {
        val wasAlreadyShowing = overlayManager.isShowing
        currentlyBlockedPackage = pkg
        waitingForUserDismiss = true

        val content = evaluator.buildPopupContent(reasonBadge)
        overlayManager.showOverlay(
            content = content,
            onGoHome = {
                waitingForUserDismiss = false
                currentlyBlockedPackage = null
                currentActivePackage = null
                performGlobalAction(GLOBAL_ACTION_HOME)
            },
            onOpenApp = {
                waitingForUserDismiss = false
                currentlyBlockedPackage = null
                currentActivePackage = packageName
                val launchIntent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                }
                if (launchIntent != null) {
                    startActivity(launchIntent)
                }
            }
        )

        // Dorong aplikasi sosmed (TikTok / IG Reels / YouTube Shorts) langsung ke background
        // agar OS memanggil onPause()/onStop() dan video/suaranya 100% berhenti seketika.
        if (!wasAlreadyShowing) {
            mainHandler.postDelayed({
                if (overlayManager.isShowing && waitingForUserDismiss) {
                    performGlobalAction(GLOBAL_ACTION_HOME)
                }
            }, 80L)
        }
    }

    /**
     * Mencari package aplikasi utama (TYPE_APPLICATION) yang sedang tampil di layar,
     * mengabaikan window TYPE_APPLICATION_OVERLAY / TYPE_ACCESSIBILITY_OVERLAY milik kita sendiri
     * serta overlay sistem seperti SystemUI, Magic Ring, Smart Panel, dan IME.
     */
    private fun resolveForegroundAppPackage(): String? {
        try {
            val windowList = windows
            if (!windowList.isNullOrEmpty()) {
                for (win in windowList) {
                    if (win.type == AccessibilityWindowInfo.TYPE_APPLICATION &&
                        (win.isActive || win.isFocused)
                    ) {
                        val pkg = win.root?.packageName?.toString()
                        if (!pkg.isNullOrBlank() && !isTransientSystemOverlay(pkg)) {
                            return pkg
                        }
                    }
                }
                for (win in windowList) {
                    if (win.type == AccessibilityWindowInfo.TYPE_APPLICATION) {
                        val pkg = win.root?.packageName?.toString()
                        if (!pkg.isNullOrBlank() && !isTransientSystemOverlay(pkg)) {
                            return pkg
                        }
                    }
                }
            }
        } catch (_: Exception) {
        }

        val rootPkg = try {
            rootInActiveWindow?.packageName?.toString()
        } catch (_: Exception) {
            null
        }
        // Jangan kembalikan packageName sendiri dari rootInActiveWindow jika itu berasal dari overlay
        if (!rootPkg.isNullOrBlank() &&
            !isTransientSystemOverlay(rootPkg) &&
            !(overlayManager.isShowing && rootPkg == packageName)
        ) {
            return rootPkg
        }
        return null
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
