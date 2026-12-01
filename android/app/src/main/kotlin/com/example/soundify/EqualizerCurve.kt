package com.example.soundify

import kotlin.math.ln

internal object EqualizerCurve {
    fun gainAt(frequency: Double, frequencies: List<Number>, gains: List<Number>): Double {
        require(frequencies.size == 5 && gains.size == 5)
        require(frequency.isFinite() && frequency > 0)
        require(frequencies.all { it.toDouble().isFinite() && it.toDouble() > 0 })
        require(gains.all { it.toDouble().isFinite() })
        require(frequencies.zipWithNext().all { (a, b) -> a.toDouble() < b.toDouble() })
        if (frequency <= frequencies.first().toDouble()) return gains.first().toDouble()
        for (index in 1 until frequencies.size) {
            val upper = frequencies[index].toDouble()
            if (frequency <= upper) {
                val lower = frequencies[index - 1].toDouble()
                val fraction = ln(frequency / lower) / ln(upper / lower)
                return gains[index - 1].toDouble() * (1 - fraction) + gains[index].toDouble() * fraction
            }
        }
        return gains.last().toDouble()
    }
}
