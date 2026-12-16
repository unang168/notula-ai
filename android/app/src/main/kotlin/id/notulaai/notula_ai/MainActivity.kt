package id.notulaai.notula_ai

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.media.MediaMetadataRetriever
import android.media.MediaPlayer
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.ResultReceiver
import android.view.WindowManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val audioChannelName = "id.notulaai/audio"
    private val micPermissionCode = 4102

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var mediaPlayer: MediaPlayer? = null
    private var playingPath: String? = null
    private var currentPlaybackSpeed: Float = 1.0f

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "id.notulaai/mom_processing")
            .setMethodCallHandler { call, result ->
                val service = Intent(this, MomProcessingService::class.java)
                when (call.method) {
                    "start" -> {
                        val step = call.argument<String>("step")
                        service.action = MomProcessingService.ACTION_START
                        if (!step.isNullOrBlank()) {
                            service.putExtra(MomProcessingService.EXTRA_STEP, step)
                        }
                        service.putExtra(
                            MomProcessingService.EXTRA_STARTED,
                            object : ResultReceiver(Handler(Looper.getMainLooper())) {
                                override fun onReceiveResult(resultCode: Int, resultData: Bundle?) {
                                    result.success(resultCode == MomProcessingService.STARTED)
                                }
                            },
                        )
                        try {
                            ContextCompat.startForegroundService(this, service)
                        } catch (e: IllegalStateException) {
                            result.error("START_FAILED", e.message, null)
                        } catch (e: SecurityException) {
                            result.error("START_FAILED", e.message, null)
                        }
                    }
                    "updateStep" -> {
                        val step = call.argument<String>("step") ?: ""
                        if (step.isNotBlank()) {
                            service.action = MomProcessingService.ACTION_UPDATE_STEP
                            service.putExtra(MomProcessingService.EXTRA_STEP, step)
                            try {
                                startService(service)
                            } catch (_: Throwable) {
                            }
                        }
                        result.success(null)
                    }
                    "setScreenDim" -> {
                        val keepOn = call.argument<Boolean>("keepOn") ?: false
                        val dimmed = call.argument<Boolean>("dimmed") ?: false
                        applyScreenKeepAliveDim(keepOn = keepOn, dimmed = dimmed)
                        result.success(true)
                    }
                    "stop" -> {
                        applyScreenKeepAliveDim(keepOn = false, dimmed = false)
                        stopService(service)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, audioChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasMicPermission" -> {
                        val granted = ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.RECORD_AUDIO,
                        ) == PackageManager.PERMISSION_GRANTED
                        result.success(granted)
                    }

                    "requestMicPermission" -> {
                        val granted = ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.RECORD_AUDIO,
                        ) == PackageManager.PERMISSION_GRANTED
                        if (granted) {
                            result.success(true)
                            return@setMethodCallHandler
                        }
                        pendingPermissionResult?.success(false)
                        pendingPermissionResult = result
                        val perms = mutableListOf(Manifest.permission.RECORD_AUDIO)
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            if (ContextCompat.checkSelfPermission(
                                    this,
                                    Manifest.permission.POST_NOTIFICATIONS,
                                ) != PackageManager.PERMISSION_GRANTED
                            ) {
                                perms.add(Manifest.permission.POST_NOTIFICATIONS)
                            }
                        }
                        ActivityCompat.requestPermissions(
                            this,
                            perms.toTypedArray(),
                            micPermissionCode,
                        )
                    }

                    "startRecording" -> {
                        val path = call.argument<String>("path")
                        val title = call.argument<String>("title") ?: "NotulaAI — Merekam Rapat"
                        if (path.isNullOrEmpty()) {
                            result.error("INVALID_PATH", "Path file audio kosong.", null)
                            return@setMethodCallHandler
                        }
                        if (ContextCompat.checkSelfPermission(
                                this,
                                Manifest.permission.RECORD_AUDIO,
                            ) != PackageManager.PERMISSION_GRANTED
                        ) {
                            result.error("NO_PERMISSION", "Izin mikrofon belum diberikan.", null)
                            return@setMethodCallHandler
                        }
                        val intent = Intent(this, MeetingRecorderService::class.java).apply {
                            action = MeetingRecorderService.ACTION_START
                            putExtra(MeetingRecorderService.EXTRA_OUTPUT_PATH, path)
                            putExtra(MeetingRecorderService.EXTRA_TITLE, title)
                        }
                        ContextCompat.startForegroundService(this, intent)
                        result.success(true)
                    }

                    "pauseRecording" -> {
                        val intent = Intent(this, MeetingRecorderService::class.java).apply {
                            action = MeetingRecorderService.ACTION_PAUSE
                        }
                        startService(intent)
                        result.success(true)
                    }

                    "resumeRecording" -> {
                        val intent = Intent(this, MeetingRecorderService::class.java).apply {
                            action = MeetingRecorderService.ACTION_RESUME
                        }
                        startService(intent)
                        result.success(true)
                    }

                    "stopRecording" -> {
                        val summary = MeetingRecorderService.stopSync()
                        result.success(summary)
                    }

                    "getRecordingStatus" -> {
                        result.success(
                            mapOf(
                                "isRecording" to MeetingRecorderService.isRecording,
                                "isPaused" to MeetingRecorderService.isPaused,
                                "elapsedSec" to MeetingRecorderService.getElapsedSeconds(),
                                "amplitude" to MeetingRecorderService.getNormalizedAmplitude(),
                                "path" to MeetingRecorderService.currentOutputPath,
                                "title" to MeetingRecorderService.currentTitle,
                                "lastError" to MeetingRecorderService.lastError,
                            ),
                        )
                    }

                    "playAudio" -> {
                        val path = call.argument<String>("path")
                        val seekMs = call.argument<Int>("seekMs")
                        val speed = call.argument<Double>("speed")
                        if (path.isNullOrEmpty()) {
                            result.error("INVALID_PATH", "Path file audio kosong.", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val isNewTrack = playingPath != path || mediaPlayer == null
                            if (isNewTrack) {
                                stopPlaybackInternal()
                                val mp = MediaPlayer()
                                mp.setDataSource(path)
                                mp.prepare()
                                mediaPlayer = mp
                                playingPath = path
                            }
                            val mp = mediaPlayer!!
                            val duration = mp.duration.coerceAtLeast(0)
                            if (seekMs != null) {
                                seekMediaPlayer(mp, seekMs.coerceIn(0, duration))
                            } else if (!isNewTrack && duration > 0 && mp.currentPosition >= duration - 250) {
                                seekMediaPlayer(mp, 0)
                            }
                            if (speed != null) {
                                currentPlaybackSpeed = speed.toFloat().coerceIn(0.5f, 2.5f)
                            }
                            applyPlaybackSpeed(mp, currentPlaybackSpeed)
                            if (!mp.isPlaying) {
                                mp.start()
                            }
                            result.success(
                                mapOf(
                                    "durationMs" to duration,
                                    "positionMs" to mp.currentPosition.coerceAtLeast(0),
                                    "speed" to currentPlaybackSpeed.toDouble(),
                                ),
                            )
                        } catch (e: Throwable) {
                            stopPlaybackInternal()
                            result.error("PLAY_FAILED", e.message ?: "Gagal memutar audio.", null)
                        }
                    }

                    "pausePlayback" -> {
                        try {
                            if (mediaPlayer?.isPlaying == true) {
                                mediaPlayer?.pause()
                            }
                            result.success(true)
                        } catch (_: Throwable) {
                            result.success(false)
                        }
                    }

                    "seekPlayback" -> {
                        val positionMs = call.argument<Int>("positionMs") ?: 0
                        try {
                            val mp = mediaPlayer
                            if (mp != null) {
                                val duration = mp.duration.coerceAtLeast(0)
                                val clamped = positionMs.coerceIn(0, duration)
                                seekMediaPlayer(mp, clamped)
                                result.success(
                                    mapOf(
                                        "positionMs" to clamped,
                                        "durationMs" to duration,
                                    ),
                                )
                            } else {
                                result.success(null)
                            }
                        } catch (_: Throwable) {
                            result.success(null)
                        }
                    }

                    "setPlaybackSpeed" -> {
                        val speed = (call.argument<Double>("speed") ?: 1.0)
                            .toFloat()
                            .coerceIn(0.5f, 2.5f)
                        currentPlaybackSpeed = speed
                        try {
                            val mp = mediaPlayer
                            if (mp != null) {
                                applyPlaybackSpeed(mp, speed)
                            }
                            result.success(true)
                        } catch (_: Throwable) {
                            result.success(false)
                        }
                    }

                    "getAudioDurationMs" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrEmpty()) {
                            result.success(0)
                            return@setMethodCallHandler
                        }
                        val retriever = MediaMetadataRetriever()
                        try {
                            retriever.setDataSource(path)
                            val durStr = retriever.extractMetadata(
                                MediaMetadataRetriever.METADATA_KEY_DURATION,
                            )
                            result.success(durStr?.toIntOrNull() ?: 0)
                        } catch (_: Throwable) {
                            result.success(0)
                        } finally {
                            try {
                                retriever.release()
                            } catch (_: Throwable) {
                            }
                        }
                    }

                    "stopPlayback" -> {
                        stopPlaybackInternal()
                        result.success(true)
                    }

                    "getPlaybackStatus" -> {
                        val mp = mediaPlayer
                        result.success(
                            mapOf(
                                "isPlaying" to (mp?.isPlaying == true),
                                "path" to playingPath,
                                "positionMs" to (mp?.currentPosition ?: 0),
                                "durationMs" to (mp?.duration ?: 0),
                                "speed" to currentPlaybackSpeed.toDouble(),
                            ),
                        )
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun seekMediaPlayer(mp: MediaPlayer, positionMs: Int) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            mp.seekTo(positionMs.toLong(), MediaPlayer.SEEK_CLOSEST)
        } else {
            mp.seekTo(positionMs)
        }
    }

    private fun applyPlaybackSpeed(mp: MediaPlayer, speed: Float) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                val wasPlaying = mp.isPlaying
                val params = mp.playbackParams
                params.speed = speed
                mp.playbackParams = params
                if (!wasPlaying && mp.isPlaying) {
                    mp.pause()
                }
            } catch (_: Throwable) {
            }
        }
    }

    private fun stopPlaybackInternal() {
        val mp = mediaPlayer
        mediaPlayer = null
        playingPath = null
        if (mp != null) {
            try {
                if (mp.isPlaying) mp.stop()
            } catch (_: Throwable) {
            }
            try {
                mp.release()
            } catch (_: Throwable) {
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == micPermissionCode) {
            val micIndex = permissions.indexOf(Manifest.permission.RECORD_AUDIO)
            val granted = micIndex >= 0 &&
                micIndex < grantResults.size &&
                grantResults[micIndex] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    private fun applyScreenKeepAliveDim(keepOn: Boolean, dimmed: Boolean) {
        runOnUiThread {
            try {
                if (keepOn) {
                    window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                } else {
                    window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                }
                val attrs = window.attributes
                attrs.screenBrightness = if (keepOn && dimmed) {
                    0.08f
                } else {
                    WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
                }
                window.attributes = attrs
            } catch (_: Throwable) {
            }
        }
    }

    override fun onDestroy() {
        applyScreenKeepAliveDim(keepOn = false, dimmed = false)
        stopPlaybackInternal()
        super.onDestroy()
    }
}
