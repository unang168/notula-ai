package id.notulaai.notula_ai

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.wifi.WifiManager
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
        const val ACTION_START = "id.notulaai.action.MOM_START"
        const val ACTION_UPDATE_STEP = "id.notulaai.action.MOM_UPDATE_STEP"
        const val EXTRA_STARTED = "started"
        const val EXTRA_STEP = "step"
        const val STARTED = 1
        private const val CHANNEL_ID = "notula_ai_mom_processing"
        private const val NOTIFICATION_ID = 4103
        private const val WAKE_LOCK_TIMEOUT_MS = 60 * 60 * 1000L
    }

    private var wakeLock: PowerManager.WakeLock? = null
    private var wifiLock: WifiManager.WifiLock? = null
    private var isForegroundActive = false

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val action = intent?.action
        val stepText = intent?.getStringExtra(EXTRA_STEP)?.takeIf { it.isNotBlank() }
            ?: "Proses berjalan aman walau layar redup/dikunci."

        if (action == ACTION_UPDATE_STEP && isForegroundActive) {
            try {
                val manager = getSystemService(NotificationManager::class.java)
                manager.notify(NOTIFICATION_ID, buildNotification(stepText))
            } catch (e: RuntimeException) {
                Log.w("MomProcessingService", "Could not update notification step", e)
            }
            return START_NOT_STICKY
        }

        val receiver = intent?.let {
            IntentCompat.getParcelableExtra(it, EXTRA_STARTED, ResultReceiver::class.java)
        }
        var started = false
        try {
            val manager = getSystemService(NotificationManager::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                manager.createNotificationChannel(
                    NotificationChannel(
                        CHANNEL_ID,
                        "Pemrosesan MOM AI",
                        NotificationManager.IMPORTANCE_LOW,
                    ),
                )
            }
            ServiceCompat.startForeground(
                this,
                NOTIFICATION_ID,
                buildNotification(stepText),
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
            )
            isForegroundActive = true
            acquireLocks()
            started = true
        } catch (e: RuntimeException) {
            Log.w("MomProcessingService", "Could not start MOM processing service", e)
            stopSelf(startId)
        } finally {
            receiver?.send(if (started) STARTED else 0, null)
        }
        return START_NOT_STICKY
    }

    private fun buildNotification(stepText: String): Notification {
        val openApp = PendingIntent.getActivity(
            this,
            NOTIFICATION_ID,
            Intent(this, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            },
            PendingIntent.FLAG_IMMUTABLE,
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.stat_notify_sync)
            .setContentTitle("NotulaAI sedang menyusun MOM")
            .setContentText(stepText)
            .setStyle(NotificationCompat.BigTextStyle().bigText(stepText))
            .setProgress(0, 0, true)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
            .setContentIntent(openApp)
            .build()
    }

    private fun acquireLocks() {
        try {
            if (wakeLock?.isHeld != true) {
                wakeLock = getSystemService(PowerManager::class.java)
                    .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "NotulaAI:MomProcessing")
                    .apply {
                        setReferenceCounted(false)
                        acquire(WAKE_LOCK_TIMEOUT_MS)
                    }
            }
        } catch (e: RuntimeException) {
            Log.w("MomProcessingService", "Could not acquire CPU wake lock", e)
        }

        try {
            if (wifiLock?.isHeld != true) {
                val wifiMgr = applicationContext.getSystemService(WifiManager::class.java)
                val lockMode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    WifiManager.WIFI_MODE_FULL_LOW_LATENCY
                } else {
                    @Suppress("DEPRECATION")
                    WifiManager.WIFI_MODE_FULL_HIGH_PERF
                }
                wifiLock = wifiMgr?.createWifiLock(lockMode, "NotulaAI:MomProcessingWifi")?.apply {
                    setReferenceCounted(false)
                    acquire()
                }
            }
        } catch (e: RuntimeException) {
            Log.w("MomProcessingService", "Could not acquire Wi-Fi lock", e)
        }
    }

    private fun releaseLocks() {
        try {
            wakeLock?.let { if (it.isHeld) it.release() }
        } catch (_: Throwable) {
        }
        wakeLock = null

        try {
            wifiLock?.let { if (it.isHeld) it.release() }
        } catch (_: Throwable) {
        }
        wifiLock = null
    }

    override fun onTimeout(startId: Int, fgsType: Int) {
        stopSelf()
    }

    override fun onDestroy() {
        isForegroundActive = false
        releaseLocks()
        ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
        super.onDestroy()
    }
}
