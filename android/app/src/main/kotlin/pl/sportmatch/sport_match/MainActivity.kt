package pl.sportmatch.sport_match

import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Gives Dart the Maps key from the manifest (secrets.properties) plus the package/SHA-1 headers
        // Google requires when this Android-restricted key is used for REST calls (Places).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pl.sportmatch/keys").setMethodCallHandler { _, result ->
            try {
                val meta = packageManager.getApplicationInfo(packageName, PackageManager.GET_META_DATA).metaData
                val sig = packageManager.getPackageInfo(packageName, PackageManager.GET_SIGNING_CERTIFICATES)
                    .signingInfo!!.apkContentsSigners[0]
                val sha1 = MessageDigest.getInstance("SHA-1").digest(sig.toByteArray())
                    .joinToString("") { "%02X".format(it) }
                result.success(mapOf(
                    "key" to meta.getString("com.google.android.geo.API_KEY"),
                    "headers" to mapOf("X-Android-Package" to packageName, "X-Android-Cert" to sha1),
                ))
            } catch (e: Exception) {
                result.error("keys", e.message, null)
            }
        }
    }
}
