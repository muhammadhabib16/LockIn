package com.example.lockinapp

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.util.Log
import kotlin.math.PI
import kotlin.math.sin
import kotlin.random.Random

/**
 * Engine audio prosedural offline 100% berbasis AudioTrack (16-bit mono PCM, 22050 Hz)
 * untuk fitur Focus Ambience / Audio Feed: Rain, Lo-Fi, Noise, dan Mute.
 * Berjalan di background thread ringan & langsung melepas resource saat Mute/Pause (0% CPU).
 */
class AmbienceAudioPlayer {

    companion object {
        private const val TAG = "LockInAmbience"
        private const val SAMPLE_RATE = 22050
        private const val CHUNK_SAMPLES = 1024
    }

    private val lock = Any()
    @Volatile
    private var currentMode: String = "mute"
    @Volatile
    private var currentVolume: Float = 0.65f
    @Volatile
    private var isPlaying: Boolean = false

    private var workerThread: Thread? = null
    private var audioTrack: AudioTrack? = null

    fun setAmbience(mode: String, volume: Float) {
        val normalizedMode = when (mode.lowercase()) {
            "rain", "lofi", "noise" -> mode.lowercase()
            else -> "mute"
        }
        val clampedVol = volume.coerceIn(0f, 1f)

        synchronized(lock) {
            currentVolume = clampedVol
            if (normalizedMode == "mute" || clampedVol <= 0.001f) {
                currentMode = "mute"
                stopLocked()
                return
            }

            if (isPlaying && currentMode == normalizedMode) {
                // Mode sama: cukup perbarui volume secara live tanpa restart AudioTrack
                return
            }

            currentMode = normalizedMode
            if (!isPlaying) {
                startLocked()
            }
        }
    }

    fun release() {
        synchronized(lock) {
            currentMode = "mute"
            stopLocked()
        }
    }

    private fun startLocked() {
        stopLocked()
        val minBufBytes = AudioTrack.getMinBufferSize(
            SAMPLE_RATE,
            AudioFormat.CHANNEL_OUT_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        ).coerceAtLeast(CHUNK_SAMPLES * 4)

        val track = try {
            AudioTrack.Builder()
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build()
                )
                .setAudioFormat(
                    AudioFormat.Builder()
                        .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                        .setSampleRate(SAMPLE_RATE)
                        .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                        .build()
                )
                .setTransferMode(AudioTrack.MODE_STREAM)
                .setBufferSizeInBytes(minBufBytes * 2)
                .build()
        } catch (e: Exception) {
            Log.w(TAG, "Failed to create AudioTrack", e)
            return
        }

        audioTrack = track
        isPlaying = true
        try {
            track.play()
        } catch (e: Exception) {
            Log.w(TAG, "Failed to start AudioTrack", e)
            stopLocked()
            return
        }

        val thread = Thread({
            runSynthesisLoop(track)
        }, "LockInAmbienceThread").apply {
            isDaemon = true
            priority = Thread.NORM_PRIORITY - 1
        }
        workerThread = thread
        thread.start()
    }

    private fun stopLocked() {
        isPlaying = false
        val oldThread = workerThread
        workerThread = null
        val oldTrack = audioTrack
        audioTrack = null

        try {
            oldTrack?.pause()
            oldTrack?.flush()
        } catch (_: Exception) {
        }
        try {
            if (oldThread != null && oldThread !== Thread.currentThread()) {
                oldThread.interrupt()
                oldThread.join(180)
            }
        } catch (_: Exception) {
        }
        try {
            oldTrack?.stop()
        } catch (_: Exception) {
        }
        try {
            oldTrack?.release()
        } catch (_: Exception) {
        }
    }

    private fun runSynthesisLoop(track: AudioTrack) {
        val pcmBuffer = ShortArray(CHUNK_SAMPLES)
        val rng = Random(System.nanoTime())

        // State untuk Brown Noise
        var brownLast = 0.0

        // State untuk Pink Noise 7-pole (Paul Kellet) - efek Night Rain
        var b0 = 0.0
        var b1 = 0.0
        var b2 = 0.0
        var b3 = 0.0
        var b4 = 0.0
        var b5 = 0.0
        var b6 = 0.0

        // State untuk Rain breeze modulation & Lo-Fi pad chords
        var sampleIndex = 0L
        var dropEnv = 0.0
        var smoothGain = 0f

        // Progresi chord lembut: Cmaj7 -> Am7 -> Fmaj7 -> G6 (Hz)
        val chords = arrayOf(
            doubleArrayOf(261.63, 329.63, 392.00, 493.88),
            doubleArrayOf(220.00, 261.63, 329.63, 392.00),
            doubleArrayOf(174.61, 220.00, 261.63, 329.63),
            doubleArrayOf(196.00, 246.94, 293.66, 329.63)
        )
        val chordDurationSamples = SAMPLE_RATE * 4L
        val phases = DoubleArray(4)

        while (isPlaying && !Thread.currentThread().isInterrupted) {
            val mode = currentMode
            val targetVol = currentVolume

            for (i in 0 until CHUNK_SAMPLES) {
                // Smooth volume ramping agar bebas bunyi "klik"
                smoothGain += (targetVol - smoothGain) * 0.0025f
                val white = rng.nextDouble() * 2.0 - 1.0

                val sample = when (mode) {
                    "noise" -> {
                        brownLast = (brownLast + 0.025 * white) / 1.025
                        (brownLast * 3.1).coerceIn(-0.95, 0.95)
                    }
                    "rain" -> {
                        b0 = 0.99886 * b0 + white * 0.0555179
                        b1 = 0.99332 * b1 + white * 0.0750759
                        b2 = 0.96900 * b2 + white * 0.1538520
                        b3 = 0.86650 * b3 + white * 0.3104856
                        b4 = 0.55000 * b4 + white * 0.5329522
                        b5 = -0.7616 * b5 - white * 0.0168980
                        val pink = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + white * 0.5362) * 0.09
                        b6 = white * 0.115926

                        // Modulasi hembusan hujan halus + sesekali tetesan lembut
                        val breeze = 0.78 + 0.22 * sin(2.0 * PI * sampleIndex / (SAMPLE_RATE * 6.5))
                        if (rng.nextInt(4200) == 0) {
                            dropEnv = 0.32 + rng.nextDouble() * 0.25
                        }
                        dropEnv *= 0.9965
                        val droplet = dropEnv * white * 0.38
                        (pink * breeze + droplet).coerceIn(-0.95, 0.95)
                    }
                    "lofi" -> {
                        val chordPos = sampleIndex % (chordDurationSamples * chords.size)
                        val chordIdx = (chordPos / chordDurationSamples).toInt()
                        val localPos = (chordPos % chordDurationSamples).toDouble() / chordDurationSamples
                        val chord = chords[chordIdx]

                        // Envelope lembut agar perpindahan antar-chord mulus
                        val fadeIn = (localPos / 0.18).coerceIn(0.0, 1.0)
                        val fadeOut = ((1.0 - localPos) / 0.22).coerceIn(0.0, 1.0)
                        val env = fadeIn * fadeOut

                        var pad = 0.0
                        for (v in chord.indices) {
                            phases[v] += 2.0 * PI * chord[v] / SAMPLE_RATE
                            if (phases[v] > 2.0 * PI) phases[v] -= 2.0 * PI
                            val detune = sin(2.0 * PI * sampleIndex / (SAMPLE_RATE * (4.0 + v))) * 0.002
                            pad += sin(phases[v] + detune) * 0.8 + sin(phases[v] * 2.0) * 0.14
                        }
                        pad = (pad / chord.size) * env * 0.42

                        // Vinyl noise floor hangat & sangat halus
                        brownLast = (brownLast + 0.02 * white) / 1.02
                        val vinyl = brownLast * 0.18 + (if (rng.nextInt(9000) == 0) white * 0.08 else 0.0)
                        (pad + vinyl).coerceIn(-0.95, 0.95)
                    }
                    else -> 0.0
                }

                pcmBuffer[i] = (sample * smoothGain * Short.MAX_VALUE).toInt()
                    .coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt())
                    .toShort()
                sampleIndex++
            }

            try {
                val written = track.write(pcmBuffer, 0, CHUNK_SAMPLES)
                if (written < 0) break
            } catch (_: Exception) {
                break
            }
        }
    }
}
