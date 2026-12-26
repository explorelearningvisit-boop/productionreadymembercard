package com.badgym.bad_gym_member_intelligence

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.drawable.Icon
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.speech.tts.TextToSpeech
import androidx.core.content.ContextCompat
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.Locale
import kotlin.math.PI
import kotlin.math.sin

/**
 * Manifest-registered receiver waking BAD GYM cleanly from Termux CLI,
 * notifications, or background events even when screen is OFF.
 */
class AiAlertReceiver : BroadcastReceiver() {
  override fun onReceive(context: Context, intent: Intent?) {
    when (intent?.action) {
      AiAlertEngine.ACTION_DISMISS_AI_ALERT -> {
        AiAlertEngine.dismissActiveAlerts(context.applicationContext)
      }
      AiAlertEngine.ACTION_AI_ALERT -> {
        val type = intent.getStringExtra("type") ?: AiAlertEngine.TYPE_APK_READY
        val title = intent.getStringExtra("title") ?: ""
        val body = intent.getStringExtra("body") ?: ""
        val repeatOverride = intent.getStringExtra("repeat")
        val skipAudio = intent.getBooleanExtra("history_only", false)
        AiAlertEngine.triggerAlert(
          context = context.applicationContext,
          type = type,
          title = title,
          body = body,
          repeatModeOverride = repeatOverride,
          historyOnly = skipAudio,
        )
      }
    }
  }
}

/**
 * Non-Call Musical Chime + Voice TTS + Vibration Engine for BAD GYM.
 *
 * - NEVER plays `RingtoneManager.TYPE_RINGTONE` (incoming phone call ringtone).
 * - Synthesizes clean crystal chimes via `AudioTrack` (`apk_ready` ascending
 *   C5->E5->G5 vs `question` urgent warning tone A5->F5->A5) + optional
 *   spoken Android `TextToSpeech` announcements.
 * - Silent / Vibrate phone mode -> silent audio + distinct `USAGE_ALARM`
 *   hardware vibration waveforms unless `override_dnd_alarm` is toggled on.
 */
object AiAlertEngine {
  const val ACTION_AI_ALERT = "com.badgym.bad_gym_member_intelligence.user.ACTION_AI_ALERT"
  const val ACTION_DISMISS_AI_ALERT = "com.badgym.bad_gym_member_intelligence.user.ACTION_DISMISS_AI_ALERT"
  const val EXTRA_OPEN_ALERTS = "open_ai_alerts"

  const val TYPE_APK_READY = "apk_ready"
  const val TYPE_QUESTION = "question"

  const val REPEAT_SMART = "smart"     // Repeat every 9s up to ~60s or Dismiss
  const val REPEAT_SINGLE = "single"   // Single burst
  const val REPEAT_ONGOING = "ongoing" // Keep repeating until Dismiss

  private const val PREFS_NAME = "badgym_ai_alerts_prefs"
  private const val KEY_ENABLED = "alerts_enabled"
  private const val KEY_REPEAT_MODE = "repeat_mode"
  private const val KEY_OVERRIDE_DND_ALARM = "override_dnd_alarm"
  private const val KEY_VOICE_TTS = "voice_tts_enabled"
  private const val HISTORY_FILE = "ai_alerts_history.json"

  private const val CHANNEL_APK_CHIME = "badgym_ai_apk_ready_chime_v4"
  private const val CHANNEL_QUESTION_WARN = "badgym_ai_question_warn_v4"
  private const val CHANNEL_ALARM_OVERRIDE = "badgym_ai_alarm_override_v4"
  private const val CHANNEL_SILENT_VIBRATE = "badgym_ai_silent_vibrate_v4"

  private const val NOTIF_ID_APK_READY = 8801
  private const val NOTIF_ID_QUESTION = 8802

  private val mainHandler = Handler(Looper.getMainLooper())
  private var activeAudioTrack: AudioTrack? = null
  private var tts: TextToSpeech? = null
  private var ttsReady: Boolean = false
  private var pendingSpeech: String? = null
  private var pendingSpeechAlarm: Boolean = false
  private var repeatRunnable: Runnable? = null
  private var wakeLock: PowerManager.WakeLock? = null
  private var repeatStepCount = 0

  @Volatile
  var onAlertsChangedListener: (() -> Unit)? = null

  private val apkPattern = longArrayOf(0L, 340L, 130L, 340L, 130L, 620L)
  private val questionPattern = longArrayOf(0L, 200L, 90L, 200L, 240L, 200L, 90L, 200L)

  fun ensureChannels(context: Context) {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
    val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return

    // Notification channels intentionally disable system default call/notification
    // sound so our custom non-call AudioTrack chimes + TTS voice stay clean.
    val chApk = NotificationChannel(
      CHANNEL_APK_CHIME,
      "AI APK & Task Complete",
      NotificationManager.IMPORTANCE_HIGH,
    ).apply {
      description = "Crystal chime & voice announcement when APK/Task completes."
      enableLights(true)
      lightColor = Color.rgb(34, 197, 94)
      enableVibration(true)
      vibrationPattern = apkPattern
      lockscreenVisibility = Notification.VISIBILITY_PUBLIC
      setSound(null, null)
    }

    val chQuestion = NotificationChannel(
      CHANNEL_QUESTION_WARN,
      "AI Question / Warning Alert",
      NotificationManager.IMPORTANCE_HIGH,
    ).apply {
      description = "Distinct warning chime & voice alert when AI needs your answer."
      enableLights(true)
      lightColor = Color.rgb(245, 158, 11)
      enableVibration(true)
      vibrationPattern = questionPattern
      lockscreenVisibility = Notification.VISIBILITY_PUBLIC
      setSound(null, null)
    }

    val chAlarm = NotificationChannel(
      CHANNEL_ALARM_OVERRIDE,
      "AI Emergency / DND Override",
      NotificationManager.IMPORTANCE_HIGH,
    ).apply {
      description = "Alarm-priority chime & voice when DND/Low-Vol override is active."
      enableLights(true)
      lightColor = Color.rgb(239, 68, 68)
      enableVibration(true)
      vibrationPattern = questionPattern
      lockscreenVisibility = Notification.VISIBILITY_PUBLIC
      setBypassDnd(true)
      setSound(null, null)
    }

    val chSilent = NotificationChannel(
      CHANNEL_SILENT_VIBRATE,
      "AI Silent / Vibrate Alerts",
      NotificationManager.IMPORTANCE_HIGH,
    ).apply {
      description = "Silent banner + vibration only when ringer is on Silent/Vibrate."
      enableLights(true)
      lightColor = Color.rgb(168, 85, 247)
      enableVibration(true)
      vibrationPattern = apkPattern
      lockscreenVisibility = Notification.VISIBILITY_PUBLIC
      setSound(null, null)
    }

    nm.createNotificationChannels(listOf(chApk, chQuestion, chAlarm, chSilent))
  }

  fun hasNotificationPermission(context: Context): Boolean {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
    return ContextCompat.checkSelfPermission(
      context,
      Manifest.permission.POST_NOTIFICATIONS,
    ) == PackageManager.PERMISSION_GRANTED
  }

  fun currentRingerModeLabel(context: Context): String {
    val am = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
    return when (am?.ringerMode) {
      AudioManager.RINGER_MODE_SILENT -> "silent"
      AudioManager.RINGER_MODE_VIBRATE -> "vibrate"
      else -> "normal"
    }
  }

  fun getSettings(context: Context): Map<String, Any> {
    val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    return mapOf(
      "alertsEnabled" to prefs.getBoolean(KEY_ENABLED, true),
      "repeatMode" to (prefs.getString(KEY_REPEAT_MODE, REPEAT_SMART) ?: REPEAT_SMART),
      "overrideDndAlarm" to prefs.getBoolean(KEY_OVERRIDE_DND_ALARM, false),
      "voiceTtsEnabled" to prefs.getBoolean(KEY_VOICE_TTS, true),
      "ringerMode" to currentRingerModeLabel(context),
      "notificationPermission" to hasNotificationPermission(context),
    )
  }

  fun updateSettings(
    context: Context,
    alertsEnabled: Boolean? = null,
    repeatMode: String? = null,
    overrideDndAlarm: Boolean? = null,
    voiceTtsEnabled: Boolean? = null,
  ): Map<String, Any> {
    val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    prefs.edit().apply {
      if (alertsEnabled != null) putBoolean(KEY_ENABLED, alertsEnabled)
      if (repeatMode != null &&
        (repeatMode == REPEAT_SMART || repeatMode == REPEAT_SINGLE || repeatMode == REPEAT_ONGOING)
      ) {
        putString(KEY_REPEAT_MODE, repeatMode)
      }
      if (overrideDndAlarm != null) putBoolean(KEY_OVERRIDE_DND_ALARM, overrideDndAlarm)
      if (voiceTtsEnabled != null) putBoolean(KEY_VOICE_TTS, voiceTtsEnabled)
    }.apply()
    return getSettings(context)
  }

  fun loadHistory(context: Context): List<Map<String, Any>> {
    val file = File(context.filesDir, HISTORY_FILE)
    if (!file.exists()) return emptyList()
    return try {
      val arr = JSONArray(file.readText())
      val out = ArrayList<Map<String, Any>>(arr.length())
      for (i in 0 until arr.length()) {
        val o = arr.optJSONObject(i) ?: continue
        out.add(
          mapOf(
            "id" to o.optString("id"),
            "type" to o.optString("type", TYPE_APK_READY),
            "title" to o.optString("title"),
            "body" to o.optString("body"),
            "timestampMs" to o.optLong("timestampMs"),
            "ringerMode" to o.optString("ringerMode", "normal"),
            "read" to o.optBoolean("read", false),
            "overrideUsed" to o.optBoolean("overrideUsed", false),
          ),
        )
      }
      out
    } catch (_: Exception) {
      emptyList()
    }
  }

  fun markAllRead(context: Context) {
    val file = File(context.filesDir, HISTORY_FILE)
    if (!file.exists()) return
    try {
      val arr = JSONArray(file.readText())
      for (i in 0 until arr.length()) {
        arr.optJSONObject(i)?.put("read", true)
      }
      file.writeText(arr.toString())
      onAlertsChangedListener?.invoke()
    } catch (_: Exception) {
    }
  }

  fun clearHistory(context: Context) {
    try {
      File(context.filesDir, HISTORY_FILE).delete()
      onAlertsChangedListener?.invoke()
    } catch (_: Exception) {
    }
  }

  private fun appendHistory(
    context: Context,
    type: String,
    title: String,
    body: String,
    ringerMode: String,
    overrideUsed: Boolean,
  ) {
    try {
      val file = File(context.filesDir, HISTORY_FILE)
      val existing = if (file.exists()) JSONArray(file.readText()) else JSONArray()
      val next = JSONArray()
      val entry = JSONObject().apply {
        put("id", "alert_${System.currentTimeMillis()}")
        put("type", type)
        put("title", title)
        put("body", body)
        put("timestampMs", System.currentTimeMillis())
        put("ringerMode", ringerMode)
        put("read", false)
        put("overrideUsed", overrideUsed)
      }
      next.put(entry)
      val limit = minOf(existing.length(), 39)
      for (i in 0 until limit) {
        existing.optJSONObject(i)?.let { next.put(it) }
      }
      file.writeText(next.toString())
      onAlertsChangedListener?.invoke()
    } catch (_: Exception) {
    }
  }

  fun triggerAlert(
    context: Context,
    type: String,
    title: String = "",
    body: String = "",
    repeatModeOverride: String? = null,
    historyOnly: Boolean = false,
  ) {
    ensureChannels(context)
    val normType = if (type == TYPE_QUESTION) TYPE_QUESTION else TYPE_APK_READY
    val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    val enabled = prefs.getBoolean(KEY_ENABLED, true)
    val overrideAlarm = prefs.getBoolean(KEY_OVERRIDE_DND_ALARM, false)
    val voiceTtsEnabled = prefs.getBoolean(KEY_VOICE_TTS, true)
    val repeatMode = repeatModeOverride
      ?: prefs.getString(KEY_REPEAT_MODE, REPEAT_SMART)
      ?: REPEAT_SMART
    val ringerMode = currentRingerModeLabel(context)
    val isSilent = ringerMode == "silent" || ringerMode == "vibrate"

    val finalTitle = title.ifBlank {
      if (normType == TYPE_QUESTION) {
        "AI Question · आपका जवाब चाहिए"
      } else {
        "BAD GYM APK Ready · इंस्टॉल तैयार है"
      }
    }
    val finalBody = body.ifBlank {
      if (normType == TYPE_QUESTION) {
        "AI आपके जवाब पर रुका हुआ है — कृपया ऐप या चैट खोलें।"
      } else {
        "नया BAD GYM APK बनकर और इंस्टॉल के लिए तैयार है।"
      }
    }

    appendHistory(context, normType, finalTitle, finalBody, ringerMode, overrideAlarm)
    if (!enabled || historyOnly) return

    stopSoundAndVibrationOnly()

    val useAudio = !isSilent || overrideAlarm
    postSystemNotification(
      context = context,
      type = normType,
      title = finalTitle,
      body = finalBody,
      isSilent = isSilent,
      overrideAlarm = overrideAlarm,
      insistent = false,
    )

    acquireShortWakeLock(context)
    playSinglePulse(context, normType, useAudio, overrideAlarm, voiceTtsEnabled)

    if (repeatMode == REPEAT_SMART || repeatMode == REPEAT_ONGOING) {
      repeatStepCount = 0
      val maxPulses = if (repeatMode == REPEAT_ONGOING) 20 else 6 // ~60s vs ~3min
      val runner = object : Runnable {
        override fun run() {
          repeatStepCount++
          if (repeatStepCount >= maxPulses) {
            stopSoundAndVibrationOnly()
            return
          }
          playSinglePulse(
            context = context,
            type = normType,
            useAudio = useAudio,
            overrideAlarm = overrideAlarm,
            speakVoice = voiceTtsEnabled && (repeatStepCount % 2 == 0),
          )
          mainHandler.postDelayed(this, 9000L)
        }
      }
      repeatRunnable = runner
      mainHandler.postDelayed(runner, 9000L)
    }
  }

  private fun postSystemNotification(
    context: Context,
    type: String,
    title: String,
    body: String,
    isSilent: Boolean,
    overrideAlarm: Boolean,
    insistent: Boolean,
  ) {
    if (!hasNotificationPermission(context)) return
    val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return

    val channelId = when {
      overrideAlarm -> CHANNEL_ALARM_OVERRIDE
      isSilent -> CHANNEL_SILENT_VIBRATE
      type == TYPE_QUESTION -> CHANNEL_QUESTION_WARN
      else -> CHANNEL_APK_CHIME
    }

    val openIntent = Intent(context, MainActivity::class.java).apply {
      flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
      putExtra(EXTRA_OPEN_ALERTS, true)
      putExtra("alert_type", type)
    }
    val piFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
      PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
    } else {
      PendingIntent.FLAG_UPDATE_CURRENT
    }
    val openPending = PendingIntent.getActivity(context, 4401, openIntent, piFlags)

    val dismissIntent = Intent(context, AiAlertReceiver::class.java).apply {
      action = ACTION_DISMISS_AI_ALERT
    }
    val dismissPending = PendingIntent.getBroadcast(context, 4402, dismissIntent, piFlags)

    val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      Notification.Builder(context, channelId)
    } else {
      @Suppress("DEPRECATION")
      Notification.Builder(context)
    }

    builder
      .setSmallIcon(R.mipmap.ic_launcher)
      .setContentTitle(title)
      .setContentText(body)
      .setStyle(Notification.BigTextStyle().bigText(body))
      .setAutoCancel(true)
      .setContentIntent(openPending)
      .setDeleteIntent(dismissPending)
      .setVisibility(Notification.VISIBILITY_PUBLIC)
      .setCategory(
        if (type == TYPE_QUESTION || overrideAlarm) Notification.CATEGORY_ALARM else Notification.CATEGORY_STATUS,
      )
      .setColor(
        if (type == TYPE_QUESTION) Color.rgb(245, 158, 11) else Color.rgb(34, 197, 94),
      )

    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
      @Suppress("DEPRECATION")
      builder.setPriority(Notification.PRIORITY_MAX)
    }

    val stopAction = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
      Notification.Action.Builder(
        Icon.createWithResource(context, android.R.drawable.ic_menu_close_clear_cancel),
        "Stop / Dismiss",
        dismissPending,
      ).build()
    } else {
      @Suppress("DEPRECATION")
      Notification.Action.Builder(
        android.R.drawable.ic_menu_close_clear_cancel,
        "Stop / Dismiss",
        dismissPending,
      ).build()
    }
    builder.addAction(stopAction)

    val notif = builder.build()
    if (insistent) {
      notif.flags = notif.flags or Notification.FLAG_INSISTENT
    }

    val notifId = if (type == TYPE_QUESTION) NOTIF_ID_QUESTION else NOTIF_ID_APK_READY
    nm.notify(notifId, notif)
  }

  private fun playSinglePulse(
    context: Context,
    type: String,
    useAudio: Boolean,
    overrideAlarm: Boolean,
    speakVoice: Boolean,
  ) {
    vibratePattern(context, type)
    if (!useAudio) return

    playSynthesizedChime(type, overrideAlarm)

    if (speakVoice) {
      val phrase = if (type == TYPE_QUESTION) {
        "Attention. AI question is waiting for your reply."
      } else {
        "Bad Gym update ready."
      }
      mainHandler.postDelayed({
        speakAnnouncement(context, phrase, overrideAlarm)
      }, 720L)
    }
  }

  /**
   * Generates clean non-call PCM chimes in memory (zero dependency on system
   * phone call ringtones).
   */
  private fun playSynthesizedChime(type: String, overrideAlarm: Boolean) {
    try {
      activeAudioTrack?.stop()
      activeAudioTrack?.release()
    } catch (_: Exception) {
    }
    activeAudioTrack = null

    Thread {
      try {
        val sampleRate = 22050
        // Notes: [freqHz, durationMs]
        val notes = if (type == TYPE_QUESTION) {
          // Urgent warning two-tone triad (NOT a telephone ring)
          arrayOf(
            doubleArrayOf(880.0, 140.0),
            doubleArrayOf(0.0, 65.0),
            doubleArrayOf(622.25, 160.0),
            doubleArrayOf(0.0, 70.0),
            doubleArrayOf(880.0, 210.0),
          )
        } else {
          // Pleasant crystal chime (C5 -> E5 -> G5 -> C6)
          arrayOf(
            doubleArrayOf(523.25, 130.0),
            doubleArrayOf(659.25, 130.0),
            doubleArrayOf(783.99, 150.0),
            doubleArrayOf(1046.50, 240.0),
          )
        }

        val totalSamples = notes.sumOf { ((it[1] / 1000.0) * sampleRate).toInt() }
        val pcm = ShortArray(totalSamples)
        var cursor = 0
        for (note in notes) {
          val freq = note[0]
          val len = ((note[1] / 1000.0) * sampleRate).toInt()
          for (i in 0 until len) {
            val idx = cursor + i
            if (idx >= pcm.size) break
            if (freq <= 0.0) {
              pcm[idx] = 0
            } else {
              val t = i.toDouble() / sampleRate
              val envAttack = minOf(1.0, i / 180.0)
              val envDecay = minOf(1.0, (len - i) / 420.0)
              val env = envAttack * envDecay
              // Warm fundamental + gentle 2nd harmonic shimmer
              val wave = 0.78 * sin(2.0 * PI * freq * t) + 0.22 * sin(2.0 * PI * (freq * 2.0) * t)
              pcm[idx] = (wave * env * 14500.0).toInt().coerceIn(-32767, 32767).toShort()
            }
          }
          cursor += len
        }

        val byteSize = pcm.size * 2
        val usage = if (overrideAlarm) AudioAttributes.USAGE_ALARM else AudioAttributes.USAGE_NOTIFICATION
        val track = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
          AudioTrack.Builder()
            .setAudioAttributes(
              AudioAttributes.Builder()
                .setUsage(usage)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build(),
            )
            .setAudioFormat(
              AudioFormat.Builder()
                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                .setSampleRate(sampleRate)
                .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                .build(),
            )
            .setTransferMode(AudioTrack.MODE_STATIC)
            .setBufferSizeInBytes(byteSize)
            .build()
        } else {
          @Suppress("DEPRECATION")
          AudioTrack(
            if (overrideAlarm) AudioManager.STREAM_ALARM else AudioManager.STREAM_NOTIFICATION,
            sampleRate,
            AudioFormat.CHANNEL_OUT_MONO,
            AudioFormat.ENCODING_PCM_16BIT,
            byteSize,
            AudioTrack.MODE_STATIC,
          )
        }
        track.write(pcm, 0, pcm.size)
        activeAudioTrack = track
        track.play()
        mainHandler.postDelayed({
          try {
            if (activeAudioTrack === track) {
              track.stop()
              track.release()
              activeAudioTrack = null
            }
          } catch (_: Exception) {
          }
        }, 1200L)
      } catch (_: Exception) {
      }
    }.start()
  }

  private fun speakAnnouncement(context: Context, text: String, overrideAlarm: Boolean) {
    try {
      if (tts == null) {
        pendingSpeech = text
        pendingSpeechAlarm = overrideAlarm
        tts = TextToSpeech(context.applicationContext) { status ->
          if (status == TextToSpeech.SUCCESS) {
            ttsReady = true
            tts?.language = Locale.US
            val queued = pendingSpeech
            pendingSpeech = null
            if (!queued.isNullOrBlank()) {
              deliverSpeech(queued, pendingSpeechAlarm)
            }
          }
        }
      } else if (ttsReady) {
        deliverSpeech(text, overrideAlarm)
      } else {
        pendingSpeech = text
        pendingSpeechAlarm = overrideAlarm
      }
    } catch (_: Exception) {
    }
  }

  private fun deliverSpeech(text: String, overrideAlarm: Boolean) {
    try {
      val params = Bundle().apply {
        putInt(
          TextToSpeech.Engine.KEY_PARAM_STREAM,
          if (overrideAlarm) AudioManager.STREAM_ALARM else AudioManager.STREAM_NOTIFICATION,
        )
      }
      tts?.speak(text, TextToSpeech.QUEUE_FLUSH, params, "badgym_tts_${System.currentTimeMillis()}")
    } catch (_: Exception) {
    }
  }

  private fun vibratePattern(context: Context, type: String) {
    try {
      val vibrator: Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        val vm = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
        vm?.defaultVibrator
      } else {
        @Suppress("DEPRECATION")
        context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
      }
      if (vibrator == null || !vibrator.hasVibrator()) return
      val pattern = if (type == TYPE_QUESTION) questionPattern else apkPattern
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        val effect = VibrationEffect.createWaveform(pattern, -1)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
          vibrator.vibrate(
            effect,
            VibrationAttributes.Builder().setUsage(VibrationAttributes.USAGE_ALARM).build(),
          )
        } else {
          @Suppress("DEPRECATION")
          val attr = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).build()
          @Suppress("DEPRECATION")
          vibrator.vibrate(effect, attr)
        }
      } else {
        @Suppress("DEPRECATION")
        vibrator.vibrate(pattern, -1)
      }
    } catch (_: Exception) {
    }
  }

  private fun acquireShortWakeLock(context: Context) {
    try {
      val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
      if (wakeLock == null) {
        wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "badgym:AiAlertWakeLock").apply {
          setReferenceCounted(false)
        }
      }
      wakeLock?.acquire(65_000L)
    } catch (_: Exception) {
    }
  }

  fun stopSoundAndVibrationOnly() {
    repeatRunnable?.let { mainHandler.removeCallbacks(it) }
    repeatRunnable = null
    try {
      activeAudioTrack?.stop()
      activeAudioTrack?.release()
    } catch (_: Exception) {
    }
    activeAudioTrack = null
    try {
      pendingSpeech = null
      tts?.stop()
    } catch (_: Exception) {
    }
    try {
      if (wakeLock?.isHeld == true) wakeLock?.release()
    } catch (_: Exception) {
    }
  }

  fun dismissActiveAlerts(context: Context) {
    stopSoundAndVibrationOnly()
    try {
      val vibrator: Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        val vm = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
        vm?.defaultVibrator
      } else {
        @Suppress("DEPRECATION")
        context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
      }
      vibrator?.cancel()
    } catch (_: Exception) {
    }
    try {
      val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
      nm?.cancel(NOTIF_ID_APK_READY)
      nm?.cancel(NOTIF_ID_QUESTION)
    } catch (_: Exception) {
    }
  }
}
