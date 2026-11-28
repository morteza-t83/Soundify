package com.example.soundify

import android.content.Context
import android.os.Build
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
        "/data/local/bin/su",
        "/data/local/xbin/su",
        "/data/local/su",
        "/system/sd/xbin/su",
        "/system/bin/.ext/.su",
        "/system/usr/we-need-root/su-backup",
        "/system/app/Superuser.apk",
    )

    private val rootManagerPackages = listOf(
        "com.topjohnwu.magisk",
        "me.weishu.kernelsu",
        "me.bmax.apatch",
        "eu.chainfire.supersu",
        "com.noshufou.android.su",
        "com.koushikdutta.superuser",
    )

    fun checkStatus(context: Context): Map<String, Boolean> = mapOf(
        "rootDetected" to hasRootIndicators(
            executablePath = System.getenv("PATH").orEmpty(),
            isFile = { path -> runCatching { File(path).isFile }.getOrDefault(false) },
            isPackageInstalled = { name ->
                runCatching {
                    context.packageManager.getPackageInfo(name, 0)
                    true
                }.getOrDefault(false)
            },
        ),
        "emulatorDetected" to hasEmulatorIndicators(
            model = Build.MODEL,
            hardware = Build.HARDWARE,
            product = Build.PRODUCT,
        ),
    )

    internal fun hasRootIndicators(
        executablePath: String,
        isFile: (String) -> Boolean,
        isPackageInstalled: (String) -> Boolean,
    ): Boolean {
        if (rootPaths.any(isFile)) return true
        if (rootManagerPackages.any(isPackageInstalled)) return true
        return executablePath.split(File.pathSeparator).any {
            it.isNotEmpty() && isFile("$it/su")
        }
    }

    internal fun hasEmulatorIndicators(
        model: String,
        hardware: String,
        product: String,
    ): Boolean {
        val normalizedModel = model.lowercase()
        val normalizedHardware = hardware.lowercase()
        val normalizedProduct = product.lowercase()

        return normalizedHardware in setOf("goldfish", "ranchu", "vbox86", "cutf_cvm") ||
            normalizedModel.startsWith("sdk_gphone") ||
            normalizedModel.contains("android sdk built for") ||
            normalizedModel.contains("emulator") ||
            normalizedProduct.startsWith("sdk_") ||
            normalizedProduct in setOf("sdk", "google_sdk", "vbox86p")
    }
}
