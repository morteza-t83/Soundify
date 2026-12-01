package com.example.soundify

import android.media.audiofx.Equalizer

internal class PlaybackEqualizer {
    private var effect: Equalizer? = null
    private var sessionId = 0

    fun apply(id: Int, preset: String, frequencies: List<Number>, gains: List<Number>): Boolean {
        if (id == 0) return false
        return try {
            if (sessionId != id || effect == null) {
                release()
                effect = Equalizer(0, id)
                sessionId = id
            }
            val equalizer = effect ?: return false
            check(equalizer.hasControl())
            val bands = equalizer.numberOfBands.toInt()
            val range = equalizer.bandLevelRange
            check(bands > 0 && range[0] < 0 && range[1] > 0)
            for (index in 0 until bands) {
                val band = index.toShort()
                val frequency = equalizer.getCenterFreq(band) / 1000.0
                val gain = EqualizerCurve.gainAt(frequency, frequencies, gains)
                    .times(100).toInt().coerceIn(range[0].toInt(), range[1].toInt())
                equalizer.setBandLevel(band, gain.toShort())
            }
            check(equalizer.setEnabled(preset != "normal") == 0)
            true
        } catch (_: RuntimeException) {
            release()
            false
        }
    }

    fun release() {
        runCatching { effect?.enabled = false }
        runCatching { effect?.release() }
        effect = null
        sessionId = 0
    }
}

