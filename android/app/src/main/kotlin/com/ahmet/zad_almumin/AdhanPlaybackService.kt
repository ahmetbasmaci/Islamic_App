package com.ahmet.zad_almumin

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat

/**
 * Reliable native Android ForegroundService that plays Adhan MP3 files directly
 * from `res/raw` using [MediaPlayer] instead of relying on OEM-restricted
 * `NotificationChannel` custom sounds (fixes silent Adhan on MIUI 12/12.5,
 * HyperOS, Samsung One UI, Huawei EMUI, Oppo ColorOS, and Vivo FuntouchOS).
 */
class AdhanPlaybackService : Service() {

    companion object {
        const val CHANNEL_ID = "zad_almumin_adhan_live_v1"
        const val DEFAULT_NOTIFICATION_ID = 7801
        const val ACTION_PLAY_ADHAN = "com.ahmet.zad_almumin.ACTION_PLAY_ADHAN"
        const val ACTION_STOP_ADHAN = "com.ahmet.zad_almumin.ACTION_STOP_ADHAN"

        const val EXTRA_NOTIFICATION_ID = "extra_notification_id"
        const val EXTRA_TITLE = "extra_title"
        const val EXTRA_BODY = "extra_body"
        const val EXTRA_RAW_NAME = "extra_raw_name"
        const val EXTRA_STOP_LABEL = "extra_stop_label"

        private const val MAX_PLAYBACK_MS = 65_000L

        fun startPlayback(
            context: Context,
            notificationId: Int,
            title: String,
            body: String,
            rawName: String,
            stopLabel: String,
        ) {
            val intent = Intent(context, AdhanPlaybackService::class.java).apply {
                action = ACTION_PLAY_ADHAN
                putExtra(EXTRA_NOTIFICATION_ID, notificationId)
                putExtra(EXTRA_TITLE, title)
                putExtra(EXTRA_BODY, body)
                putExtra(EXTRA_RAW_NAME, rawName)
                putExtra(EXTRA_STOP_LABEL, stopLabel)
            }
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
            } catch (_: Exception) {
                // Fallback if OS temporarily blocks FGS start
            }
        }

        fun stopPlayback(context: Context) {
            try {
                context.stopService(Intent(context, AdhanPlaybackService::class.java))
            } catch (_: Exception) {
                // Ignore if service is not running
            }
        }

        fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val existing = nm.getNotificationChannel(CHANNEL_ID)
            if (existing != null) return

            val channel = NotificationChannel(
                CHANNEL_ID,
                "الأذان المباشر • زاد المؤمن",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "إشعار الأذان المباشر مع زر الإيقاف (يتم تشغيل الصوت مباشرة لضمان العمل على جميع الأجهزة)"
                // Silent channel so MediaPlayer plays the exact Adhan once with zero double audio.
                setSound(null, null)
                enableVibration(true)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                setShowBadge(true)
            }
            nm.createNotificationChannel(channel)
        }
    }

    private var mediaPlayer: MediaPlayer? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private var audioFocusRequest: AudioFocusRequest? = null
    private var shakeDetector: ShakeDetector? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private val autoStopRunnable = Runnable { stopPlaybackAndSelf() }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP_ADHAN) {
            stopPlaybackAndSelf()
            return START_NOT_STICKY
        }

        ensureChannel(this)

        val notifId = intent?.getIntExtra(EXTRA_NOTIFICATION_ID, DEFAULT_NOTIFICATION_ID)
            ?: DEFAULT_NOTIFICATION_ID
        val title = intent?.getStringExtra(EXTRA_TITLE)?.takeIf { it.isNotBlank() } ?: "الأذان"
        val body = intent?.getStringExtra(EXTRA_BODY)?.takeIf { it.isNotBlank() }
            ?: "حيّ على الصلاة، حيّ على الفلاح"
        val rawName = intent?.getStringExtra(EXTRA_RAW_NAME)?.takeIf { it.isNotBlank() }
            ?: "adhan_makkah"
        val stopLabel = intent?.getStringExtra(EXTRA_STOP_LABEL)?.takeIf { it.isNotBlank() }
            ?: "إيقاف الأذان"

        val notification = buildNotification(
            notificationId = notifId,
            title = title,
            body = body,
            stopLabel = stopLabel,
        )

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                ServiceCompat.startForeground(
                    this,
                    notifId,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK,
                )
            } else {
                startForeground(notifId, notification)
            }
        } catch (_: Exception) {
            stopPlaybackAndSelf()
            return START_NOT_STICKY
        }

        playRawAudio(rawName)
        return START_NOT_STICKY
    }

    private fun buildNotification(
        notificationId: Int,
        title: String,
        body: String,
        stopLabel: String,
    ): Notification {
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val contentPi = PendingIntent.getActivity(
            this,
            notificationId,
            launchIntent ?: Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val stopIntent = Intent(this, AdhanAlarmReceiver::class.java).apply {
            action = AdhanAlarmReceiver.ACTION_STOP_ADHAN
        }
        val stopPi = PendingIntent.getBroadcast(
            this,
            notificationId + 500,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_zad_almumin)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setContentIntent(contentPi)
            .setDeleteIntent(stopPi)
            .setOngoing(false)
            .setAutoCancel(true)
            .setSound(null)
            .addAction(0, stopLabel, stopPi)
            .build()
    }

    private fun playRawAudio(rawName: String) {
        releasePlayer()
        acquireShortWakeLock()

        var resId = resources.getIdentifier(rawName, "raw", packageName)
        if (resId == 0) {
            resId = resources.getIdentifier("adhan_makkah", "raw", packageName)
        }
        if (resId == 0) {
            stopPlaybackAndSelf()
            return
        }

        val audioAttrs = selectBestAudioAttributes()
        requestAudioFocus(audioAttrs)

        try {
            val afd = resources.openRawResourceFd(resId)
            val player = MediaPlayer().apply {
                setAudioAttributes(audioAttrs)
                setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                afd.close()
                isLooping = false
                setOnCompletionListener { stopPlaybackAndSelf() }
                setOnErrorListener { _, _, _ ->
                    stopPlaybackAndSelf()
                    true
                }
                prepare()
                start()
            }
            mediaPlayer = player
            startShakeSilenceIfEnabled()
            mainHandler.removeCallbacks(autoStopRunnable)
            mainHandler.postDelayed(autoStopRunnable, MAX_PLAYBACK_MS)
        } catch (_: Exception) {
            stopPlaybackAndSelf()
        }
    }

    private fun startShakeSilenceIfEnabled() {
        stopShakeDetector()
        if (!ShakeDetector.isEnabled(this)) return
        val detector = ShakeDetector(this) {
            mainHandler.post { stopPlaybackAndSelf() }
        }
        if (detector.start()) {
            shakeDetector = detector
        }
    }

    private fun stopShakeDetector() {
        shakeDetector?.stop()
        shakeDetector = null
    }

    /**
     * Prefers the Alarm audio stream (works through Doze and lock screen),
     * but seamlessly falls back to Media or Ringtone if the user's Alarm
     * slider happens to be muted at 0 while Media/Ringtone is audible.
     */
    private fun selectBestAudioAttributes(): AudioAttributes {
        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val alarmVol = am.getStreamVolume(AudioManager.STREAM_ALARM)
        val mediaVol = am.getStreamVolume(AudioManager.STREAM_MUSIC)
        val ringVol = am.getStreamVolume(AudioManager.STREAM_RING)

        val (usage, contentType) = when {
            alarmVol > 0 ->
                AudioAttributes.USAGE_ALARM to AudioAttributes.CONTENT_TYPE_SONIFICATION
            mediaVol > 0 ->
                AudioAttributes.USAGE_MEDIA to AudioAttributes.CONTENT_TYPE_MUSIC
            ringVol > 0 ->
                AudioAttributes.USAGE_NOTIFICATION_RINGTONE to AudioAttributes.CONTENT_TYPE_SONIFICATION
            else ->
                AudioAttributes.USAGE_ALARM to AudioAttributes.CONTENT_TYPE_SONIFICATION
        }

        return AudioAttributes.Builder()
            .setUsage(usage)
            .setContentType(contentType)
            .build()
    }

    private fun requestAudioFocus(attrs: AudioAttributes) {
        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val req = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
                    .setAudioAttributes(attrs)
                    .setAcceptsDelayedFocusGain(false)
                    .setOnAudioFocusChangeListener { }
                    .build()
                audioFocusRequest = req
                am.requestAudioFocus(req)
            } else {
                @Suppress("DEPRECATION")
                am.requestAudioFocus(
                    null,
                    AudioManager.STREAM_ALARM,
                    AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK,
                )
            }
        } catch (_: Exception) {
            // Non-fatal
        }
    }

    private fun abandonAudioFocus() {
        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                audioFocusRequest?.let { am.abandonAudioFocusRequest(it) }
                audioFocusRequest = null
            } else {
                @Suppress("DEPRECATION")
                am.abandonAudioFocus(null)
            }
        } catch (_: Exception) {
            // Non-fatal
        }
    }

    private fun acquireShortWakeLock() {
        try {
            releaseWakeLock()
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            wakeLock = pm.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK,
                "zad_almumin:AdhanPlaybackWakeLock",
            ).apply {
                setReferenceCounted(false)
                acquire(MAX_PLAYBACK_MS)
            }
        } catch (_: Exception) {
            // Non-fatal
        }
    }

    private fun releaseWakeLock() {
        try {
            wakeLock?.let {
                if (it.isHeld) it.release()
            }
        } catch (_: Exception) {
            // Ignore
        } finally {
            wakeLock = null
        }
    }

    private fun releasePlayer() {
        mainHandler.removeCallbacks(autoStopRunnable)
        stopShakeDetector()
        try {
            mediaPlayer?.let {
                if (it.isPlaying) it.stop()
                it.reset()
                it.release()
            }
        } catch (_: Exception) {
            // Ignore
        } finally {
            mediaPlayer = null
        }
        abandonAudioFocus()
        releaseWakeLock()
    }

    private fun stopPlaybackAndSelf() {
        releasePlayer()
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(STOP_FOREGROUND_REMOVE)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(true)
            }
        } catch (_: Exception) {
            // Ignore
        }
        stopSelf()
    }

    override fun onDestroy() {
        releasePlayer()
        super.onDestroy()
    }
}
