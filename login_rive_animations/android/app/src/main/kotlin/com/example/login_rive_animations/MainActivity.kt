package com.example.login_rive_animations

import android.content.Intent
import android.net.Uri
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest

class MainActivity : FlutterActivity() {
    private val channelName = "com.example.login_rive_animations/x_oauth"
    private var pendingAuthResult: MethodChannel.Result? = null
    private var awaitingAuthReturn = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "sha256Base64Url" -> {
                        val input = call.argument<String>("input") ?: ""
                        val digest = MessageDigest.getInstance("SHA-256")
                            .digest(input.toByteArray(Charsets.US_ASCII))
                        val encoded = Base64.encodeToString(
                            digest,
                            Base64.URL_SAFE or Base64.NO_WRAP or Base64.NO_PADDING
                        )
                        result.success(encoded)
                    }
                    "startAuth" -> {
                        val url = call.argument<String>("url")
                        if (url.isNullOrEmpty()) {
                            result.error("INVALID_URL", "Missing auth URL", null)
                            return@setMethodCallHandler
                        }
                        pendingAuthResult?.success(null)
                        pendingAuthResult = result
                        awaitingAuthReturn = false
                        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
                        startActivity(intent)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onPause() {
        super.onPause()
        if (pendingAuthResult != null) {
            awaitingAuthReturn = true
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val data = intent.data
        if (data != null && data.scheme == "loginbear" && data.host == "callback") {
            val callbackResult = pendingAuthResult
            pendingAuthResult = null
            awaitingAuthReturn = false
            callbackResult?.success(data.toString())
        }
    }

    override fun onResume() {
        super.onResume()
        if (awaitingAuthReturn && pendingAuthResult != null) {
            val callbackResult = pendingAuthResult
            pendingAuthResult = null
            awaitingAuthReturn = false
            callbackResult?.success(null)
        }
    }
}
