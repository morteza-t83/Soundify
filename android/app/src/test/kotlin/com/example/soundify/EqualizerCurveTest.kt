package com.example.soundify

import org.junit.Assert.assertEquals
import org.junit.Test
import kotlin.math.sqrt

class EqualizerCurveTest {
    private val frequencies = listOf(60, 230, 910, 3600, 14000)
    private val gains = listOf(5, 2, -2, 2, 5)

    @Test
    fun mapsDeviceBandsByLogFrequencyAndClampsEndpoints() {
        assertEquals(5.0, EqualizerCurve.gainAt(20.0, frequencies, gains), 0.001)
        assertEquals(5.0, EqualizerCurve.gainAt(20000.0, frequencies, gains), 0.001)
        assertEquals(-2.0, EqualizerCurve.gainAt(910.0, frequencies, gains), 0.001)
        assertEquals(0.0, EqualizerCurve.gainAt(sqrt(230.0 * 910), frequencies, gains), 0.001)
    }

    @Test
    fun normalRemainsFlatForArbitraryDeviceFrequencies() {
        for (frequency in listOf(31.0, 125.0, 500.0, 2000.0, 8000.0, 16000.0)) {
            assertEquals(0.0, EqualizerCurve.gainAt(frequency, frequencies, listOf(0, 0, 0, 0, 0)), 0.001)
        }
    }

    @Test(expected = IllegalArgumentException::class)
    fun rejectsInvalidFrequencyBands() {
        EqualizerCurve.gainAt(100.0, listOf(60, 230, 0, 3600, 14000), gains)
    }
}
