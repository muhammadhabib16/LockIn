package com.example.lockinapp

import android.content.Context
import android.content.res.Configuration
import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.Outline
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.provider.Settings
import android.util.Log
import android.view.ContextThemeWrapper
import android.view.Gravity
import android.view.KeyEvent
import android.view.LayoutInflater
import android.view.View
import android.view.ViewOutlineProvider
import android.view.WindowManager
import android.widget.Button
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.common.VideoSize
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.ui.AspectRatioFrameLayout
import androidx.media3.ui.PlayerView
import coil.ImageLoader
import coil.decode.GifDecoder
import coil.decode.ImageDecoderDecoder
import coil.dispose
import coil.load
import java.io.File

/**
 * Mengelola tampilan pop-up overlay sesuai Global Design System (Light/Dark + Soft Casual vs Anime),
 * lengkap dengan Peeking Chibi Mascot, Speech Bubble, Media frame (Coil + ExoPlayer TextureView),
 * dan pelepasan memori ketat (Zero Leak).
 */
class OverlayManager(private val context: Context) {

    private val windowManager: WindowManager =
        context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    private val audioManager: AudioManager =
        context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private var audioFocusRequest: AudioFocusRequest? = null

    private val imageLoader: ImageLoader by lazy {
        ImageLoader.Builder(context)
            .components {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    add(ImageDecoderDecoder.Factory())
                } else {
                    add(GifDecoder.Factory())
                }
            }
            .build()
    }

    private var overlayView: View? = null
    private var exoPlayer: ExoPlayer? = null
    private var activeImageView: ImageView? = null
    private var activePlayerView: PlayerView? = null
    private var isVideoCurrentlyMuted: Boolean = true

    val isShowing: Boolean
        get() = overlayView != null

    fun showOverlay(
        content: PopupContent,
        onGoHome: () -> Unit,
        onOpenApp: () -> Unit
    ) {
        // Jika overlay sudah tampil di layar, cukup perbarui teksnya tanpa lepas-pasang View (mencegah kedip)
        overlayView?.let { existing ->
            val badgeText = if (content.themeStyle == "anime") {
                content.reasonBadge.uppercase()
            } else {
                content.reasonBadge
            }
            existing.findViewById<TextView>(R.id.tvOverlayBadge)?.text = badgeText
            existing.findViewById<TextView>(R.id.tvOverlayTitle)?.text = content.title
            existing.findViewById<TextView>(R.id.tvOverlayMessage)?.text = content.message
            return
        }

        val themedContext = ContextThemeWrapper(
            context,
            android.R.style.Theme_DeviceDefault_NoActionBar
        )
        val view = LayoutInflater.from(themedContext).inflate(R.layout.overlay_blocker, null)

        val tvBadge = view.findViewById<TextView>(R.id.tvOverlayBadge)
        val tvTitle = view.findViewById<TextView>(R.id.tvOverlayTitle)
        val tvMessage = view.findViewById<TextView>(R.id.tvOverlayMessage)
        val mediaContainer = view.findViewById<FrameLayout>(R.id.mediaContainer)
        val ivMedia = view.findViewById<ImageView>(R.id.ivOverlayMedia)
        val pvVideo = view.findViewById<PlayerView>(R.id.pvOverlayVideo)
        val btnToggleMute = view.findViewById<TextView>(R.id.btnToggleMute)
        val pinnedContainer = view.findViewById<LinearLayout>(R.id.pinnedTasksContainer)
        val tvPinnedTasks = view.findViewById<TextView>(R.id.tvPinnedTasks)
        val btnGoHome = view.findViewById<Button>(R.id.btnGoHome)
        val btnOpenLockIn = view.findViewById<Button>(R.id.btnOpenLockIn)

        tvBadge.text = content.reasonBadge
        tvTitle.text = content.title
        tvMessage.text = content.message

        activeImageView = ivMedia
        activePlayerView = pvVideo
        isVideoCurrentlyMuted = content.videoMuted

        applyOverlayTheme(view, content.themeMode, content.themeStyle)
        bindMedia(content, mediaContainer, ivMedia, pvVideo, btnToggleMute)
        bindPinnedTasks(content.pinnedTasks, pinnedContainer, tvPinnedTasks)

        btnGoHome.setOnClickListener {
            hideOverlay()
            onGoHome()
        }

        btnOpenLockIn.setOnClickListener {
            hideOverlay()
            onOpenApp()
        }

        if (!Settings.canDrawOverlays(context)) {
            Log.w("LockInBlocker", "SYSTEM_ALERT_WINDOW not granted, cannot show overlay")
            releaseResources()
            return
        }

        @Suppress("DEPRECATION")
        val windowType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            windowType,
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.CENTER
        }

        try {
            windowManager.addView(view, params)
            overlayView = view
            pauseBackgroundMedia()
        } catch (e: Exception) {
            Log.e("LockInBlocker", "Failed to show overlay", e)
            releaseResources()
        }
    }

    fun hideOverlay() {
        releaseResources()
        val view = overlayView ?: return
        overlayView = null
        try {
            windowManager.removeViewImmediate(view)
        } catch (_: Exception) {
            try {
                windowManager.removeView(view)
            } catch (_: Exception) {
                // View sudah dilepas sistem
            }
        }
    }

    private fun bindMedia(
        content: PopupContent,
        mediaContainer: FrameLayout,
        ivMedia: ImageView,
        pvVideo: PlayerView,
        btnToggleMute: TextView
    ) {
        if (content.mediaType == "NONE" || content.mediaPath.isBlank()) {
            mediaContainer.visibility = View.GONE
            return
        }

        val file = File(content.mediaPath)
        if (!file.exists()) {
            mediaContainer.visibility = View.GONE
            return
        }

        val density = context.resources.displayMetrics.density
        val cornerPx = if (content.themeStyle == "anime") 0f else (14f * density)
        mediaContainer.outlineProvider = object : ViewOutlineProvider() {
            override fun getOutline(v: View, outline: Outline) {
                outline.setRoundRect(0, 0, v.width, v.height, cornerPx)
            }
        }
        mediaContainer.clipToOutline = true

        when (content.mediaType) {
            "IMAGE" -> {
                mediaContainer.visibility = View.VISIBLE
                ivMedia.visibility = View.VISIBLE
                pvVideo.visibility = View.GONE
                btnToggleMute.visibility = View.GONE

                // Hitung dimensi asli gambar/GIF agar tinggi frame otomatis menyesuaikan rasionya
                val opts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                BitmapFactory.decodeFile(file.absolutePath, opts)
                val fittedExact = applyAdaptiveMediaHeight(
                    mediaContainer = mediaContainer,
                    mediaWidth = opts.outWidth,
                    mediaHeight = opts.outHeight
                )
                ivMedia.scaleType = if (fittedExact) {
                    ImageView.ScaleType.CENTER_CROP
                } else {
                    ImageView.ScaleType.FIT_CENTER
                }

                ivMedia.load(file, imageLoader) {
                    crossfade(true)
                }
            }
            "VIDEO" -> {
                mediaContainer.visibility = View.VISIBLE
                ivMedia.visibility = View.GONE
                pvVideo.visibility = View.VISIBLE
                btnToggleMute.visibility = View.VISIBLE
                btnToggleMute.text = if (isVideoCurrentlyMuted) "🔇" else "🔊"

                // Pra-ukur dimensi video (termasuk rotasi portrait 90/270 derajat) sebelum diputar
                val (initW, initH) = extractVideoDimensions(file)
                val initFitted = applyAdaptiveMediaHeight(mediaContainer, initW, initH)
                pvVideo.resizeMode = if (initFitted) {
                    AspectRatioFrameLayout.RESIZE_MODE_ZOOM
                } else {
                    AspectRatioFrameLayout.RESIZE_MODE_FIT
                }

                val player = ExoPlayer.Builder(context).build().apply {
                    setMediaItem(MediaItem.fromUri(Uri.fromFile(file)))
                    repeatMode = Player.REPEAT_MODE_ONE
                    volume = if (isVideoCurrentlyMuted) 0f else 1f
                    addListener(object : Player.Listener {
                        override fun onVideoSizeChanged(videoSize: VideoSize) {
                            if (videoSize.width > 0 && videoSize.height > 0) {
                                val adjustedW = (videoSize.width * videoSize.pixelWidthHeightRatio).toInt()
                                val exact = applyAdaptiveMediaHeight(
                                    mediaContainer = mediaContainer,
                                    mediaWidth = adjustedW,
                                    mediaHeight = videoSize.height
                                )
                                pvVideo.resizeMode = if (exact) {
                                    AspectRatioFrameLayout.RESIZE_MODE_ZOOM
                                } else {
                                    AspectRatioFrameLayout.RESIZE_MODE_FIT
                                }
                            }
                        }
                    })
                    prepare()
                    playWhenReady = true
                }
                exoPlayer = player
                pvVideo.player = player

                btnToggleMute.setOnClickListener {
                    isVideoCurrentlyMuted = !isVideoCurrentlyMuted
                    exoPlayer?.volume = if (isVideoCurrentlyMuted) 0f else 1f
                    btnToggleMute.text = if (isVideoCurrentlyMuted) "🔇" else "🔊"
                }
            }
            else -> {
                mediaContainer.visibility = View.GONE
            }
        }
    }

    /**
     * Menyesuaikan tinggi mediaContainer secara dinamis mengikuti rasio asli gambar/GIF/video
     * dalam rentang proporsional (160dp hingga 48% tinggi layar).
     * Mengembalikan true jika tinggi hasil perhitungan pas dengan rasio asli tanpa terkena batas clamp.
     */
    private fun applyAdaptiveMediaHeight(
        mediaContainer: FrameLayout,
        mediaWidth: Int,
        mediaHeight: Int
    ): Boolean {
        val metrics = context.resources.displayMetrics
        val density = metrics.density
        // Lebar efektif media di dalam kartu (lebar layar dikurangi padding root 36dp + padding kartu 40dp)
        val availableWidthPx = (metrics.widthPixels - (76f * density).toInt())
            .coerceAtLeast((200f * density).toInt())
        val minHeightPx = (150f * density).toInt()
        val maxHeightPx = (metrics.heightPixels * 0.36f).toInt().coerceAtLeast(minHeightPx)
        val defaultHeightPx = (220f * density).toInt().coerceIn(minHeightPx, maxHeightPx)

        val (targetHeightPx, isExactFit) = if (mediaWidth > 0 && mediaHeight > 0) {
            val rawHeight = (availableWidthPx.toFloat() * mediaHeight.toFloat() / mediaWidth.toFloat()).toInt()
            val clamped = rawHeight.coerceIn(minHeightPx, maxHeightPx)
            clamped to (kotlin.math.abs(rawHeight - clamped) <= (4 * density).toInt())
        } else {
            defaultHeightPx to false
        }

        val lp = mediaContainer.layoutParams
        if (lp.height != targetHeightPx) {
            lp.height = targetHeightPx
            mediaContainer.layoutParams = lp
            mediaContainer.requestLayout()
        }
        return isExactFit
    }

    private fun extractVideoDimensions(file: File): Pair<Int, Int> {
        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(file.absolutePath)
            val w = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)
                ?.toIntOrNull() ?: 0
            val h = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)
                ?.toIntOrNull() ?: 0
            val rotation = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)
                ?.toIntOrNull() ?: 0
            if (rotation == 90 || rotation == 270) {
                h to w
            } else {
                w to h
            }
        } catch (_: Exception) {
            0 to 0
        } finally {
            try {
                retriever.release()
            } catch (_: Exception) {
            }
        }
    }

    private fun bindPinnedTasks(
        pinnedTasks: List<String>,
        container: LinearLayout,
        tvPinnedTasks: TextView
    ) {
        if (pinnedTasks.isEmpty()) {
            container.visibility = View.GONE
            return
        }
        container.visibility = View.VISIBLE
        tvPinnedTasks.text = pinnedTasks.joinToString("\n") { "▢  $it" }
    }

    private fun applyOverlayTheme(view: View, themeMode: String, themeStyle: String) {
        val systemDark = (context.resources.configuration.uiMode and
            Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
        val isEva = themeStyle == "anime"
        val isDark = isEva || when (themeMode) {
            "dark" -> true
            "light" -> false
            else -> systemDark
        }
        val density = context.resources.displayMetrics.density

        val subtleBorder = when {
            isEva -> Color.parseColor("#D4773B")
            isDark -> Color.parseColor("#232936")
            else -> Color.parseColor("#E2E5EC")
        }
        val surfaceColor = when {
            isEva -> Color.parseColor("#111317")
            isDark -> Color.parseColor("#161B24")
            else -> Color.parseColor("#FFFFFF")
        }
        val insetColor = when {
            isEva -> Color.parseColor("#181B21")
            isDark -> Color.parseColor("#1E2430")
            else -> Color.parseColor("#EBEEF4")
        }
        val textPrimary = when {
            isEva -> Color.parseColor("#EFE4D4")
            isDark -> Color.parseColor("#E2E6F0")
            else -> Color.parseColor("#1A1E28")
        }
        val textMuted = when {
            isEva -> Color.parseColor("#B5A08B")
            isDark -> Color.parseColor("#8D95A5")
            else -> Color.parseColor("#5A6272")
        }

        val root = view.findViewById<FrameLayout>(R.id.overlayRoot)
        val mascotFrame = view.findViewById<FrameLayout>(R.id.mascotBadgeFrame)
        val ivMascot = view.findViewById<ImageView>(R.id.ivChibiMascot)
        val card = view.findViewById<LinearLayout>(R.id.overlayCard)
        val tvHazardBar = view.findViewById<TextView>(R.id.tvEvaHazardBar)
        val mediaContainer = view.findViewById<FrameLayout>(R.id.mediaContainer)
        val tvEmergencyStamp = view.findViewById<TextView>(R.id.tvEvaEmergencyStamp)
        val btnToggleMute = view.findViewById<TextView>(R.id.btnToggleMute)
        val reminderBubble = view.findViewById<LinearLayout>(R.id.reminderBubbleContainer)
        val tvRefusedStamp = view.findViewById<TextView>(R.id.tvEvaRefusedStamp)
        val tvTitle = view.findViewById<TextView>(R.id.tvOverlayTitle)
        val tvMessage = view.findViewById<TextView>(R.id.tvOverlayMessage)
        val tvBadge = view.findViewById<TextView>(R.id.tvOverlayBadge)
        val pinnedContainer = view.findViewById<LinearLayout>(R.id.pinnedTasksContainer)
        val tvPinnedHeader = view.findViewById<TextView>(R.id.tvPinnedHeader)
        val tvPinnedTasks = view.findViewById<TextView>(R.id.tvPinnedTasks)
        val btnGoHome = view.findViewById<Button>(R.id.btnGoHome)
        val btnOpenLockIn = view.findViewById<Button>(R.id.btnOpenLockIn)

        // Backdrop
        root.setBackgroundColor(
            when {
                isEva -> Color.parseColor("#EB08090B")
                isDark -> Color.parseColor("#D9090C11")
                else -> Color.parseColor("#A6090C11")
            }
        )

        // Floating Octagonal Evangelion A.T. Field Emblem saat Evangelion HUD aktif
        if (isEva) {
            mascotFrame.visibility = View.VISIBLE
            mascotFrame.background = null
            ivMascot.setImageResource(R.drawable.ic_eva_at_field)
            ivMascot.clipToOutline = false
            tvHazardBar.visibility = View.VISIBLE
            tvHazardBar.background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                setColor(Color.parseColor("#261211"))
                setStroke((1.2f * density).toInt(), Color.parseColor("#C95B55"))
            }
            tvEmergencyStamp.visibility = View.VISIBLE
            tvEmergencyStamp.background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                setColor(Color.parseColor("#EB08090B"))
                setStroke((1.5f * density).toInt(), Color.parseColor("#C95B55"))
            }
            card.setPadding(
                (16 * density).toInt(),
                (38 * density).toInt(),
                (16 * density).toInt(),
                (16 * density).toInt()
            )
        } else {
            mascotFrame.visibility = View.GONE
            tvHazardBar.visibility = View.GONE
            tvEmergencyStamp.visibility = View.GONE
            card.setPadding(
                (18 * density).toInt(),
                (18 * density).toInt(),
                (18 * density).toInt(),
                (18 * density).toInt()
            )
        }

        // Kartu utama: 0dp tajam NERV Orange di Evangelion vs 22dp lembut di Casual
        card.background = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = if (isEva) 0f else (22f * density)
            setColor(surfaceColor)
            setStroke(
                ((if (isEva) 2f else 1f) * density).toInt(),
                subtleBorder
            )
        }

        // Media frame & tombol mute
        mediaContainer.background = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = if (isEva) 0f else (14f * density)
            setColor(insetColor)
            if (isEva) {
                setStroke((1.5f * density).toInt(), Color.parseColor("#D4773B"))
            }
        }
        btnToggleMute.background = GradientDrawable().apply {
            shape = if (isEva) GradientDrawable.RECTANGLE else GradientDrawable.OVAL
            setColor(if (isEva) Color.parseColor("#F2111317") else Color.parseColor("#E6FFFFFF"))
            if (isEva) {
                setStroke((1.5f * density).toInt(), Color.parseColor("#D4773B"))
            }
        }

        // Tactical Alert Panel (Evangelion) vs Clean Text (Casual)
        if (isEva) {
            val padH = (14 * density).toInt()
            val padV = (12 * density).toInt()
            reminderBubble.setPadding(padH, padV, padH, padV)
            reminderBubble.background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = 0f
                setColor(Color.parseColor("#24170E"))
                setStroke((1.8f * density).toInt(), Color.parseColor("#D4773B"))
            }
            tvRefusedStamp.visibility = View.VISIBLE
            tvRefusedStamp.background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                setColor(Color.parseColor("#261211"))
                setStroke((1f * density).toInt(), Color.parseColor("#C95B55"))
            }
            tvTitle.typeface = android.graphics.Typeface.SERIF
            tvTitle.setTextColor(Color.parseColor("#E09B6B"))
            tvMessage.setTextColor(Color.parseColor("#EFE4D4"))
        } else {
            reminderBubble.setPadding(0, 0, 0, 0)
            reminderBubble.background = null
            tvRefusedStamp.visibility = View.GONE
            tvTitle.typeface = android.graphics.Typeface.DEFAULT_BOLD
            tvTitle.setTextColor(textPrimary)
            tvMessage.setTextColor(textMuted)
        }

        // Cooldown Badge: Crimson Tactical Stamp (Evangelion) vs Peach Pill (Casual)
        tvBadge.background = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = if (isEva) 0f else (999f * density)
            setColor(
                when {
                    isEva -> Color.parseColor("#261211")
                    isDark -> Color.parseColor("#2A2016")
                    else -> Color.parseColor("#F5ECE3")
                }
            )
            if (isEva) {
                setStroke((1.5f * density).toInt(), Color.parseColor("#C95B55"))
            }
        }
        tvBadge.setTextColor(
            when {
                isEva -> Color.parseColor("#DC8B86")
                isDark -> Color.parseColor("#D8B088")
                else -> Color.parseColor("#6B421A")
            }
        )
        tvBadge.typeface = if (isEva) {
            android.graphics.Typeface.MONOSPACE
        } else {
            android.graphics.Typeface.DEFAULT_BOLD
        }
        if (isEva) {
            tvBadge.text = tvBadge.text.toString().uppercase()
        }

        // Pinned Priority Tasks / Directives Box
        pinnedContainer.background = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = if (isEva) 0f else (16f * density)
            setColor(insetColor)
            if (isEva) {
                setStroke((1.5f * density).toInt(), Color.parseColor("#523624"))
            }
        }
        tvPinnedHeader.text = if (isEva) "|| PRIORITY DIRECTIVES ||" else "Pinned Priority Tasks"
        tvPinnedHeader.typeface = if (isEva) {
            android.graphics.Typeface.MONOSPACE
        } else {
            android.graphics.Typeface.DEFAULT_BOLD
        }
        tvPinnedHeader.setTextColor(if (isEva) Color.parseColor("#D4773B") else textMuted)
        tvPinnedTasks.setTextColor(textPrimary)

        // Primary CTA Button: NERV Orange (Evangelion) vs Sage Mint #5A9987 (Casual)
        btnGoHome.background = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = if (isEva) 0f else (999f * density)
            setColor(if (isEva) Color.parseColor("#D4773B") else Color.parseColor("#5A9987"))
            if (isEva) {
                setStroke((1.2f * density).toInt(), Color.parseColor("#E09B6B"))
            }
        }
        btnGoHome.setTextColor(
            if (isEva) Color.parseColor("#120903") else Color.parseColor("#071D17")
        )

        // Secondary Shortcut Button (Buka LockIn)
        btnOpenLockIn.background = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = if (isEva) 0f else (999f * density)
            setColor(
                when {
                    isEva -> Color.parseColor("#24170E")
                    isDark -> Color.parseColor("#1A2233")
                    else -> Color.parseColor("#E7ECF5")
                }
            )
            if (isEva) {
                setStroke((1.4f * density).toInt(), Color.parseColor("#D4773B"))
            }
        }
        btnOpenLockIn.setTextColor(
            when {
                isEva -> Color.parseColor("#E09B6B")
                isDark -> Color.parseColor("#A8BCE0")
                else -> Color.parseColor("#2A3F66")
            }
        )
    }

    /**
     * Mengambil Audio Focus penuh (AUDIOFOCUS_GAIN + USAGE_MEDIA) & mengirim KEYCODE_MEDIA_PAUSE
     * agar pemutar video di TikTok FYP, IG Reels, atau YouTube Shorts langsung berhenti.
     */
    private fun pauseBackgroundMedia() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val attrs = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MOVIE)
                    .build()
                val req = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                    .setAudioAttributes(attrs)
                    .setAcceptsDelayedFocusGain(false)
                    .setOnAudioFocusChangeListener { }
                    .build()
                audioFocusRequest = req
                audioManager.requestAudioFocus(req)
            } else {
                @Suppress("DEPRECATION")
                audioManager.requestAudioFocus(
                    null,
                    AudioManager.STREAM_MUSIC,
                    AudioManager.AUDIOFOCUS_GAIN
                )
            }

            if (audioManager.isMusicActive) {
                val now = SystemClock.uptimeMillis()
                audioManager.dispatchMediaKeyEvent(
                    KeyEvent(now, now, KeyEvent.ACTION_DOWN, KeyEvent.KEYCODE_MEDIA_PAUSE, 0)
                )
                audioManager.dispatchMediaKeyEvent(
                    KeyEvent(now, now, KeyEvent.ACTION_UP, KeyEvent.KEYCODE_MEDIA_PAUSE, 0)
                )
            }
        } catch (e: Exception) {
            Log.w("LockInBlocker", "Could not pause background media", e)
        }
    }

    private fun releaseAudioFocus() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                audioFocusRequest?.let { audioManager.abandonAudioFocusRequest(it) }
                audioFocusRequest = null
            } else {
                @Suppress("DEPRECATION")
                audioManager.abandonAudioFocus(null)
            }
        } catch (_: Exception) {
        }
    }

    private fun releaseResources() {
        releaseAudioFocus()
        try {
            exoPlayer?.stop()
            exoPlayer?.release()
        } catch (_: Exception) {
        } finally {
            exoPlayer = null
        }

        try {
            activePlayerView?.player = null
            activeImageView?.dispose()
        } catch (_: Exception) {
        } finally {
            activePlayerView = null
            activeImageView = null
        }
    }
}
