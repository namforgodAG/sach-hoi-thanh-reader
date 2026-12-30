package com.hoithanh.church_reading_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.MediaMetadata
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import android.os.IBinder

/**
 * Android Foreground Media Service giúp nghe đọc sách liên tục ngoài màn hình khóa
 * và khi chuyển sang ứng dụng khác (hiển thị đầy đủ nút Lùi câu / Phát-Tạm dừng / Tới câu).
 */
class BackgroundAudioService : Service() {
    companion object {
        const val CHANNEL_ID = "sach_hoi_thanh_audio_playback"
        const val NOTIFICATION_ID = 4610

        const val ACTION_UPDATE = "com.hoithanh.church_reading_app.ACTION_UPDATE"
        const val ACTION_CLEAR = "com.hoithanh.church_reading_app.ACTION_CLEAR"
        const val ACTION_REMOTE_PLAY = "com.hoithanh.church_reading_app.REMOTE_PLAY"
        const val ACTION_REMOTE_PAUSE = "com.hoithanh.church_reading_app.REMOTE_PAUSE"
        const val ACTION_REMOTE_NEXT = "com.hoithanh.church_reading_app.REMOTE_NEXT"
        const val ACTION_REMOTE_PREV = "com.hoithanh.church_reading_app.REMOTE_PREV"

        var onRemoteAction: ((String) -> Unit)? = null
    }

    private var mediaSession: MediaSession? = null

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        mediaSession = MediaSession(this, "SachHoiThanhAudio").apply {
            setCallback(object : MediaSession.Callback() {
                override fun onPlay() {
                    onRemoteAction?.invoke("play")
                }

                override fun onPause() {
                    onRemoteAction?.invoke("pause")
                }

                override fun onSkipToNext() {
                    onRemoteAction?.invoke("next")
                }

                override fun onSkipToPrevious() {
                    onRemoteAction?.invoke("previous")
                }

                override fun onStop() {
                    onRemoteAction?.invoke("stop")
                }
            })
            isActive = true
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_REMOTE_PLAY -> onRemoteAction?.invoke("play")
            ACTION_REMOTE_PAUSE -> onRemoteAction?.invoke("pause")
            ACTION_REMOTE_NEXT -> onRemoteAction?.invoke("next")
            ACTION_REMOTE_PREV -> onRemoteAction?.invoke("previous")
            ACTION_CLEAR -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    stopForeground(STOP_FOREGROUND_REMOVE)
                } else {
                    @Suppress("DEPRECATION")
                    stopForeground(true)
                }
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_UPDATE -> {
                val bookTitle = intent.getStringExtra("bookTitle") ?: "Thiên Thư"
                val chapterTitle = intent.getStringExtra("chapterTitle") ?: ""
                val voiceName = intent.getStringExtra("voiceName") ?: "VieNeu ONNX"
                val isPlaying = intent.getBooleanExtra("isPlaying", false)
                val speed = intent.getDoubleExtra("speed", 1.0).toFloat()
                val sentenceIdx = intent.getIntExtra("sentenceIndex", 0)
                val totalSentences = intent.getIntExtra("totalSentences", 1).coerceAtLeast(1)

                updateSessionAndNotification(
                    bookTitle,
                    chapterTitle,
                    voiceName,
                    isPlaying,
                    speed,
                    sentenceIdx,
                    totalSentences
                )
            }
        }
        return START_STICKY
    }

    private fun updateSessionAndNotification(
        bookTitle: String,
        chapterTitle: String,
        voiceName: String,
        isPlaying: Boolean,
        speed: Float,
        sentenceIdx: Int,
        totalSentences: Int
    ) {
        val subtitle = "$chapterTitle • $voiceName"
        mediaSession?.setMetadata(
            MediaMetadata.Builder()
                .putString(MediaMetadata.METADATA_KEY_TITLE, bookTitle)
                .putString(MediaMetadata.METADATA_KEY_ARTIST, subtitle)
                .putString(MediaMetadata.METADATA_KEY_ALBUM, "Thiên Thư")
                .putLong(MediaMetadata.METADATA_KEY_DURATION, (totalSentences * 6000).toLong())
                .build()
        )

        val stateBuilder = PlaybackState.Builder()
            .setActions(
                PlaybackState.ACTION_PLAY or
                    PlaybackState.ACTION_PAUSE or
                    PlaybackState.ACTION_PLAY_PAUSE or
                    PlaybackState.ACTION_SKIP_TO_NEXT or
                    PlaybackState.ACTION_SKIP_TO_PREVIOUS or
                    PlaybackState.ACTION_STOP
            )
            .setState(
                if (isPlaying) PlaybackState.STATE_PLAYING else PlaybackState.STATE_PAUSED,
                (sentenceIdx * 6000).toLong(),
                if (isPlaying) speed else 0f
            )
        mediaSession?.setPlaybackState(stateBuilder.build())

        val openAppIntent = packageManager.getLaunchIntentForPackage(packageName)
        val contentIntent = openAppIntent?.let {
            PendingIntent.getActivity(
                this,
                0,
                it,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )
        }

        fun actionPending(action: String, reqCode: Int): PendingIntent {
            val i = Intent(this, BackgroundAudioService::class.java).apply { this.action = action }
            return PendingIntent.getService(
                this,
                reqCode,
                i,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )
        }

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        val playPauseAction = if (isPlaying) {
            @Suppress("DEPRECATION")
            Notification.Action.Builder(
                android.R.drawable.ic_media_pause,
                "Tạm dừng",
                actionPending(ACTION_REMOTE_PAUSE, 2)
            ).build()
        } else {
            @Suppress("DEPRECATION")
            Notification.Action.Builder(
                android.R.drawable.ic_media_play,
                "Phát tiếp",
                actionPending(ACTION_REMOTE_PLAY, 2)
            ).build()
        }

        @Suppress("DEPRECATION")
        val prevAction = Notification.Action.Builder(
            android.R.drawable.ic_media_previous,
            "Câu trước",
            actionPending(ACTION_REMOTE_PREV, 1)
        ).build()

        @Suppress("DEPRECATION")
        val nextAction = Notification.Action.Builder(
            android.R.drawable.ic_media_next,
            "Câu tiếp",
            actionPending(ACTION_REMOTE_NEXT, 3)
        ).build()

        builder
            .setContentTitle(bookTitle)
            .setContentText(subtitle)
            .setSmallIcon(android.R.drawable.ic_lock_silent_mode_off)
            .setOngoing(isPlaying)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .addAction(prevAction)
            .addAction(playPauseAction)
            .addAction(nextAction)
            .setStyle(
                Notification.MediaStyle()
                    .setMediaSession(mediaSession?.sessionToken)
                    .setShowActionsInCompactView(0, 1, 2)
            )
        if (contentIntent != null) {
            builder.setContentIntent(contentIntent)
        }
        val notification = builder.build()

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
        } catch (_: Throwable) {
            // Tránh lỗi trên các bản Android OEM hạn chế ForegroundService
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Nghe đọc sách Thiên Thư",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Điều khiển nghe sách trên màn hình khóa và thanh thông báo"
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            val nm = getSystemService(NotificationManager::class.java)
            nm.createNotificationChannel(channel)
        }
    }

    override fun onDestroy() {
        mediaSession?.isActive = false
        mediaSession?.release()
        mediaSession = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
