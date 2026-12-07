package io.github.florianruen.envelo

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATES_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "primaryAbi" -> result.success(Build.SUPPORTED_ABIS.firstOrNull())
                    "updatesDirectory" -> result.success(updatesDirectory().absolutePath)
                    "canInstallPackages" ->
                        result.success(packageManager.canRequestPackageInstalls())
                    "openInstallSettings" -> {
                        startActivity(
                            Intent(
                                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:$packageName"),
                            ),
                        )
                        result.success(null)
                    }
                    "installApk" -> installApk(call.argument<String>("path"), result)
                    else -> result.notImplemented()
                }
            }
    }

    /** Downloaded updates, shared with the installer through `res/xml/update_paths.xml`. */
    private fun updatesDirectory() = File(cacheDir, "updates").apply { mkdirs() }

    private fun installApk(
        path: String?,
        result: MethodChannel.Result,
    ) {
        val apk = path?.let { File(it).canonicalFile }
        if (apk == null || !apk.isFile || apk.parentFile != updatesDirectory().canonicalFile) {
            result.error("invalid_path", "Not a downloaded update: $path", null)
            return
        }
        // ACTION_VIEW on a content URI: ACTION_INSTALL_PACKAGE is deprecated
        // since Android 10 and opens the same installer.
        val intent =
            Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(
                    FileProvider.getUriForFile(this@MainActivity, "$packageName.updates", apk),
                    "application/vnd.android.package-archive",
                )
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
        try {
            startActivity(intent)
            result.success(null)
        } catch (e: ActivityNotFoundException) {
            result.error("no_installer", e.message, null)
        }
    }

    private companion object {
        const val UPDATES_CHANNEL = "io.github.florianruen.envelo/updates"
    }
}
