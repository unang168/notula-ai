package id.notulaai.notula_ai

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.os.ResultReceiver
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.IntentCompat

class MomProcessingService : Service() {
    companion object {
        const val EXTRA_STARTED = "started"
        const val STARTED = 1
        private const val CHANNEL_ID = "notula_ai_mom_processing"
        private const val NOTIFICATION_ID = 4103
        private const val WAKE_LOCK_TIMEOUT_MS = 60 * 60 * 1000L
    }

    private var wakeLock: PowerManager.WakeLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val receiver = intent?.let {
            IntentCompat.getParcelableExtra(it, EXTRA_STARTED, ResultReceiver::class.java)
        }
        var started = false
        try {
            val manager = getSystemService(NotificationManager::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                manager.createNotificationChannel(
                    NotificationChannel(CHANNEL_ID, "Pemrosesan MOM", NotificationManager.IMPORTANCE_LOW),
                )
            }
            val openApp = PendingIntent.getActivity(
                this,
                NOTIFICATION_ID,
                Intent(this, MainActivity::class.java).apply {
                    addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                },
                PendingIntent.FLAG_IMMUTABLE,
            )
            val notification = NotificationCompat.Builder(this, CHANNEL_ID)
                .setSmallIcon(android.R.drawable.stat_notify_sync)
                .setContentTitle("NotulaAI sedang memproses MOM")
                .setContentText("Proses berjalan saat layar dikunci.")
                .setProgress(0, 0, true)
                .setOngoing(true)
                .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
                .setContentIntent(openApp)
                .build()
            ServiceCompat.startForeground(
                this,
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
            )
            if (wakeLock?.isHeld != true) {
                wakeLock = getSystemService(PowerManager::class.java)
                    .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "NotulaAI:MomProcessing")
                    .apply { acquire(WAKE_LOCK_TIMEOUT_MS) }
            }
            started = true
        } catch (e: RuntimeException) {
            Log.w("MomProcessingService", "Could not start MOM processing service", e)
            stopSelf(startId)
        } finally {
            receiver?.send(if (started) STARTED else 0, null)
        }
        return START_NOT_STICKY
    }

    override fun onTimeout(startId: Int, fgsType: Int) {
        stopSelf()
    }

    override fun onDestroy() {
        wakeLock?.let { if (it.isHeld) it.release() }
        ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
        super.onDestroy()
    }
}
