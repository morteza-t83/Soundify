package com.example.soundify

import android.os.Build
import android.os.Process
import java.io.File

internal object AndroidDeviceSecurityChecker {
    private val rootPaths = listOf(
        "/system/bin/su",
        "/system/xbin/su",
        "/system/sbin/su",
        "/sbin/su",
        "/vendor/bin/su",
        "/su/bin/su",
        "/debug_ramdisk/su",
        "/data/adb/magisk/magisk",
        "/data/adb/ksu/bin/ksud",
    )

    fun checkStatus(): Map<String, Boolean> = mapOf(
        "rootDetected" to hasRootIndicators(),
        "emulatorDetected" to hasEmulatorIndicators(),
    )

    private fun hasRootIndicators(): Boolean {
        if (Process.myUid() == 0 || rootPaths.any { File(it).isFile }) return true

        val executableDirectories = System.getenv("PATH").orEmpty().split(File.pathSeparator)
        return executableDirectories.any { it.isNotEmpty() && File(it, "su").isFile }
    }

    private fun hasEmulatorIndicators(): Boolean {
        val fingerprint = Build.FINGERPRINT.lowercase()
        val model = Build.MODEL.lowercase()
        val hardware = Build.HARDWARE.lowercase()
        val product = Build.PRODUCT.lowercase()

        return hardware in setOf("goldfish", "ranchu", "vbox86") ||
            model.startsWith("sdk_gphone") ||
            model.contains("android sdk built for") ||
            model.contains("emulator") ||
            product.startsWith("sdk_") ||
            product in setOf("sdk", "google_sdk", "vbox86p") ||
            fingerprint.startsWith("generic/")
    }
}
