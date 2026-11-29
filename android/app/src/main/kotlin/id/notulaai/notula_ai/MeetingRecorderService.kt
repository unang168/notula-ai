package id.notulaai.notula_ai

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.MediaRecorder
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.os.SystemClock
import androidx.core.app.NotificationCompat
import java.io.File

class MeetingRecorderService : Service() {

    companion object {
        const val ACTION_START = "id.notulaai.action.START_RECORDING"
        const val ACTION_PAUSE = "id.notulaai.action.PAUSE_RECORDING"
        const val ACTION_RESUME = "id.notulaai.action.RESUME_RECORDING"
        const val ACTION_STOP = "id.notulaai.action.STOP_RECORDING"

        const val EXTRA_OUTPUT_PATH = "output_path"
        const val EXTRA_TITLE = "title"

        private const val CHANNEL_ID = "notula_ai_recording_channel"
        private const val NOTIFICATION_ID = 4101

        @Volatile
        private var instance: MeetingRecorderService? = null

        @Volatile
        var isRecording: Boolean = false
            private set

        @Volatile
        var isPaused: Boolean = false
            private set

        @Volatile
        var currentOutputPath: String? = null
            private set

        @Volatile
        var currentTitle: String = "Merekam Rapat"
            private set

        @Volatile
        private var accumulatedMs: Long = 0L

        @Volatile
        private var segmentStartElapsedMs: Long = 0L

        @Volatile
        var lastError: String? = null
            private set

        fun getElapsedSeconds(): Int {
            val totalMs = if (isRecording && !isPaused) {
                accumulatedMs + (SystemClock.elapsedRealtime() - segmentStartElapsedMs)
            } else {
                accumulatedMs
            }
            return (totalMs / 1000L).toInt().coerceAtLeast(0)
        }

        fun getNormalizedAmplitude(): Double {
            val svc = instance ?: return 0.0
            if (!isRecording || isPaused) return 0.0
            return try {
                val raw = svc.recorder?.maxAmplitude ?: 0
                // Normalize 0..32767 to 0.0..1.0 with slight boost for speech clarity
                ((raw.toDouble() / 22000.0).coerceIn(0.0, 1.0))
            } catch (_: Throwable) {
                0.0
            }
        }

        fun stopSync(): Map<String, Any?> {
            val path = currentOutputPath
            val duration = getElapsedSeconds()
            instance?.stopRecordingInternal()
            val file = if (path != null) File(path) else null
            val sizeBytes = if (file != null && file.exists()) file.length() else 0L
            return mapOf(
                "path" to path,
                "durationSec" to duration,
                "sizeBytes" to sizeBytes,
            )
        }
    }

    private var recorder: MediaRecorder? = null
    private var wakeLock: PowerManager.WakeLock? = null

    override fun onCreate() {
        super.onCreate()
        instance = this
        ensureNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_START -> {
                val path = intent.getStringExtra(EXTRA_OUTPUT_PATH)
                val title = intent.getStringExtra(EXTRA_TITLE) ?: "Merekam Rapat"
                if (!path.isNullOrEmpty()) {
                    startRecordingInternal(path, title)
                }
            }
            ACTION_PAUSE -> pauseRecordingInternal()
            ACTION_RESUME -> resumeRecordingInternal()
            ACTION_STOP -> stopRecordingInternal()
        }
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        releaseRecorder()
        releaseWakeLock()
        instance = null
        super.onDestroy()
    }

    private fun startRecordingInternal(path: String, title: String) {
        if (isRecording) {
            stopRecordingInternal()
        }
        lastError = null
        try {
            val outFile = File(path)
            outFile.parentFile?.mkdirs()

            currentOutputPath = path
            currentTitle = title
            accumulatedMs = 0L

            val notification = buildNotification(title, "Merekam audio rapat di latar belakang...")
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE,
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }

            acquireWakeLock()

            val mr = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                MediaRecorder(this)
            } else {
                @Suppress("DEPRECATION")
                MediaRecorder()
            }
            mr.setAudioSource(MediaRecorder.AudioSource.MIC)
            mr.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            mr.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            mr.setAudioChannels(1)
            mr.setAudioSamplingRate(16000)
            mr.setAudioEncodingBitRate(48000)
            mr.setOutputFile(path)
            mr.prepare()
            mr.start()

            recorder = mr
            isRecording = true
            isPaused = false
            segmentStartElapsedMs = SystemClock.elapsedRealtime()
        } catch (e: Throwable) {
            lastError = e.message ?: e.toString()
            releaseRecorder()
            releaseWakeLock()
            isRecording = false
            isPaused = false
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
        }
    }

    private fun pauseRecordingInternal() {
        if (!isRecording || isPaused) return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                recorder?.pause()
                accumulatedMs += SystemClock.elapsedRealtime() - segmentStartElapsedMs
                isPaused = true
                updateNotification(currentTitle, "Rekaman dijeda — ketuk untuk kembali ke NotulaAI")
            }
        } catch (e: Throwable) {
            lastError = e.message
        }
    }

    private fun resumeRecordingInternal() {
        if (!isRecording || !isPaused) return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                recorder?.resume()
                segmentStartElapsedMs = SystemClock.elapsedRealtime()
                isPaused = false
                updateNotification(currentTitle, "Merekam audio rapat di latar belakang...")
            }
        } catch (e: Throwable) {
            lastError = e.message
        }
    }

    private fun stopRecordingInternal() {
        if (isRecording && !isPaused) {
            accumulatedMs += SystemClock.elapsedRealtime() - segmentStartElapsedMs
        }
        releaseRecorder()
        releaseWakeLock()
        isRecording = false
        isPaused = false
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun releaseRecorder() {
        val mr = recorder
        recorder = null
        if (mr != null) {
            try {
                mr.stop()
            } catch (_: Throwable) {
            }
            try {
                mr.reset()
                mr.release()
            } catch (_: Throwable) {
            }
        }
    }

    private fun acquireWakeLock() {
        if (wakeLock == null) {
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "NotulaAI::MeetingRecorderWakeLock")
        }
        if (wakeLock?.isHeld == false) {
            // Up to 4 hours safety timeout
            wakeLock?.acquire(4 * 60 * 60 * 1000L)
        }
    }

    private fun releaseWakeLock() {
        try {
            if (wakeLock?.isHeld == true) {
                wakeLock?.release()
            }
        } catch (_: Throwable) {
        }
        wakeLock = null
    }

    private fun ensureNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Perekaman Rapat Berlangsung",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "Menjaga rekaman audio rapat tetap aktif saat layar terkunci."
                setShowBadge(false)
            }
            manager.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(title: String, subtitle: String): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle(title)
            .setContentText(subtitle)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setUsesChronometer(true)
            .setContentIntent(pendingIntent)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .build()
    }

    private fun updateNotification(title: String, subtitle: String) {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.notify(NOTIFICATION_ID, buildNotification(title, subtitle))
    }
}
