package com.duyhtp.ailakegiamao

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ai_la_ke_gia_mao/build_metadata")
            .setMethodCallHandler { call, result ->
                if (call.method != "get") result.notImplemented()
                else {
                    try {
                        val info = packageManager.getPackageInfo(packageName, 0)
                        val number = if (android.os.Build.VERSION.SDK_INT >= 28) info.longVersionCode else info.versionCode.toLong()
                        result.success(mapOf("version" to info.versionName, "build" to number.toString()))
                    } catch (_: Exception) { result.error("metadata_unavailable", "Metadata unavailable", null) }
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ai_la_ke_gia_mao/room_invitation")
            .setMethodCallHandler { call, result ->
                if (call.method != "share") {
                    result.notImplemented()
                } else {
                    val text = call.argument<String>("text")
                    if (text.isNullOrBlank() || text.length > 1000) {
                        result.error("invalid_invitation", "Invalid invitation", null)
                    } else {
                        try {
                            startActivity(Intent.createChooser(Intent(Intent.ACTION_SEND).apply {
                                type = "text/plain"
                                putExtra(Intent.EXTRA_TEXT, text)
                            }, null))
                            result.success(null)
                        } catch (_: Exception) {
                            result.error("share_unavailable", "Sharing unavailable", null)
                        }
                    }
                }
            }
    }
}
