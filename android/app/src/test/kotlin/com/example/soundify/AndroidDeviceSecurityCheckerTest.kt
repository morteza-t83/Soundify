package com.example.soundify

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class AndroidDeviceSecurityCheckerTest {
    @Test
    fun detectsKnownSuLocations() {
        for (path in listOf("/system/xbin/su", "/system/bin/.ext/.su")) {
            assertTrue(
                AndroidDeviceSecurityChecker.hasRootIndicators(
                    executablePath = "",
                    isFile = { it == path },
                    isPackageInstalled = { false },
                ),
            )
        }
    }

    @Test
    fun detectsRootManagersWithoutVisibleSuFiles() {
        for (name in listOf("com.topjohnwu.magisk", "me.weishu.kernelsu", "me.bmax.apatch")) {
            assertTrue(
                AndroidDeviceSecurityChecker.hasRootIndicators(
                    executablePath = "",
                    isFile = { false },
                    isPackageInstalled = { it == name },
                ),
            )
        }
    }

    @Test
    fun detectsSuOnExecutablePath() {
        assertTrue(
            AndroidDeviceSecurityChecker.hasRootIndicators(
                executablePath = "/system/bin${java.io.File.pathSeparator}/custom/bin",
                isFile = { it == "/custom/bin/su" },
                isPackageInstalled = { false },
            ),
        )
    }

    @Test
    fun noVisibleEvidenceDoesNotReportRoot() {
        assertFalse(
            AndroidDeviceSecurityChecker.hasRootIndicators(
                executablePath = "",
                isFile = { false },
                isPackageInstalled = { false },
            ),
        )
    }

    @Test
    fun physicalGenericSystemImageDoesNotReportEmulator() {
        assertFalse(
            AndroidDeviceSecurityChecker.hasEmulatorIndicators(
                model = "Pixel 6",
                hardware = "raven",
                product = "generic_arm64",
            ),
        )
    }

    @Test
    fun recognizesEmulatorHardwareModelsAndProducts() {
        for (hardware in listOf("goldfish", "RANCHU", "vbox86", "cutf_cvm")) {
            assertTrue(
                AndroidDeviceSecurityChecker.hasEmulatorIndicators(
                    model = "Virtual device",
                    hardware = hardware,
                    product = "virtual",
                ),
            )
        }
        assertTrue(
            AndroidDeviceSecurityChecker.hasEmulatorIndicators(
                model = "sdk_gphone64_arm64",
                hardware = "unknown",
                product = "unknown",
            ),
        )
        assertTrue(
            AndroidDeviceSecurityChecker.hasEmulatorIndicators(
                model = "unknown",
                hardware = "unknown",
                product = "sdk_phone64_x86_64",
            ),
        )
    }
}
