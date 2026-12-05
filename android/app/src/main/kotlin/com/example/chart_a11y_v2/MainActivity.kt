package com.example.chart_a11y_v2

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread
import kotlin.math.PI
import kotlin.math.sin
import kotlin.math.sqrt

class MainActivity : FlutterActivity() {
    private val audioEngine = ScatterAudioEngine()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "chart_a11y/audio"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> audioEngine.start()
                "silence" -> audioEngine.silence()
                "encounter" -> audioEngine.encounter()
                "preview" -> audioEngine.preview(call.argument<Double>("frequency") ?: 900.0)
                "stop" -> audioEngine.stop()
                "dispose" -> audioEngine.dispose()
                "update" -> audioEngine.update(
                    frequency = call.argument<Double>("frequency") ?: 700.0,
                    pan = call.argument<Double>("pan") ?: 0.0,
                    durationMs = call.argument<Double>("durationMs") ?: 55.0,
                    volume = call.argument<Double>("volume") ?: 0.18,
                    outlier = call.argument<Boolean>("outlier") ?: false,
                    gapMs = call.argument<Int>("gapMs") ?: 700,
                )
                else -> {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
            }

            result.success(null)
        }

    }

    override fun onDestroy() {
        audioEngine.dispose()
        super.onDestroy()
    }
}

private class ScatterAudioEngine {
    private data class Tone(val frequency: Double, val duration: Double, val volume: Double, val gap: Int)
    private val lock = java.lang.Object()
    private var tone = Tone(900.0, 110.0, 0.32, 520)
    private var active = false
    private var closed = false
    private val pending = java.util.ArrayDeque<Tone>()
    private var worker: Thread? = null

    fun update(frequency: Double, pan: Double, durationMs: Double, volume: Double, outlier: Boolean, gapMs: Int) {
        synchronized(lock) { tone = Tone(frequency, durationMs, volume, gapMs) }
    }
    fun start() = synchronized(lock) {
        if (!closed) { active = true; ensureWorker() }
    }
    fun encounter() = synchronized(lock) {
        if (!closed) { enqueue(tone); ensureWorker(); lock.notifyAll() }
    }
    fun preview(frequency: Double) = synchronized(lock) {
        if (!closed) { enqueue(Tone(frequency, 160.0, 0.32, 520)); ensureWorker(); lock.notifyAll() }
    }
    private fun enqueue(value: Tone) {
        if (pending.size >= 3) pending.removeFirst()
        pending.addLast(value)
    }
    fun silence() = synchronized(lock) { active = false; lock.notifyAll() }
    fun stop() = synchronized(lock) { active = false; pending.clear(); lock.notifyAll() }
    fun dispose() = synchronized(lock) { closed = true; active = false; pending.clear(); lock.notifyAll() }
    private fun ensureWorker() {
        if (worker != null) return
        worker = thread(isDaemon = true, name = "scatter-sonification") {
            val track = createAudioTrack()
            try {
                track.play()
                var next = 0L
                while (true) {
                    val selected = synchronized(lock) {
                        while (!closed && pending.isEmpty() && (!active || android.os.SystemClock.elapsedRealtime() < next)) {
                            if (active) lock.wait((next - android.os.SystemClock.elapsedRealtime()).coerceAtLeast(1L)) else lock.wait()
                        }
                        if (closed) null else if (pending.isNotEmpty()) pending.removeFirst() else tone
                    } ?: break
                    playTick(track, selected)
                    next = android.os.SystemClock.elapsedRealtime() + selected.gap
                }
            } finally { track.release() }
        }
    }

    private fun createAudioTrack(): AudioTrack {
        val sampleRate = 44100
        val minimumBuffer = AudioTrack.getMinBufferSize(
            sampleRate,
            AudioFormat.CHANNEL_OUT_STEREO,
            AudioFormat.ENCODING_PCM_16BIT
        )
        return AudioTrack.Builder()
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ASSISTANCE_ACCESSIBILITY)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            .setAudioFormat(
                AudioFormat.Builder()
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .setSampleRate(sampleRate)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_STEREO)
                    .build()
            )
            .setBufferSizeInBytes(maxOf(minimumBuffer, 8192))
            .setTransferMode(AudioTrack.MODE_STREAM)
            .build()
    }

    private fun playTick(track: AudioTrack, tone: Tone) {
        val sampleRate = 44100
        val tickFrequency = tone.frequency
        val tickDurationMs = tone.duration
        val tickVolume = tone.volume
        val frameCount =
            (sampleRate * tickDurationMs / 1000.0).toInt().coerceAtLeast(1)
        val samples = ShortArray(frameCount * 2)

        // Dual mono: identical full-scale signal in the left and right
        // channels. Data position never changes channel balance.
        val attackFrames = (sampleRate * 0.006).toInt().coerceAtLeast(1)
        var phase = 0.0

        for (frame in 0 until frameCount) {
            // A short downward sine sweep creates the smooth "bubble" sound.
            val progress = frame.toDouble() / (frameCount - 1).coerceAtLeast(1)
            val instantFrequency = when {
                tickFrequency < 1000 -> tickFrequency * (1.0 + 0.12 * sin(2 * PI * progress))
                tickFrequency < 1400 -> tickFrequency * (0.65 + 0.65 * progress)
                else -> tickFrequency
            }
            phase += 2.0 * PI * instantFrequency / sampleRate
            val wave = when {
                tickFrequency < 1000 -> sin(phase) * (0.65 + 0.35 * sin(PI * progress))
                tickFrequency < 1400 -> sin(phase)
                else -> 0.75 * sin(phase) + 0.25 * sin(2 * phase)
            }

            val attack = (frame.toDouble() / attackFrames).coerceAtMost(1.0)
            val release =
                ((frameCount - frame).toDouble() / frameCount).coerceIn(0.0, 1.0)
            val envelope = attack * release * (1.0 - progress)
            val amplitude = wave * envelope * tickVolume * Short.MAX_VALUE

            val monoSample = amplitude.toInt().coerceIn(
                    Short.MIN_VALUE.toInt(),
                    Short.MAX_VALUE.toInt()
                ).toShort()
            samples[frame * 2] = monoSample
            samples[frame * 2 + 1] = monoSample
        }

        track.write(samples, 0, samples.size, AudioTrack.WRITE_BLOCKING)
    }
}
