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
import android.media.AudioManager
import android.media.Ringtone
import android.media.RingtoneManager
import android.media.ToneGenerator
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.core.content.ContextCompat
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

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
 * Native Android AI Task Complete (APK Ready) & AI Question Smart Ring/Vibrate
 * Engine.
 *
 * - Silent / Vibrate phone mode -> drives explicit distinct hardware vibration
 *   waveforms (`apk_ready` celebratory triple wave vs `question` urgent SOS
 *   double-pulse) without unexpected audio ring unless DND/Alarm override is on.
 * - Normal phone mode (or Alarm override ON) -> plays distinct Notification /
 *   Ringtone audio + light haptic pulse and posts a public lockscreen
 *   notification in Android's Notification Drawer + BAD GYM's in-app log.
 */
object AiAlertEngine {
  const val ACTION_AI_ALERT = "com.badgym.bad_gym_member_intelligence.ACTION_AI_ALERT"
  const val ACTION_DISMISS_AI_ALERT = "com.badgym.bad_gym_member_intelligence.ACTION_DISMISS_AI_ALERT"
  const val EXTRA_OPEN_ALERTS = "open_ai_alerts"

  const val TYPE_APK_READY = "apk_ready"
  const val TYPE_QUESTION = "question"

  const val REPEAT_SMART = "smart"     // Repeat every 8s up to 60s or Dismiss
  const val REPEAT_SINGLE = "single"   // Single 6s ring/vibrate burst
  const val REPEAT_ONGOING = "ongoing" // Keep repeating + FLAG_INSISTENT until Dismiss

  private const val PREFS_NAME = "badgym_ai_alerts_prefs"
  private const val KEY_ENABLED = "alerts_enabled"
  private const val KEY_REPEAT_MODE = "repeat_mode"
  private const val KEY_OVERRIDE_DND_ALARM = "override_dnd_alarm"
  private const val HISTORY_FILE = "ai_alerts_history.json"

  private const val CHANNEL_APK_RING = "badgym_ai_apk_ready_ring_v2"
  private const val CHANNEL_QUESTION_RING = "badgym_ai_question_ring_v2"
  private const val CHANNEL_ALARM_OVERRIDE = "badgym_ai_alarm_override_v2"
  private const val CHANNEL_SILENT_VIBRATE = "badgym_ai_silent_vibrate_v2"

  private const val NOTIF_ID_APK_READY = 8801
  private const val NOTIF_ID_QUESTION = 8802

  private val mainHandler = Handler(Looper.getMainLooper())
  private var activeRingtone: Ringtone? = null
  private var activeToneGen: ToneGenerator? = null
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

    val apkSound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
    val apkAudioAttr = AudioAttributes.Builder()
      .setUsage(AudioAttributes.USAGE_NOTIFICATION)
      .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
      .build()
    val chApk = NotificationChannel(
      CHANNEL_APK_RING,
      "AI APK & Task Complete",
      NotificationManager.IMPORTANCE_HIGH,
    ).apply {
      description = "Rings when BAD GYM APK build, download, or AI task completes."
      enableLights(true)
      lightColor = Color.rgb(34, 197, 94)
      enableVibration(true)
      vibrationPattern = apkPattern
      lockscreenVisibility = Notification.VISIBILITY_PUBLIC
      setSound(apkSound, apkAudioAttr)
    }

    val questionSound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
      ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
      ?: apkSound
    val questionAudioAttr = AudioAttributes.Builder()
      .setUsage(AudioAttributes.USAGE_NOTIFICATION_RINGTONE)
      .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
      .build()
    val chQuestion = NotificationChannel(
      CHANNEL_QUESTION_RING,
      "AI Question / Waiting Input",
      NotificationManager.IMPORTANCE_HIGH,
    ).apply {
      description = "Urgent alert when AI stops to ask you a question."
      enableLights(true)
      lightColor = Color.rgb(245, 158, 11)
      enableVibration(true)
      vibrationPattern = questionPattern
      lockscreenVisibility = Notification.VISIBILITY_PUBLIC
      setSound(questionSound, questionAudioAttr)
    }

    val alarmSound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM) ?: questionSound
    val alarmAttr = AudioAttributes.Builder()
      .setUsage(AudioAttributes.USAGE_ALARM)
      .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
      .build()
    val chAlarm = NotificationChannel(
      CHANNEL_ALARM_OVERRIDE,
      "AI Emergency / DND Override",
      NotificationManager.IMPORTANCE_HIGH,
    ).apply {
      description = "Alarm-priority AI alerts when DND/Low-Vol override is turned on."
      enableLights(true)
      lightColor = Color.rgb(239, 68, 68)
      enableVibration(true)
      vibrationPattern = questionPattern
      lockscreenVisibility = Notification.VISIBILITY_PUBLIC
      setBypassDnd(true)
      setSound(alarmSound, alarmAttr)
    }

    val chSilent = NotificationChannel(
      CHANNEL_SILENT_VIBRATE,
      "AI Silent / Vibrate Alerts",
      NotificationManager.IMPORTANCE_HIGH,
    ).apply {
      description = "Silent banner + vibration only when phone ringer is on Silent/Vibrate."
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
      "ringerMode" to currentRingerModeLabel(context),
      "notificationPermission" to hasNotificationPermission(context),
    )
  }

  fun updateSettings(
    context: Context,
    alertsEnabled: Boolean? = null,
    repeatMode: String? = null,
    overrideDndAlarm: Boolean? = null,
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
    val repeatMode = repeatModeOverride
      ?: prefs.getString(KEY_REPEAT_MODE, REPEAT_SMART)
      ?: REPEAT_SMART
    val ringerMode = currentRingerModeLabel(context)
    val isSilent = ringerMode == "silent" || ringerMode == "vibrate"

    val finalTitle = title.ifBlank {
      if (normType == TYPE_QUESTION) {
        "AI Question · आपका जवाब चाहिए"
      } else {
        "APK & AI Task Ready · इंस्टॉल तैयार है"
      }
    }
    val finalBody = body.ifBlank {
      if (normType == TYPE_QUESTION) {
        "AI आपके इनपुट/सवाल पर रुका हुआ है — कृपया ऐप या चैट देखें।"
      } else {
        "नया BAD GYM APK डाउनलोड/इंस्टॉल होकर तैयार है।"
      }
    }

    appendHistory(context, normType, finalTitle, finalBody, ringerMode, overrideAlarm)
    if (!enabled || historyOnly) return

    // Clear any stale timer before scheduling this alert.
    stopSoundAndVibrationOnly()

    val useAudioRing = !isSilent || overrideAlarm
    postSystemNotification(
      context = context,
      type = normType,
      title = finalTitle,
      body = finalBody,
      isSilent = isSilent,
      overrideAlarm = overrideAlarm,
      insistent = repeatMode == REPEAT_ONGOING,
    )

    acquireShortWakeLock(context)
    playSinglePulse(context, normType, useAudioRing, overrideAlarm)

    if (repeatMode == REPEAT_SMART || repeatMode == REPEAT_ONGOING) {
      repeatStepCount = 0
      val maxPulses = if (repeatMode == REPEAT_ONGOING) 24 else 7 // ~60s vs ~3min
      val runner = object : Runnable {
        override fun run() {
          repeatStepCount++
          if (repeatStepCount >= maxPulses) {
            stopSoundAndVibrationOnly()
            return
          }
          playSinglePulse(context, normType, useAudioRing, overrideAlarm)
          mainHandler.postDelayed(this, 8000L)
        }
      }
      repeatRunnable = runner
      mainHandler.postDelayed(runner, 8000L)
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
      type == TYPE_QUESTION -> CHANNEL_QUESTION_RING
      else -> CHANNEL_APK_RING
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
        if (type == TYPE_QUESTION || overrideAlarm) Notification.CATEGORY_ALARM else Notification.CATEGORY_MESSAGE,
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
    useAudioRing: Boolean,
    overrideAlarm: Boolean,
  ) {
    vibratePattern(context, type, overrideAlarm)
    if (!useAudioRing) return

    try {
      activeRingtone?.stop()
    } catch (_: Exception) {
    }
    try {
      activeToneGen?.release()
    } catch (_: Exception) {
    }

    try {
      val uri = when {
        overrideAlarm -> RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
          ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
        type == TYPE_QUESTION -> RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
          ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        else -> RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
      }
      if (uri != null) {
        val rt = RingtoneManager.getRingtone(context, uri)
        if (rt != null) {
          val usage = when {
            overrideAlarm -> AudioAttributes.USAGE_ALARM
            type == TYPE_QUESTION -> AudioAttributes.USAGE_NOTIFICATION_RINGTONE
            else -> AudioAttributes.USAGE_NOTIFICATION
          }
          if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            rt.audioAttributes = AudioAttributes.Builder()
              .setUsage(usage)
              .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
              .build()
            rt.isLooping = false
          } else {
            @Suppress("DEPRECATION")
            rt.streamType = if (overrideAlarm) AudioManager.STREAM_ALARM else AudioManager.STREAM_NOTIFICATION
          }
          activeRingtone = rt
          rt.play()
          // Clip ringtone bursts to 3.2s so pulses remain distinct and polite.
          mainHandler.postDelayed({
            try {
              if (activeRingtone === rt) rt.stop()
            } catch (_: Exception) {
            }
          }, 3200L)
        }
      }
    } catch (_: Exception) {
    }

    // Dual-layer ToneGenerator signature so APK Ready vs Question sounds are immediately distinguishable.
    try {
      val stream = if (overrideAlarm) AudioManager.STREAM_ALARM else AudioManager.STREAM_NOTIFICATION
      val tg = ToneGenerator(stream, 92)
      activeToneGen = tg
      if (type == TYPE_QUESTION) {
        tg.startTone(ToneGenerator.TONE_PROP_BEEP2, 320)
        mainHandler.postDelayed({
          try {
            if (activeToneGen === tg) tg.startTone(ToneGenerator.TONE_PROP_BEEP2, 360)
          } catch (_: Exception) {
          }
        }, 500L)
      } else {
        tg.startTone(ToneGenerator.TONE_PROP_ACK, 420)
      }
      mainHandler.postDelayed({
        try {
          if (activeToneGen === tg) {
            tg.release()
            activeToneGen = null
          }
        } catch (_: Exception) {
        }
      }, 1500L)
    } catch (_: Exception) {
    }
  }

  private fun vibratePattern(context: Context, type: String, overrideAlarm: Boolean) {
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
          val usage = if (overrideAlarm) {
            VibrationAttributes.USAGE_ALARM
          } else {
            VibrationAttributes.USAGE_NOTIFICATION
          }
          vibrator.vibrate(effect, VibrationAttributes.Builder().setUsage(usage).build())
        } else {
          @Suppress("DEPRECATION")
          val attr = AudioAttributes.Builder()
            .setUsage(if (overrideAlarm) AudioAttributes.USAGE_ALARM else AudioAttributes.USAGE_NOTIFICATION)
            .build()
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
      activeRingtone?.stop()
    } catch (_: Exception) {
    }
    activeRingtone = null
    try {
      activeToneGen?.release()
    } catch (_: Exception) {
    }
    activeToneGen = null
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
