package com.hoithanh.church_reading_app

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.hoithanh.church_reading_app/background_audio"
    private var requestedNotificationPermission = false

    private fun ensureNotificationPermissionIfNeeded() {
        if (requestedNotificationPermission) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
                PackageManager.PERMISSION_GRANTED
            ) {
                requestedNotificationPermission = true
                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 4611)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)

        BackgroundAudioService.onRemoteAction = { action ->
            runOnUiThread {
                channel.invokeMethod("remoteAction", action)
            }
        }

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateNowPlaying" -> {
                    ensureNotificationPermissionIfNeeded()
                    val intent = Intent(this, BackgroundAudioService::class.java).apply {
                        action = BackgroundAudioService.ACTION_UPDATE
                        putExtra("bookTitle", call.argument<String>("bookTitle") ?: "Sách Hội Thánh")
                        putExtra("chapterTitle", call.argument<String>("chapterTitle") ?: "")
                        putExtra("voiceName", call.argument<String>("voiceName") ?: "VieNeu ONNX")
                        putExtra("isPlaying", call.argument<Boolean>("isPlaying") ?: false)
                        putExtra("speed", call.argument<Double>("speed") ?: 1.0)
                        putExtra("sentenceIndex", call.argument<Int>("sentenceIndex") ?: 0)
                        putExtra("totalSentences", call.argument<Int>("totalSentences") ?: 1)
                    }
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                    } catch (_: Exception) {
                        // Tránh lỗi hệ thống khi gọi từ nền trên Android 12+
                    }
                    result.success(true)
                }
                "clearNowPlaying" -> {
                    val intent = Intent(this, BackgroundAudioService::class.java).apply {
                        action = BackgroundAudioService.ACTION_CLEAR
                    }
                    try {
                        startService(intent)
                    } catch (_: Exception) {}
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }
}
