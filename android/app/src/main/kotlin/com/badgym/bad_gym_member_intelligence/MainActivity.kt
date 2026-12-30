package com.badgym.bad_gym_member_intelligence

import android.Manifest
import android.app.Activity
import android.content.BroadcastReceiver
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.util.Size
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.segmentation.subject.SubjectSegmentation
import com.google.mlkit.vision.segmentation.subject.SubjectSegmenterOptions
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.zip.ZipEntry
import java.util.zip.ZipInputStream
import java.util.zip.ZipOutputStream

class MainActivity : FlutterActivity() {
  private val channelName = "bad_gym/asset_picker"
  private val pickImageReq = 9412
  private val galleryPermReq = 9413
  private val importZipReq = 9414
  private val notifPermReq = 9415
  private val startupPermReq = 9416
  private val voiceReq = 9417
  private var pendingResult: MethodChannel.Result? = null
  private var pendingPermResult: MethodChannel.Result? = null
  private var pendingNotifPermResult: MethodChannel.Result? = null
  private var pendingStartupPermResult: MethodChannel.Result? = null
  private var pendingVoiceResult: MethodChannel.Result? = null
  private var speechRecognizer: SpeechRecognizer? = null
  private var voiceSessionToken: Int = 0
  private var voiceActive: Boolean = false
  private var voiceManualStop: Boolean = false
  private var voiceAccumulated: StringBuilder = StringBuilder()
  private var voiceCurrentPartial: String = ""
  private var lastVoiceRmsMs: Long = 0L
  private var voiceSilenceRetries: Int = 0
  private var voiceChunkRestarts: Int = 0
  private var voiceStartedMs: Long = 0L
  private var pendingFolder: String = ""
  private var assetChannel: MethodChannel? = null
  private var liveSyncChannel: MethodChannel? = null
  private var pendingOpenAlertsDrawer: Boolean = false
  private val actionLiveSync = "com.badgym.LIVE_DESIGN_SYNC"
  private var liveSyncReceiver: BroadcastReceiver? = null
  @Volatile private var lastLiveSyncBroadcastMs: Long = 0L
  private val liveSyncHandler = Handler(Looper.getMainLooper())
  private var pendingLiveSyncJson: String? = null
  private val pendingLiveSyncRunnable = Runnable {
    val latest = pendingLiveSyncJson ?: return@Runnable
    pendingLiveSyncJson = null
    val now = System.currentTimeMillis()
    lastLiveSyncBroadcastMs = now
    publishLiveSyncSpec(latest, now)
  }

  override fun onNewIntent(intent: Intent) {
    super.onNewIntent(intent)
    setIntent(intent)
    if (intent.getBooleanExtra(AiAlertEngine.EXTRA_OPEN_ALERTS, false)) {
      AiAlertEngine.stopSoundAndVibrationOnly()
      pendingOpenAlertsDrawer = true
      assetChannel?.invokeMethod("openAiNotificationsDrawer", null)
    }
  }

  override fun onResume() {
    super.onResume()
    if (packageName.endsWith(".user")) {
      checkAndApplyLiveSyncIfNewer()
    }
  }

  override fun onDestroy() {
    AiAlertEngine.onAlertsChangedListener = null
    liveSyncReceiver?.let {
      runCatching { unregisterReceiver(it) }
    }
    liveSyncReceiver = null
    try {
      speechRecognizer?.destroy()
    } catch (_: Exception) {
    }
    speechRecognizer = null
    super.onDestroy()
  }

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    AiAlertEngine.ensureChannels(applicationContext)
    if (intent?.getBooleanExtra(AiAlertEngine.EXTRA_OPEN_ALERTS, false) == true) {
      AiAlertEngine.stopSoundAndVibrationOnly()
      pendingOpenAlertsDrawer = true
    }
    val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
    assetChannel = channel
    flutterEngine.platformViewsController.registry.registerViewFactory(
      "bad_gym/companion_webview",
      CompanionWebViewFactory(flutterEngine.dartExecutor.binaryMessenger, channel),
    )
    val syncChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bad_gym/live_sync")
    liveSyncChannel = syncChannel
    syncChannel.setMethodCallHandler { call, result ->
      when (call.method) {
        "publishLiveSync" -> {
          val json = call.argument<String>("json")
            ?: runCatching { File(filesDir, "debug_studio_overrides.json").readText() }.getOrNull()
            ?: "{}"
          val ts = System.currentTimeMillis()
          lastLiveSyncBroadcastMs = ts
          publishLiveSyncSpec(json, ts)
          result.success(true)
        }
        "checkLiveSync" -> {
          result.success(checkAndApplyLiveSyncIfNewer())
        }
        else -> result.notImplemented()
      }
    }
    registerLiveSyncReceiver()
    val mlKitChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bad_gym/mlkit_segment")
    mlKitChannel.setMethodCallHandler { call, result ->
      when (call.method) {
        "isAvailable" -> result.success(true)
        "segmentForeground" -> {
          val bytes = call.argument<ByteArray>("bytes")
          if (bytes == null || bytes.isEmpty()) {
            result.error("INVALID_ARGS", "Missing image bytes", null)
            return@setMethodCallHandler
          }
          runMlKitForeground(bytes, result)
        }
        "segmentMultipleSubjects" -> {
          val bytes = call.argument<ByteArray>("bytes")
          if (bytes == null || bytes.isEmpty()) {
            result.error("INVALID_ARGS", "Missing image bytes", null)
            return@setMethodCallHandler
          }
          runMlKitMultiSubjects(bytes, result)
        }
        "encodeImage" -> {
          val bytes = call.argument<ByteArray>("bytes")
          val format = call.argument<String>("format") ?: "png"
          val quality = (call.argument<Int>("quality") ?: 90).coerceIn(40, 100)
          if (bytes == null || bytes.isEmpty()) {
            result.error("INVALID_ARGS", "Missing image bytes", null)
            return@setMethodCallHandler
          }
          runEncodeImage(bytes, format, quality, result)
        }
        "saveRenderedExport" -> {
          val bytes = call.argument<ByteArray>("bytes")
          val format = call.argument<String>("format") ?: "png"
          val quality = (call.argument<Int>("quality") ?: 92).coerceIn(40, 100)
          if (bytes == null || bytes.isEmpty()) {
            result.error("INVALID_ARGS", "Missing image bytes", null)
            return@setMethodCallHandler
          }
          Thread {
            try {
              val encodedBytes = if (format.equals("png", ignoreCase = true)) {
                bytes
              } else {
                val bmp = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
                  ?: throw IllegalArgumentException("Decode failed")
                val fmt = when (format.lowercase()) {
                  "jpg", "jpeg" -> Bitmap.CompressFormat.JPEG
                  "webp" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    Bitmap.CompressFormat.WEBP_LOSSY
                  } else {
                    @Suppress("DEPRECATION")
                    Bitmap.CompressFormat.WEBP
                  }
                  else -> Bitmap.CompressFormat.PNG
                }
                val bos = ByteArrayOutputStream()
                if (fmt == Bitmap.CompressFormat.JPEG) {
                  val rgb = Bitmap.createBitmap(bmp.width, bmp.height, Bitmap.Config.ARGB_8888)
                  android.graphics.Canvas(rgb).apply {
                    drawColor(android.graphics.Color.WHITE)
                    drawBitmap(bmp, 0f, 0f, null)
                  }
                  rgb.compress(fmt, quality, bos)
                  rgb.recycle()
                } else {
                  bmp.compress(fmt, quality, bos)
                }
                bmp.recycle()
                bos.toByteArray()
              }
              val ext = format.lowercase().let { if (it == "jpeg") "jpg" else it }
              val mime = when (ext) {
                "jpg" -> "image/jpeg"
                "webp" -> "image/webp"
                else -> "image/png"
              }
              val path = CanvasMediaExporter.saveToInboxAndGallery(
                this@MainActivity,
                encodedBytes,
                "badgym_design_${System.currentTimeMillis()}.$ext",
                mime,
                addToPicturesGallery = true,
              )
              runOnUiThread {
                result.success(mapOf("path" to path, "bytesLen" to encodedBytes.size))
              }
            } catch (e: Exception) {
              runOnUiThread { result.error("EXPORT_ERR", e.localizedMessage ?: "Export failed", null) }
            }
          }.start()
        }
        "encodeAnimatedGif" -> {
          val rawFrames = call.argument<List<ByteArray>>("frames") ?: emptyList()
          val delayMs = (call.argument<Int>("delayMs") ?: 100).coerceIn(30, 1000)
          Thread {
            try {
              val (path, size) = CanvasMediaExporter.encodeAnimatedGif(this@MainActivity, rawFrames, delayMs)
              runOnUiThread { result.success(mapOf("path" to path, "bytesLen" to size)) }
            } catch (e: Exception) {
              runOnUiThread { result.error("GIF_ERR", e.localizedMessage ?: "GIF failed", null) }
            }
          }.start()
        }
        "encodeFramesToMp4" -> {
          val rawFrames = call.argument<List<ByteArray>>("frames") ?: emptyList()
          val fps = (call.argument<Int>("fps") ?: 15).coerceIn(5, 30)
          Thread {
            try {
              val (path, size) = CanvasMediaExporter.encodeFramesToMp4(this@MainActivity, rawFrames, fps)
              runOnUiThread { result.success(mapOf("path" to path, "bytesLen" to size)) }
            } catch (e: Exception) {
              runOnUiThread { result.error("MP4_ERR", e.localizedMessage ?: "MP4 failed", null) }
            }
          }.start()
        }
        "trimVisibleRegion" -> {
          val filePath = call.argument<String>("filePath")
          val bytes = call.argument<ByteArray>("bytes")
          val cropLeft = (call.argument<Double>("cropLeft") ?: 0.0).coerceIn(0.0, 0.98)
          val cropTop = (call.argument<Double>("cropTop") ?: 0.0).coerceIn(0.0, 0.98)
          val cropWidth = (call.argument<Double>("cropWidth") ?: 1.0).coerceIn(0.02, 1.0)
          val cropHeight = (call.argument<Double>("cropHeight") ?: 1.0).coerceIn(0.02, 1.0)
          val maxDim = (call.argument<Int>("maxDim") ?: 720).coerceIn(120, 2048)
          runTrimVisibleRegion(filePath, bytes, cropLeft, cropTop, cropWidth, cropHeight, maxDim, result)
        }
        else -> result.notImplemented()
      }
    }
    AiAlertEngine.onAlertsChangedListener = {
      runOnUiThread {
        assetChannel?.invokeMethod("onAiAlertsUpdated", null)
      }
    }
    channel.setMethodCallHandler { call, result ->
        when (call.method) {
          "checkGalleryPermission" -> {
            result.success(hasGalleryPermission())
          }
          "requestGalleryPermission" -> {
            if (hasGalleryPermission()) {
              result.success(true)
              return@setMethodCallHandler
            }
            if (pendingPermResult != null) {
              result.success(false)
              return@setMethodCallHandler
            }
            pendingPermResult = result
            val perm = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
              Manifest.permission.READ_MEDIA_IMAGES
            } else {
              Manifest.permission.READ_EXTERNAL_STORAGE
            }
            ActivityCompat.requestPermissions(this, arrayOf(perm), galleryPermReq)
          }
          "listGalleryAlbums" -> {
            Thread {
              val albums = queryGalleryAlbums()
              runOnUiThread { result.success(albums) }
            }.start()
          }
          "listGalleryImages" -> {
            val albumId = call.argument<String>("albumId")
            val limit = (call.argument<Int>("limit") ?: 120).coerceIn(10, 400)
            val offset = (call.argument<Int>("offset") ?: 0).coerceAtLeast(0)
            Thread {
              val items = queryGalleryImages(albumId, limit, offset)
              runOnUiThread { result.success(items) }
            }.start()
          }
          "getGalleryThumbnail" -> {
            val id = call.argument<String>("id")
            val size = (call.argument<Int>("size") ?: 220).coerceIn(64, 512)
            if (id.isNullOrBlank()) {
              result.success(null)
              return@setMethodCallHandler
            }
            Thread {
              val thumbBytes = loadGalleryThumbnailBytes(id, size)
              runOnUiThread { result.success(thumbBytes) }
            }.start()
          }
          "importGalleryImages" -> {
            val ids = call.argument<List<String>>("ids") ?: emptyList()
            val folder = sanitizeFolder(call.argument<String>("folder") ?: "gallery")
            Thread {
              val imported = importGalleryIdsToVault(ids, folder)
              runOnUiThread { result.success(imported) }
            }.start()
          }
          "pickImage" -> {
            if (pendingResult != null) {
              result.error("BUSY", "Picker already active", null)
              return@setMethodCallHandler
            }
            pendingResult = result
            pendingFolder = sanitizeFolder(call.argument<String>("folder") ?: "")
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
              addCategory(Intent.CATEGORY_OPENABLE)
              type = "*/*"
              putExtra(
                Intent.EXTRA_MIME_TYPES,
                arrayOf("image/*", "application/zip", "application/x-zip-compressed")
              )
              // Owner b72: multi-select upload in one go.
              putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
            }
            startActivityForResult(intent, pickImageReq)
          }
          "listUploadedImages" -> {
            Thread {
              syncSharedPhoneVaultIntoLocal()
              val dir = assetsRoot()
              val paths = if (dir.exists()) {
                dir.walkTopDown()
                  .filter { it.isFile && !it.absolutePath.contains("/_removed/") }
                  .sortedByDescending { it.lastModified() }
                  .map { it.absolutePath }
                  .toList()
              } else {
                emptyList()
              }
              runOnUiThread { result.success(paths) }
            }.start()
          }
          "listAssetFolders" -> {
            val dir = assetsRoot()
            val folders = if (dir.exists()) {
              dir.listFiles()
                ?.filter { it.isDirectory && it.name != "_removed" }
                ?.map { it.name } ?: emptyList()
            } else {
              emptyList()
            }
            result.success(folders)
          }
          "createAssetFolder" -> {
            val name = sanitizeFolder(call.argument<String>("name") ?: "")
            if (name.isNotEmpty()) {
              File(assetsRoot(), name).mkdirs()
            }
            result.success(name.isNotEmpty())
          }
          "moveUploadedImage" -> {
            val path = call.argument<String>("path")
            val folder = sanitizeFolder(call.argument<String>("folder") ?: "")
            val moved = if (path != null) moveUploadedFile(path, folder) else null
            result.success(moved)
          }
          "deleteUploadedImage" -> {
            // Owner b72: deletes go to a recoverable _removed/ trash
            // folder inside uploaded_assets — never permanently
            // erased, so an accidental tap can't lose precious art.
            val path = call.argument<String>("path")
            if (path != null) {
              val f = File(path)
              val root = assetsRoot().canonicalPath
              if (f.exists() && f.canonicalPath.startsWith("$root/")) {
                try {
                  val trash = File(assetsRoot(), "_removed")
                  trash.mkdirs()
                  val dest = File(trash, "${System.currentTimeMillis()}_${f.name}")
                  if (!f.renameTo(dest)) {
                    f.copyTo(dest, overwrite = true)
                    f.delete()
                  }
                } catch (_: Exception) {
                  // Keep the file if the move fails — losing art is
                  // worse than a failed cleanup.
                }
              }
            }
            result.success(true)
          }
          "exportAssetsZip" -> {
            val specJson = call.argument<String>("specJson")
            result.success(exportAssetsZip(specJson))
          }
          "importWorkspaceZip" -> {
            if (pendingResult != null) {
              result.error("BUSY", "Picker already active", null)
              return@setMethodCallHandler
            }
            pendingResult = result
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
              addCategory(Intent.CATEGORY_OPENABLE)
              type = "*/*"
              putExtra(
                Intent.EXTRA_MIME_TYPES,
                arrayOf("application/zip", "application/x-zip-compressed")
              )
            }
            startActivityForResult(intent, importZipReq)
          }
          "saveProcessedImage" -> {
            val folder = sanitizeFolder(call.argument<String>("folder") ?: "edited")
            val rawName = (call.argument<String>("name") ?: "edited.png")
              .replace(Regex("[^A-Za-z0-9._-]"), "_")
            val bytes = call.argument<ByteArray>("bytes")
            val saveToVault = call.argument<Boolean>("saveToVault") ?: true
            val saveToGallery = call.argument<Boolean>("saveToGallery") ?: true
            if (bytes == null) {
              result.success(null)
            } else {
              val dir = if (folder.isEmpty()) assetsRoot() else File(assetsRoot(), folder)
              dir.mkdirs()
              val safeName = if (rawName.isBlank()) "edited.png" else rawName
              val finalName = "${System.currentTimeMillis()}_$safeName"
              val outFile = File(dir, finalName)
              outFile.writeBytes(bytes)
              Thread {
                if (saveToVault) {
                  saveBytesToSharedVault(finalName, bytes, "image/png")
                }
                if (saveToGallery) {
                  savePngToPhoneGallery(finalName, bytes)
                }
              }.start()
              result.success(outFile.absolutePath)
            }
          }
          "saveOverrides" -> {
            val json = call.argument<String>("json") ?: "{}"
            File(filesDir, "debug_studio_overrides.json").writeText(json)
            if (packageName == "com.badgym.bad_gym_member_intelligence") {
              val now = System.currentTimeMillis()
              val elapsed = now - lastLiveSyncBroadcastMs
              if (elapsed >= 250L) {
                pendingLiveSyncJson = null
                liveSyncHandler.removeCallbacks(pendingLiveSyncRunnable)
                lastLiveSyncBroadcastMs = now
                publishLiveSyncSpec(json, now)
              } else {
                pendingLiveSyncJson = json
                liveSyncHandler.removeCallbacks(pendingLiveSyncRunnable)
                liveSyncHandler.postDelayed(pendingLiveSyncRunnable, 260L - elapsed)
              }
            }
            result.success(true)
          }
          "publishLiveSync" -> {
            val json = call.argument<String>("json")
              ?: runCatching { File(filesDir, "debug_studio_overrides.json").readText() }.getOrNull()
              ?: "{}"
            val ts = System.currentTimeMillis()
            lastLiveSyncBroadcastMs = ts
            publishLiveSyncSpec(json, ts)
            result.success(true)
          }
          "checkLiveSync" -> {
            result.success(checkAndApplyLiveSyncIfNewer())
          }
          "loadOverrides" -> {
            result.success(loadPersistedOverridesSpec())
          }
          "saveSpecToDownloads" -> {
            val json = call.argument<String>("json") ?: "{}"
            val fileName = call.argument<String>("fileName") ?: "BADGYM_STUDIO_SPEC.json"
            result.success(exportSpecFile(fileName, json))
          }
          "saveAiDesignMemory" -> {
            val specJson = call.argument<String>("specJson") ?: "{}"
            val changelog = call.argument<String>("changelog") ?: ""
            val assetList = call.argument<List<Map<String, String>>>("assets") ?: emptyList()
            Thread {
              val folderPath = saveAiDesignMemoryPackage(specJson, changelog, assetList)
              runOnUiThread { result.success(folderPath) }
            }.start()
          }
          "checkNotificationPermission" -> {
            result.success(AiAlertEngine.hasNotificationPermission(this))
          }
          "requestNotificationPermission" -> {
            if (AiAlertEngine.hasNotificationPermission(this)) {
              result.success(true)
              return@setMethodCallHandler
            }
            if (pendingNotifPermResult != null) {
              result.success(false)
              return@setMethodCallHandler
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
              pendingNotifPermResult = result
              ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                notifPermReq,
              )
            } else {
              result.success(true)
            }
          }
          "getAiAlertSettings" -> {
            result.success(AiAlertEngine.getSettings(applicationContext))
          }
          "setAiAlertSettings" -> {
            val updated = AiAlertEngine.updateSettings(
              context = applicationContext,
              alertsEnabled = call.argument<Boolean>("alertsEnabled"),
              repeatMode = call.argument<String>("repeatMode"),
              overrideDndAlarm = call.argument<Boolean>("overrideDndAlarm"),
              voiceTtsEnabled = call.argument<Boolean>("voiceTtsEnabled"),
            )
            result.success(updated)
          }
          "triggerAiAlert" -> {
            val type = call.argument<String>("type") ?: AiAlertEngine.TYPE_APK_READY
            val title = call.argument<String>("title") ?: ""
            val body = call.argument<String>("body") ?: ""
            val repeat = call.argument<String>("repeat")
            AiAlertEngine.triggerAlert(
              context = applicationContext,
              type = type,
              title = title,
              body = body,
              repeatModeOverride = repeat,
            )
            result.success(true)
          }
          "dismissAiAlerts" -> {
            AiAlertEngine.dismissActiveAlerts(applicationContext)
            result.success(true)
          }
          "getAiAlerts" -> {
            result.success(AiAlertEngine.loadHistory(applicationContext))
          }
          "markAiAlertsRead" -> {
            AiAlertEngine.markAllRead(applicationContext)
            result.success(true)
          }
          "clearAiAlerts" -> {
            AiAlertEngine.clearHistory(applicationContext)
            result.success(true)
          }
          "consumeOpenAlertsIntent" -> {
            val open = pendingOpenAlertsDrawer
            pendingOpenAlertsDrawer = false
            result.success(open)
          }
          "saveAiCopilotConfig" -> {
            val json = call.argument<String>("json") ?: "{}"
            File(filesDir, "ai_copilot_config.json").writeText(json)
            result.success(true)
          }
          "loadAiCopilotConfig" -> {
            val f = File(filesDir, "ai_copilot_config.json")
            result.success(if (f.exists()) f.readText() else null)
          }
          "openUrl" -> {
            val url = call.argument<String>("url") ?: ""
            val ok = runCatching {
              val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
              intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
              startActivity(intent)
            }.isSuccess
            result.success(ok)
          }
          "requestRequiredPermissions" -> {
            val missing = ArrayList<String>()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
              !AiAlertEngine.hasNotificationPermission(this)
            ) {
              missing.add(Manifest.permission.POST_NOTIFICATIONS)
            }
            if (!hasGalleryPermission()) {
              val galleryPerm = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                Manifest.permission.READ_MEDIA_IMAGES
              } else {
                Manifest.permission.READ_EXTERNAL_STORAGE
              }
              missing.add(galleryPerm)
            }
            if (Build.VERSION.SDK_INT <= Build.VERSION_CODES.Q &&
              ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.WRITE_EXTERNAL_STORAGE,
              ) != PackageManager.PERMISSION_GRANTED
            ) {
              missing.add(Manifest.permission.WRITE_EXTERNAL_STORAGE)
            }
            if (ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.RECORD_AUDIO,
              ) != PackageManager.PERMISSION_GRANTED
            ) {
              missing.add(Manifest.permission.RECORD_AUDIO)
            }
            if (missing.isEmpty()) {
              result.success(
                mapOf(
                  "notification" to AiAlertEngine.hasNotificationPermission(this),
                  "gallery" to hasGalleryPermission(),
                ),
              )
              return@setMethodCallHandler
            }
            if (pendingStartupPermResult != null) {
              result.success(
                mapOf(
                  "notification" to AiAlertEngine.hasNotificationPermission(this),
                  "gallery" to hasGalleryPermission(),
                ),
              )
              return@setMethodCallHandler
            }
            pendingStartupPermResult = result
            ActivityCompat.requestPermissions(this, missing.toTypedArray(), startupPermReq)
          }
          "startVoiceCommand" -> {
            val localeTag = call.argument<String>("locale") ?: "en-IN"
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO)
              != PackageManager.PERMISSION_GRANTED
            ) {
              ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.RECORD_AUDIO),
                startupPermReq,
              )
              result.success(null)
              return@setMethodCallHandler
            }
            if (pendingVoiceResult != null) {
              pendingVoiceResult?.success(null)
              pendingVoiceResult = null
            }
            pendingVoiceResult = result
            voiceSessionToken += 1
            val myToken = voiceSessionToken
            voiceActive = true
            voiceManualStop = false
            voiceAccumulated = StringBuilder()
            voiceCurrentPartial = ""
            voiceSilenceRetries = 0
            voiceChunkRestarts = 0
            voiceStartedMs = android.os.SystemClock.elapsedRealtime()
            assetChannel?.invokeMethod("onVoiceState", true)
            if (SpeechRecognizer.isRecognitionAvailable(this)) {
              try {
                speechRecognizer?.setRecognitionListener(null)
                speechRecognizer?.cancel()
                speechRecognizer?.destroy()
                val sr = SpeechRecognizer.createSpeechRecognizer(this)
                speechRecognizer = sr
                val recogIntent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                  putExtra(
                    RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                    RecognizerIntent.LANGUAGE_MODEL_FREE_FORM,
                  )
                  putExtra(RecognizerIntent.EXTRA_LANGUAGE, localeTag)
                  putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                  putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
                  putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, 12000L)
                  putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_POSSIBLY_COMPLETE_SILENCE_LENGTH_MILLIS, 7000L)
                  putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_MINIMUM_LENGTH_MILLIS, 45000L)
                }

                fun combinedTranscript(): String {
                  val base = voiceAccumulated.toString().trim()
                  val part = voiceCurrentPartial.trim()
                  return when {
                    base.isEmpty() -> part
                    part.isEmpty() -> base
                    base.endsWith(part, ignoreCase = true) -> base
                    else -> "$base $part"
                  }
                }

                fun settleVoice(finalText: String?, errorCode: Int? = null) {
                  if (!voiceActive || myToken != voiceSessionToken) return
                  voiceActive = false
                  assetChannel?.invokeMethod("onVoiceState", false)
                  try {
                    sr.setRecognitionListener(null)
                    sr.cancel()
                    sr.destroy()
                  } catch (_: Exception) {}
                  if (speechRecognizer === sr) {
                    speechRecognizer = null
                  }
                  val pending = pendingVoiceResult
                  pendingVoiceResult = null
                  val clean = finalText?.trim()?.takeIf { it.isNotEmpty() }
                  pending?.success(clean)
                  if (clean == null && errorCode != null) {
                    assetChannel?.invokeMethod("onVoiceError", errorCode)
                  }
                }

                sr.setRecognitionListener(object : RecognitionListener {
                  override fun onReadyForSpeech(params: Bundle?) {
                    if (!voiceActive || myToken != voiceSessionToken) return
                    assetChannel?.invokeMethod("onVoiceState", true)
                  }
                  override fun onBeginningOfSpeech() {}
                  override fun onRmsChanged(rmsdB: Float) {
                    if (!voiceActive || myToken != voiceSessionToken) return
                    val now = android.os.SystemClock.elapsedRealtime()
                    if (now - lastVoiceRmsMs < 110L) return
                    lastVoiceRmsMs = now
                    val norm = ((rmsdB + 2.0f) / 12.0f).coerceIn(0.0f, 1.0f).toDouble()
                    assetChannel?.invokeMethod("onVoiceRms", norm)
                  }
                  override fun onBufferReceived(buffer: ByteArray?) {}
                  override fun onEndOfSpeech() {}
                  override fun onError(error: Int) {
                    if (!voiceActive || myToken != voiceSessionToken) return
                    val isQuietPause = (
                      error == SpeechRecognizer.ERROR_NO_MATCH ||
                        error == SpeechRecognizer.ERROR_SPEECH_TIMEOUT
                    )
                    if (voiceCurrentPartial.isNotBlank()) {
                      val part = voiceCurrentPartial.trim()
                      if (voiceAccumulated.isNotEmpty()) voiceAccumulated.append(' ')
                      voiceAccumulated.append(part)
                      voiceCurrentPartial = ""
                    }
                    if (isQuietPause && !voiceManualStop && voiceSilenceRetries < 1 &&
                      (android.os.SystemClock.elapsedRealtime() - voiceStartedMs) < 55000L
                    ) {
                      voiceSilenceRetries += 1
                      try {
                        sr.startListening(recogIntent)
                        return
                      } catch (_: Exception) {}
                    }
                    val merged = voiceAccumulated.toString().trim()
                    settleVoice(merged.ifEmpty { null }, errorCode = if (merged.isEmpty()) error else null)
                  }
                  override fun onResults(results: Bundle?) {
                    if (!voiceActive || myToken != voiceSessionToken) return
                    val list = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                    val best = list?.firstOrNull()?.trim() ?: ""
                    voiceCurrentPartial = ""
                    if (best.isNotEmpty()) {
                      val existing = voiceAccumulated.toString().trim()
                      if (!existing.endsWith(best, ignoreCase = true)) {
                        if (voiceAccumulated.isNotEmpty()) voiceAccumulated.append(' ')
                        voiceAccumulated.append(best)
                      }
                      assetChannel?.invokeMethod("onVoicePartial", voiceAccumulated.toString())
                    }
                    voiceSilenceRetries = 0
                    val elapsed = android.os.SystemClock.elapsedRealtime() - voiceStartedMs
                    if (!voiceManualStop && voiceChunkRestarts < 4 && elapsed < 55000L) {
                      voiceChunkRestarts += 1
                      try {
                        sr.startListening(recogIntent)
                        return
                      } catch (_: Exception) {}
                    }
                    settleVoice(voiceAccumulated.toString())
                  }
                  override fun onPartialResults(partialResults: Bundle?) {
                    if (!voiceActive || myToken != voiceSessionToken) return
                    val list = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                    val partial = list?.firstOrNull()?.trim() ?: ""
                    if (partial.isNotEmpty()) {
                      voiceCurrentPartial = partial
                      assetChannel?.invokeMethod("onVoicePartial", combinedTranscript())
                    }
                  }
                  override fun onEvent(eventType: Int, params: Bundle?) {}
                })
                sr.startListening(recogIntent)
                return@setMethodCallHandler
              } catch (_: Exception) {
                // Fall through to Intent launcher
              }
            }
            try {
              val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(
                  RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                  RecognizerIntent.LANGUAGE_MODEL_FREE_FORM,
                )
                putExtra(RecognizerIntent.EXTRA_LANGUAGE, localeTag)
                putExtra(RecognizerIntent.EXTRA_PROMPT, "BAD GYM AI Command बोलें...")
              }
              @Suppress("DEPRECATION")
              startActivityForResult(intent, voiceReq)
            } catch (_: Exception) {
              voiceActive = false
              assetChannel?.invokeMethod("onVoiceState", false)
              val pending = pendingVoiceResult
              pendingVoiceResult = null
              pending?.success(null)
            }
          }
          "stopVoiceCommand" -> {
            voiceManualStop = true
            if (voiceActive) {
              val part = voiceCurrentPartial.trim()
              if (part.isNotEmpty()) {
                val existing = voiceAccumulated.toString().trim()
                if (!existing.endsWith(part, ignoreCase = true)) {
                  if (voiceAccumulated.isNotEmpty()) voiceAccumulated.append(' ')
                  voiceAccumulated.append(part)
                }
                voiceCurrentPartial = ""
              }
              val merged = voiceAccumulated.toString().trim().takeIf { it.isNotEmpty() }
              voiceActive = false
              assetChannel?.invokeMethod("onVoiceState", false)
              try {
                speechRecognizer?.setRecognitionListener(null)
                speechRecognizer?.stopListening()
                speechRecognizer?.cancel()
                speechRecognizer?.destroy()
              } catch (_: Exception) {}
              speechRecognizer = null
              val pending = pendingVoiceResult
              pendingVoiceResult = null
              pending?.success(merged)
            } else {
              try {
                speechRecognizer?.stopListening()
              } catch (_: Exception) {
              }
            }
            result.success(true)
          }
          else -> result.notImplemented()
        }
      }
  }

  private fun hasGalleryPermission(): Boolean {
    val perm = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
      Manifest.permission.READ_MEDIA_IMAGES
    } else {
      Manifest.permission.READ_EXTERNAL_STORAGE
    }
    return ContextCompat.checkSelfPermission(this, perm) == PackageManager.PERMISSION_GRANTED
  }

  override fun onRequestPermissionsResult(
    requestCode: Int,
    permissions: Array<out String>,
    grantResults: IntArray
  ) {
    super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    if (requestCode == galleryPermReq) {
      val res = pendingPermResult
      pendingPermResult = null
      val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
      res?.success(granted)
    } else if (requestCode == notifPermReq) {
      val res = pendingNotifPermResult
      pendingNotifPermResult = null
      val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
      res?.success(granted)
    } else if (requestCode == startupPermReq) {
      val res = pendingStartupPermResult
      pendingStartupPermResult = null
      res?.success(
        mapOf(
          "notification" to AiAlertEngine.hasNotificationPermission(this),
          "gallery" to hasGalleryPermission(),
        ),
      )
    }
  }

  private fun queryGalleryAlbums(): List<Map<String, Any>> {
    if (!hasGalleryPermission()) return emptyList()
    val counts = LinkedHashMap<String, Pair<String, Int>>()
    var total = 0
    val projection = arrayOf(
      MediaStore.Images.Media.BUCKET_ID,
      MediaStore.Images.Media.BUCKET_DISPLAY_NAME,
    )
    try {
      contentResolver.query(
        MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
        projection,
        null,
        null,
        "${MediaStore.Images.Media.DATE_MODIFIED} DESC"
      )?.use { cursor ->
        val idCol = cursor.getColumnIndex(MediaStore.Images.Media.BUCKET_ID)
        val nameCol = cursor.getColumnIndex(MediaStore.Images.Media.BUCKET_DISPLAY_NAME)
        while (cursor.moveToNext()) {
          total++
          val bId = if (idCol >= 0) cursor.getString(idCol) ?: "unknown" else "unknown"
          val bName = if (nameCol >= 0) cursor.getString(nameCol) ?: "Gallery" else "Gallery"
          val prev = counts[bId]
          counts[bId] = if (prev == null) bName to 1 else prev.first to (prev.second + 1)
        }
      }
    } catch (_: Exception) {
      return emptyList()
    }
    val out = ArrayList<Map<String, Any>>(counts.size + 1)
    out.add(mapOf("id" to "__all__", "name" to "All Gallery", "count" to total))
    counts.entries
      .sortedByDescending { it.value.second }
      .forEach { (id, pair) ->
        out.add(mapOf("id" to id, "name" to pair.first, "count" to pair.second))
      }
    return out
  }

  private fun queryGalleryImages(
    albumId: String?,
    limit: Int,
    offset: Int
  ): List<Map<String, Any>> {
    if (!hasGalleryPermission()) return emptyList()
    val out = ArrayList<Map<String, Any>>()
    val projection = arrayOf(
      MediaStore.Images.Media._ID,
      MediaStore.Images.Media.DISPLAY_NAME,
      MediaStore.Images.Media.WIDTH,
      MediaStore.Images.Media.HEIGHT,
      MediaStore.Images.Media.BUCKET_DISPLAY_NAME,
      MediaStore.Images.Media.DATE_MODIFIED,
      MediaStore.Images.Media.SIZE,
    )
    val filterAlbum = !albumId.isNullOrBlank() && albumId != "__all__"
    val selection = if (filterAlbum) "${MediaStore.Images.Media.BUCKET_ID} = ?" else null
    val selectionArgs = if (filterAlbum) arrayOf(albumId!!) else null
    try {
      contentResolver.query(
        MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
        projection,
        selection,
        selectionArgs,
        "${MediaStore.Images.Media.DATE_MODIFIED} DESC"
      )?.use { cursor ->
        if (offset > 0 && !cursor.moveToPosition(offset - 1)) {
          return out
        }
        val idCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media._ID)
        val nameCol = cursor.getColumnIndex(MediaStore.Images.Media.DISPLAY_NAME)
        val wCol = cursor.getColumnIndex(MediaStore.Images.Media.WIDTH)
        val hCol = cursor.getColumnIndex(MediaStore.Images.Media.HEIGHT)
        val bCol = cursor.getColumnIndex(MediaStore.Images.Media.BUCKET_DISPLAY_NAME)
        val dCol = cursor.getColumnIndex(MediaStore.Images.Media.DATE_MODIFIED)
        val sCol = cursor.getColumnIndex(MediaStore.Images.Media.SIZE)
        while (cursor.moveToNext() && out.size < limit) {
          val id = cursor.getLong(idCol)
          out.add(
            mapOf(
              "id" to id.toString(),
              "name" to (if (nameCol >= 0) cursor.getString(nameCol) ?: "img_$id.png" else "img_$id.png"),
              "width" to (if (wCol >= 0) cursor.getInt(wCol) else 0),
              "height" to (if (hCol >= 0) cursor.getInt(hCol) else 0),
              "bucket" to (if (bCol >= 0) cursor.getString(bCol) ?: "Gallery" else "Gallery"),
              "modifiedMs" to (if (dCol >= 0) cursor.getLong(dCol) * 1000L else 0L),
              "sizeBytes" to (if (sCol >= 0) cursor.getLong(sCol) else 0L),
            )
          )
        }
      }
    } catch (_: Exception) {}
    return out
  }

  private fun loadGalleryThumbnailBytes(idStr: String, sizePx: Int): ByteArray? {
    val id = idStr.toLongOrNull() ?: return null
    val uri = ContentUris.withAppendedId(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, id)
    return try {
      val bmp: Bitmap? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
        contentResolver.loadThumbnail(uri, Size(sizePx, sizePx), null)
      } else {
        @Suppress("DEPRECATION")
        MediaStore.Images.Thumbnails.getThumbnail(
          contentResolver,
          id,
          MediaStore.Images.Thumbnails.MINI_KIND,
          null
        )
      }
      if (bmp == null) return null
      val baos = ByteArrayOutputStream()
      bmp.compress(Bitmap.CompressFormat.JPEG, 82, baos)
      bmp.recycle()
      baos.toByteArray()
    } catch (_: Exception) {
      null
    }
  }

  private fun importGalleryIdsToVault(ids: List<String>, folder: String): List<String> {
    if (!hasGalleryPermission() || ids.isEmpty()) return emptyList()
    val destDir = if (folder.isEmpty()) assetsRoot() else File(assetsRoot(), folder)
    destDir.mkdirs()
    val saved = ArrayList<String>(ids.size)
    for (idStr in ids) {
      val id = idStr.toLongOrNull() ?: continue
      val uri = ContentUris.withAppendedId(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, id)
      try {
        var name = "gallery_$id.png"
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
          val idx = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
          if (idx >= 0 && c.moveToFirst()) {
            val raw = c.getString(idx)
            if (!raw.isNullOrBlank()) {
              name = raw.replace(Regex("[^A-Za-z0-9._-]"), "_")
            }
          }
        }
        val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() } ?: continue
        val finalName = "${System.currentTimeMillis()}_$name"
        val outFile = File(destDir, finalName)
        outFile.writeBytes(bytes)
        val mime = contentResolver.getType(uri) ?: "image/png"
        saveBytesToSharedVault(finalName, bytes, mime)
        saved.add(outFile.absolutePath)
      } catch (_: Exception) {}
    }
    return saved
  }

  /** Mirrors assets to the permanent external phone vault
   * (/sdcard/Download/BADGYM_ASSETS_INBOX/shared_vault/) so images survive app uninstall. */
  private fun saveBytesToSharedVault(fileName: String, bytes: ByteArray, mimeType: String) {
    val cleanName = fileName.replace(Regex("[^A-Za-z0-9._-]"), "_")
    try {
      val directDir = File(
        Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
        "BADGYM_ASSETS_INBOX/shared_vault"
      )
      if (directDir.exists() || directDir.mkdirs()) {
        val target = File(directDir, cleanName)
        if (!target.exists()) {
          target.writeBytes(bytes)
        }
        return
      }
    } catch (_: Exception) {}

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
      try {
        val values = ContentValues().apply {
          put(MediaStore.Downloads.DISPLAY_NAME, cleanName)
          put(MediaStore.Downloads.MIME_TYPE, mimeType)
          put(
            MediaStore.Downloads.RELATIVE_PATH,
            "${Environment.DIRECTORY_DOWNLOADS}/BADGYM_ASSETS_INBOX/shared_vault"
          )
        }
        val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
        if (uri != null) {
          contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
        }
      } catch (_: Exception) {}
    }
  }

  /** Saves transparent PNG cutouts/extracted designs directly into Pictures/BADGYM_Studio
   * and scans media so the phone Gallery app shows them immediately. */
  private fun savePngToPhoneGallery(fileName: String, bytes: ByteArray) {
    val cleanName = if (fileName.lowercase().endsWith(".png")) fileName else "$fileName.png"
    try {
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
        val values = ContentValues().apply {
          put(MediaStore.Images.Media.DISPLAY_NAME, cleanName)
          put(MediaStore.Images.Media.MIME_TYPE, "image/png")
          put(
            MediaStore.Images.Media.RELATIVE_PATH,
            "${Environment.DIRECTORY_PICTURES}/BADGYM_Studio"
          )
          put(MediaStore.Images.Media.IS_PENDING, 1)
        }
        val uri = contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
        if (uri != null) {
          contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
          values.clear()
          values.put(MediaStore.Images.Media.IS_PENDING, 0)
          contentResolver.update(uri, values, null, null)
          return
        }
      }
      val picDir = File(
        Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES),
        "BADGYM_Studio"
      )
      picDir.mkdirs()
      val out = File(picDir, cleanName)
      out.writeBytes(bytes)
      MediaScannerConnection.scanFile(this, arrayOf(out.absolutePath), arrayOf("image/png"), null)
    } catch (_: Exception) {}
  }

  private fun registerLiveSyncReceiver() {
    if (liveSyncReceiver != null) return
    val receiver = object : BroadcastReceiver() {
      override fun onReceive(context: Context?, intent: Intent?) {
        if (intent?.action != actionLiveSync) return
        val spec = intent.getStringExtra("spec")
        val ts = intent.getLongExtra("ts", System.currentTimeMillis())
        if (spec != null && spec.isNotBlank()) {
          applyIncomingLiveSync(spec, ts)
        } else {
          Thread { checkAndApplyLiveSyncIfNewer() }.start()
        }
      }
    }
    liveSyncReceiver = receiver
    val filter = IntentFilter(actionLiveSync)
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
      registerReceiver(receiver, filter, Context.RECEIVER_EXPORTED)
    } else {
      @Suppress("DEPRECATION")
      registerReceiver(receiver, filter)
    }
  }

  private fun publishLiveSyncSpec(specJson: String, ts: Long) {
    if (!isValidStudioJsonSpec(specJson)) return
    getSharedPreferences("badgym_live_sync", Context.MODE_PRIVATE)
      .edit()
      .putLong("studio_last_ts", ts)
      .apply()
    Thread {
      val envelope = org.json.JSONObject().apply {
        put("ts", ts)
        put("spec", specJson)
      }.toString()
      val baseDir = File(
        Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
        "BADGYM_ASSETS_INBOX/AI_DESIGN_MEMORY",
      )
      var savedDirect = false
      try {
        if (baseDir.exists() || baseDir.mkdirs()) {
          File(baseDir, "BADGYM_LIVE_SYNC.json").writeText(envelope)
          savedDirect = true
        }
      } catch (_: Exception) {}
      if (!savedDirect) {
        try {
          writeMediaStoreSubfile("BADGYM_ASSETS_INBOX/AI_DESIGN_MEMORY", "BADGYM_LIVE_SYNC.json", envelope, "application/json")
        } catch (_: Exception) {}
      }
    }.start()
    try {
      val i = Intent(actionLiveSync).apply {
        setPackage("com.badgym.bad_gym_member_intelligence.user")
        addFlags(Intent.FLAG_INCLUDE_STOPPED_PACKAGES)
        if (specJson.length < 180000) {
          putExtra("spec", specJson)
        }
        putExtra("ts", ts)
      }
      sendBroadcast(i)
    } catch (_: Exception) {}
  }

  private fun applyIncomingLiveSync(specJson: String, ts: Long): Boolean {
    if (!isValidStudioJsonSpec(specJson)) return false
    val prefs = getSharedPreferences("badgym_live_sync", Context.MODE_PRIVATE)
    val prevTs = prefs.getLong("last_ts", 0L)
    if (ts <= prevTs) return false
    val localized = if (packageName.endsWith(".user")) {
      LiveSyncReceiver.localizeStudioAssetPaths(this, specJson)
    } else {
      specJson
    }
    prefs.edit().putLong("last_ts", ts).apply()
    runCatching { File(filesDir, "debug_studio_overrides.json").writeText(localized) }
    Thread { syncSharedPhoneVaultIntoLocal() }.start()
    runOnUiThread {
      liveSyncChannel?.invokeMethod("onLiveSyncSpec", localized)
    }
    return true
  }

  private fun checkAndApplyLiveSyncIfNewer(): Boolean {
    val prefs = getSharedPreferences("badgym_live_sync", Context.MODE_PRIVATE)
    val prevTs = prefs.getLong("last_ts", 0L)
    var bestTs = prevTs
    var bestSpec: String? = null
    fun inspectEnvelope(raw: String?) {
      if (raw == null || raw.isBlank()) return
      try {
        val obj = org.json.JSONObject(raw)
        val ts = obj.optLong("ts", 0L)
        val spec = obj.optString("spec", "")
        if (ts > bestTs && isValidStudioJsonSpec(spec)) {
          bestTs = ts
          bestSpec = spec
        }
      } catch (_: Exception) {}
    }
    val directFile = File(
      Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
      "BADGYM_ASSETS_INBOX/AI_DESIGN_MEMORY/BADGYM_LIVE_SYNC.json",
    )
    if (directFile.exists()) {
      inspectEnvelope(runCatching { directFile.readText() }.getOrNull())
    }
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
      try {
        contentResolver.query(
          MediaStore.Downloads.EXTERNAL_CONTENT_URI,
          arrayOf(MediaStore.Downloads._ID, MediaStore.Downloads.DISPLAY_NAME),
          "${MediaStore.Downloads.DISPLAY_NAME} = ?",
          arrayOf("BADGYM_LIVE_SYNC.json"),
          "${MediaStore.Downloads.DATE_MODIFIED} DESC",
        )?.use { cur ->
          val idCol = cur.getColumnIndex(MediaStore.Downloads._ID)
          if (cur.moveToFirst() && idCol >= 0) {
            val uri = ContentUris.withAppendedId(MediaStore.Downloads.EXTERNAL_CONTENT_URI, cur.getLong(idCol))
            inspectEnvelope(contentResolver.openInputStream(uri)?.bufferedReader()?.use { it.readText() })
          }
        }
      } catch (_: Exception) {}
    }
    if (packageName.endsWith(".user")) {
      try {
        val providerUri = Uri.parse("content://com.badgym.bad_gym_member_intelligence.livesync/spec")
        contentResolver.query(providerUri, null, null, null, null)?.use { cur ->
          if (cur.moveToFirst()) {
            val tsCol = cur.getColumnIndex("ts")
            val specCol = cur.getColumnIndex("spec")
            val pTs = if (tsCol >= 0) cur.getLong(tsCol) else 0L
            val pSpec = if (specCol >= 0) cur.getString(specCol) else ""
            if (pTs > bestTs && isValidStudioJsonSpec(pSpec)) {
              bestTs = pTs
              bestSpec = pSpec
            }
          }
        }
      } catch (_: Exception) {}
    }
    val spec = bestSpec ?: return false
    return applyIncomingLiveSync(spec, bestTs)
  }

  /** Hydrates any externally saved or previously vaulted images from
   * /sdcard/Download/BADGYM_ASSETS_INBOX/ (both direct File AND Android 11+
   * Scoped Storage MediaStore Downloads + Pictures/BADGYM_Studio) into the
   * local Asset Pack `vault` folder so both Studio and User apps share one
   * compact protected vault without APK bloat. */
  private fun syncSharedPhoneVaultIntoLocal() {
    val vaultLocal = File(assetsRoot(), "vault")
    fun copyIfImage(name: String, streamProvider: () -> java.io.InputStream?) {
      val lower = name.lowercase()
      val isImg = lower.endsWith(".png") || lower.endsWith(".webp") ||
        lower.endsWith(".jpg") || lower.endsWith(".jpeg")
      if (!isImg) return
      val clean = name.replace(Regex("[^A-Za-z0-9._-]"), "_")
      val localCopy = File(vaultLocal, "vault_$clean")
      if (localCopy.exists() || File(assetsRoot(), "edited/$clean").exists()) return
      try {
        vaultLocal.mkdirs()
        streamProvider()?.use { input ->
          FileOutputStream(localCopy).use { out -> input.copyTo(out) }
        }
      } catch (_: Exception) {}
    }
    try {
      val root = File(
        Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
        "BADGYM_ASSETS_INBOX"
      )
      val subDirs = listOf("shared_vault", "drop_here", "from_chat", "gallery_selected", "AI_DESIGN_MEMORY/assets")
      for (sub in subDirs) {
        val dir = File(root, sub)
        if (!dir.exists() || !dir.isDirectory) continue
        dir.listFiles()?.forEach { f ->
          if (f.isFile) copyIfImage(f.name) { FileInputStream(f) }
        }
      }
    } catch (_: Exception) {}
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
      try {
        contentResolver.query(
          MediaStore.Downloads.EXTERNAL_CONTENT_URI,
          arrayOf(MediaStore.Downloads._ID, MediaStore.Downloads.DISPLAY_NAME),
          "${MediaStore.Downloads.RELATIVE_PATH} LIKE ?",
          arrayOf("%BADGYM_ASSETS_INBOX%"),
          null,
        )?.use { cur ->
          val idCol = cur.getColumnIndex(MediaStore.Downloads._ID)
          val nameCol = cur.getColumnIndex(MediaStore.Downloads.DISPLAY_NAME)
          while (cur.moveToNext()) {
            if (idCol < 0 || nameCol < 0) continue
            val uri = ContentUris.withAppendedId(MediaStore.Downloads.EXTERNAL_CONTENT_URI, cur.getLong(idCol))
            copyIfImage(cur.getString(nameCol) ?: continue) { contentResolver.openInputStream(uri) }
          }
        }
      } catch (_: Exception) {}
      try {
        contentResolver.query(
          MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
          arrayOf(MediaStore.Images.Media._ID, MediaStore.Images.Media.DISPLAY_NAME),
          "${MediaStore.Images.Media.RELATIVE_PATH} LIKE ?",
          arrayOf("%BADGYM_Studio%"),
          null,
        )?.use { cur ->
          val idCol = cur.getColumnIndex(MediaStore.Images.Media._ID)
          val nameCol = cur.getColumnIndex(MediaStore.Images.Media.DISPLAY_NAME)
          while (cur.moveToNext()) {
            if (idCol < 0 || nameCol < 0) continue
            val uri = ContentUris.withAppendedId(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, cur.getLong(idCol))
            copyIfImage(cur.getString(nameCol) ?: continue) { contentResolver.openInputStream(uri) }
          }
        }
      } catch (_: Exception) {}
    }
  }

  private fun assetsRoot(): File = File(filesDir, "uploaded_assets")

  /** One-level folder key; strips path tricks and leading dots. */
  private fun sanitizeFolder(raw: String): String {
    var name = raw.trim().replace(Regex("[^A-Za-z0-9._-]"), "_")
    while (name.startsWith(".")) name = name.substring(1)
    if (name.length > 32) name = name.substring(0, 32)
    if (name == "." || name == "..") return ""
    return name
  }

  private fun moveUploadedFile(path: String, folder: String): String? {
    val src = File(path)
    val root = assetsRoot()
    if (!src.exists() || !src.canonicalPath.startsWith(root.canonicalPath + "/")) {
      return null
    }
    val destDir = if (folder.isEmpty()) root else File(root, folder)
    destDir.mkdirs()
    var dest = File(destDir, src.name)
    var n = 1
    while (dest.exists() && dest.canonicalPath != src.canonicalPath) {
      val base = src.nameWithoutExtension
      val ext = src.extension
      dest = File(destDir, if (ext.isEmpty()) "${base}_$n" else "${base}_$n.$ext")
      n++
    }
    if (dest.canonicalPath == src.canonicalPath) return src.absolutePath
    return if (src.renameTo(dest)) dest.absolutePath else null
  }

  override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
    super.onActivityResult(requestCode, resultCode, data)
    if (requestCode == voiceReq) {
      val res = pendingVoiceResult ?: return
      pendingVoiceResult = null
      if (resultCode != Activity.RESULT_OK || data == null) {
        res.success(null)
        return
      }
      val list = data.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)
      res.success(list?.firstOrNull())
      return
    }
    if (requestCode == importZipReq) {
      val res = pendingResult ?: return
      pendingResult = null
      val uri = data?.data
      if (resultCode != Activity.RESULT_OK || uri == null) {
        res.success(null)
        return
      }
      try {
        res.success(importWorkspaceBackupUri(uri))
      } catch (e: Exception) {
        res.error("IMPORT_FAILED", e.message, null)
      }
      return
    }
    if (requestCode != pickImageReq) return
    val res = pendingResult ?: return
    pendingResult = null
    val uris = mutableListOf<Uri>()
    if (data != null) {
      data.data?.let { uris.add(it) }
      data.clipData?.let { clip ->
        for (i in 0 until clip.itemCount) {
          val u = clip.getItemAt(i).uri
          if (u != null && !uris.contains(u)) uris.add(u)
        }
      }
    }
    if (resultCode != Activity.RESULT_OK || uris.isEmpty()) {
      pendingFolder = ""
      res.success(null)
      return
    }
    try {
      // Owner b72: copy every picked file; first path wins for the
      // caller's apply step, the rest land in the tray grid.
      var firstPath: String? = null
      for (uri in uris) {
        val saved = copyOrExtractUriToAssetsDir(uri)
        if (firstPath == null) firstPath = saved
      }
      pendingFolder = ""
      res.success(firstPath)
    } catch (e: Exception) {
      pendingFolder = ""
      res.error("COPY_FAILED", e.message, null)
    }
  }

  private fun copyOrExtractUriToAssetsDir(uri: Uri): String? {
    val dir = if (pendingFolder.isEmpty()) {
      assetsRoot()
    } else {
      File(assetsRoot(), pendingFolder)
    }
    if (!dir.exists()) dir.mkdirs()
    var displayName = "asset_${System.currentTimeMillis()}.png"
    contentResolver.query(uri, null, null, null, null)?.use { cursor ->
      val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
      if (idx >= 0 && cursor.moveToFirst()) {
        val raw = cursor.getString(idx)
        if (!raw.isNullOrBlank()) {
          displayName = "${System.currentTimeMillis()}_${raw.replace(Regex("[^A-Za-z0-9._-]"), "_")}"
        }
      }
    }
    val mime = contentResolver.getType(uri)?.lowercase() ?: ""
    val isZip = displayName.lowercase().endsWith(".zip") || mime.contains("zip")
    if (isZip) {
      var firstImage: String? = null
      contentResolver.openInputStream(uri)?.use { input ->
        ZipInputStream(input).use { zis ->
          var entry = zis.nextEntry
          while (entry != null) {
            if (!entry.isDirectory) {
              val lower = entry.name.lowercase()
              if (lower.endsWith(".png") || lower.endsWith(".webp") ||
                lower.endsWith(".jpg") || lower.endsWith(".jpeg") || lower.endsWith(".gif")
              ) {
                val baseName = File(entry.name).name.replace(Regex("[^A-Za-z0-9._-]"), "_")
                val outName = "${System.currentTimeMillis()}_$baseName"
                val outFile = File(dir, outName)
                FileOutputStream(outFile).use { out -> zis.copyTo(out) }
                saveBytesToSharedVault(outName, outFile.readBytes(), "image/png")
                if (firstImage == null) firstImage = outFile.absolutePath
              }
            }
            zis.closeEntry()
            entry = zis.nextEntry
          }
        }
      }
      return firstImage
    }
    val outFile = File(dir, displayName)
    contentResolver.openInputStream(uri)?.use { input ->
      FileOutputStream(outFile).use { output ->
        input.copyTo(output)
      }
    }
    try {
      saveBytesToSharedVault(displayName, outFile.readBytes(), mime.ifBlank { "image/png" })
    } catch (_: Exception) {}
    return outFile.absolutePath
  }

  /** Owner b72: zip the whole uploaded-assets tree (minus trash) to
   * Downloads so the owner can version it (e.g. a PulseVault folder
   * on GitHub) from the file manager / any backup tool. */
  private fun importWorkspaceBackupUri(uri: Uri): String? {
    var importedSpecJson: String? = null
    val root = assetsRoot()
    if (!root.exists()) root.mkdirs()
    contentResolver.openInputStream(uri)?.use { input ->
      ZipInputStream(input).use { zis ->
        var entry = zis.nextEntry
        while (entry != null) {
          if (!entry.isDirectory) {
            val cleanEntry = entry.name.replace("\\", "/")
            if (cleanEntry.endsWith("DESIGN_IR.json") || cleanEntry.endsWith("STUDIO_SPEC.json")) {
              importedSpecJson = zis.readBytes().toString(Charsets.UTF_8)
            } else {
              val lower = cleanEntry.lowercase()
              if (lower.endsWith(".png") || lower.endsWith(".webp") ||
                lower.endsWith(".jpg") || lower.endsWith(".jpeg") || lower.endsWith(".gif")
              ) {
                val safeRel = cleanEntry.split("/").filter { it.isNotBlank() && it != "." && it != ".." }
                if (safeRel.isNotEmpty()) {
                  val outFile = File(root, safeRel.joinToString("/"))
                  outFile.parentFile?.mkdirs()
                  FileOutputStream(outFile).use { out -> zis.copyTo(out) }
                }
              }
            }
          }
          zis.closeEntry()
          entry = zis.nextEntry
        }
      }
    }
    return importedSpecJson
  }

  private fun exportAssetsZip(specJson: String? = null): String {
    val fileName = if (specJson != null) "badgym_workspace_backup.zip" else "badgym_assets_backup.zip"
    fun writeZip(out: java.io.OutputStream) {
      val root = assetsRoot()
      ZipOutputStream(out).use { zos ->
        if (!specJson.isNullOrBlank()) {
          zos.putNextEntry(ZipEntry("DESIGN_IR.json"))
          zos.write(specJson.toByteArray(Charsets.UTF_8))
          zos.closeEntry()
        }
        if (root.exists()) {
          root.walkTopDown()
            .filter { it.isFile && !it.absolutePath.contains("/_removed/") }
            .forEach { file ->
              val rel = file.relativeTo(root).path
              zos.putNextEntry(ZipEntry(rel))
              FileInputStream(file).use { it.copyTo(zos) }
              zos.closeEntry()
            }
        }
      }
    }
    return try {
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
        val resolver = contentResolver
        resolver.delete(
          MediaStore.Downloads.EXTERNAL_CONTENT_URI,
          "${MediaStore.Downloads.DISPLAY_NAME} = ?",
          arrayOf(fileName),
        )
        val values = ContentValues().apply {
          put(MediaStore.Downloads.DISPLAY_NAME, fileName)
          put(MediaStore.Downloads.MIME_TYPE, "application/zip")
          put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
        }
        val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
        if (uri != null) {
          resolver.openOutputStream(uri)?.use { writeZip(it) }
          return "/sdcard/Download/$fileName"
        }
      }
      val fallback = File(filesDir, fileName)
      FileOutputStream(fallback).use { writeZip(it) }
      fallback.absolutePath
    } catch (_: Exception) {
      val fallback = File(filesDir, fileName)
      FileOutputStream(fallback).use { writeZip(it) }
      fallback.absolutePath
    }
  }

  private fun exportSpecFile(fileName: String, content: String): String {
    return try {
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
        val resolver = contentResolver
        val selection = "${MediaStore.Downloads.DISPLAY_NAME} = ?"
        resolver.delete(MediaStore.Downloads.EXTERNAL_CONTENT_URI, selection, arrayOf(fileName))
        val values = ContentValues().apply {
          put(MediaStore.Downloads.DISPLAY_NAME, fileName)
          put(
            MediaStore.Downloads.MIME_TYPE,
            if (fileName.endsWith(".md", true)) "text/markdown" else "application/json",
          )
          put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
        }
        val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
        if (uri != null) {
          (resolver.openOutputStream(uri, "wt") ?: resolver.openOutputStream(uri))?.use {
            it.write(content.toByteArray())
          }
          return "/sdcard/Download/$fileName"
        }
      }
      val fallback = File(filesDir, fileName)
      fallback.writeText(content)
      fallback.absolutePath
    } catch (_: Exception) {
      val fallback = File(filesDir, fileName)
      fallback.writeText(content)
      fallback.absolutePath
    }
  }

  private fun isValidStudioJsonSpec(raw: String?): Boolean {
    if (raw == null || raw.trim().length <= 2) return false
    return try {
      val obj = org.json.JSONObject(raw)
      obj.has("specVersion") || obj.has("elements") || obj.has("activeDesignThemeName") || obj.has("shapes")
    } catch (_: Exception) {
      false
    }
  }

  private fun hasNonEmptyDesignContent(raw: String): Boolean {
    return try {
      val obj = org.json.JSONObject(raw)
      val els = obj.optJSONObject("elements")
      val shps = obj.optJSONArray("shapes")
      (els != null && els.length() > 0) || (shps != null && shps.length() > 0)
    } catch (_: Exception) {
      false
    }
  }

  /** Resolves persisted Studio overrides across in-place updates AND fresh
   * reinstalls (Scoped Storage MediaStore + AI_DESIGN_MEMORY + app external dir). */
  private fun loadPersistedOverridesSpec(): String? {
    val localFile = File(filesDir, "debug_studio_overrides.json")
    if (localFile.exists()) {
      val localRaw = runCatching { localFile.readText() }.getOrNull()
      if (isValidStudioJsonSpec(localRaw)) return localRaw
    }
    var fallbackValid: String? = null
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
      try {
        val resolver = contentResolver
        val projection = arrayOf(MediaStore.Downloads._ID, MediaStore.Downloads.DISPLAY_NAME)
        val selection = "${MediaStore.Downloads.DISPLAY_NAME} LIKE ? OR ${MediaStore.Downloads.DISPLAY_NAME} LIKE ?"
        val args = arrayOf("BADGYM_STUDIO_SPEC%.json", "LATEST_DESIGN_SPEC%.json")
        resolver.query(
          MediaStore.Downloads.EXTERNAL_CONTENT_URI,
          projection,
          selection,
          args,
          "${MediaStore.Downloads.DATE_MODIFIED} DESC",
        )?.use { cur ->
          val idCol = cur.getColumnIndex(MediaStore.Downloads._ID)
          while (cur.moveToNext()) {
            if (idCol < 0) continue
            val uri = ContentUris.withAppendedId(MediaStore.Downloads.EXTERNAL_CONTENT_URI, cur.getLong(idCol))
            val txt = resolver.openInputStream(uri)?.bufferedReader()?.use { it.readText() }
            if (isValidStudioJsonSpec(txt)) {
              if (hasNonEmptyDesignContent(txt!!)) return txt
              if (fallbackValid == null) fallbackValid = txt
            }
          }
        }
      } catch (_: Exception) {}
    }
    val externalSpec = File(
      Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
      "BADGYM_ASSETS_INBOX/AI_DESIGN_MEMORY/LATEST_DESIGN_SPEC.json",
    )
    if (externalSpec.exists()) {
      val extRaw = runCatching { externalSpec.readText() }.getOrNull()
      if (isValidStudioJsonSpec(extRaw)) {
        if (hasNonEmptyDesignContent(extRaw!!)) return extRaw
        if (fallbackValid == null) fallbackValid = extRaw
      }
    }
    val appExtSpec = File(getExternalFilesDir("AI_DESIGN_MEMORY"), "LATEST_DESIGN_SPEC.json")
    if (appExtSpec.exists()) {
      val appRaw = runCatching { appExtSpec.readText() }.getOrNull()
      if (isValidStudioJsonSpec(appRaw)) {
        if (hasNonEmptyDesignContent(appRaw!!)) return appRaw
        if (fallbackValid == null) fallbackValid = appRaw
      }
    }
    if (fallbackValid != null) return fallbackValid
    try {
      val bundledOwnerSpec = assets.open("flutter_assets/assets/owner_snapshot_spec.json")
        .bufferedReader()
        .use { it.readText() }
      if (isValidStudioJsonSpec(bundledOwnerSpec)) {
        return bundledOwnerSpec
      }
    } catch (_: Exception) {}
    return null
  }

  private fun writeMediaStoreSubfile(subDir: String, fileName: String, content: String, mime: String) {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return
    val resolver = contentResolver
    val relPath = "${Environment.DIRECTORY_DOWNLOADS}/$subDir"
    try {
      resolver.delete(
        MediaStore.Downloads.EXTERNAL_CONTENT_URI,
        "${MediaStore.Downloads.DISPLAY_NAME} = ? AND ${MediaStore.Downloads.RELATIVE_PATH} LIKE ?",
        arrayOf(fileName, "%$subDir%"),
      )
    } catch (_: Exception) {}
    val values = ContentValues().apply {
      put(MediaStore.Downloads.DISPLAY_NAME, fileName)
      put(MediaStore.Downloads.MIME_TYPE, mime)
      put(MediaStore.Downloads.RELATIVE_PATH, "$relPath/")
    }
    val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values) ?: return
    (resolver.openOutputStream(uri, "wt") ?: resolver.openOutputStream(uri))?.use {
      it.write(content.toByteArray())
    }
  }

  /** Persists complete AI-readable design memory (LATEST_DESIGN_SPEC.json,
   * human+AI DESIGN_CHANGELOG.txt, and standalone copies of every edited FG/BG
   * image inside AI_DESIGN_MEMORY/assets/) so edits survive APK uninstalls. */
  private fun saveAiDesignMemoryPackage(
    specJson: String,
    changelog: String,
    assets: List<Map<String, String>>,
  ): String {
    val baseDir = File(
      Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
      "BADGYM_ASSETS_INBOX/AI_DESIGN_MEMORY",
    )
    var savedDirect = false
    try {
      val assetsDir = File(baseDir, "assets")
      if (assetsDir.exists() || assetsDir.mkdirs()) {
        File(baseDir, "LATEST_DESIGN_SPEC.json").writeText(specJson)
        File(baseDir, "DESIGN_CHANGELOG.txt").writeText(changelog)
        for (item in assets) {
          val srcPath = item["srcPath"] ?: continue
          val destName = item["destName"]?.replace(Regex("[^A-Za-z0-9._-]"), "_") ?: continue
          val srcFile = File(srcPath)
          if (srcFile.exists() && srcFile.isFile) {
            val dstFile = File(assetsDir, destName)
            try {
              srcFile.copyTo(dstFile, overwrite = true)
            } catch (_: Exception) {}
          }
        }
        savedDirect = true
      }
    } catch (_: Exception) {}

    // Always mirror into app external storage + MediaStore Downloads sub-folder
    // so Android 11+ Scoped Storage never blocks persistence across reinstalls.
    try {
      val extDir = getExternalFilesDir("AI_DESIGN_MEMORY")
      if (extDir != null && (extDir.exists() || extDir.mkdirs())) {
        File(extDir, "LATEST_DESIGN_SPEC.json").writeText(specJson)
        File(extDir, "DESIGN_CHANGELOG.txt").writeText(changelog)
      }
    } catch (_: Exception) {}

    if (!savedDirect) {
      try {
        writeMediaStoreSubfile("BADGYM_ASSETS_INBOX/AI_DESIGN_MEMORY", "LATEST_DESIGN_SPEC.json", specJson, "application/json")
        writeMediaStoreSubfile("BADGYM_ASSETS_INBOX/AI_DESIGN_MEMORY", "DESIGN_CHANGELOG.txt", changelog, "text/plain")
      } catch (_: Exception) {
        exportSpecFile("BADGYM_STUDIO_SPEC.json", specJson)
      }
    }
    return baseDir.absolutePath
  }

  private fun runMlKitForeground(bytes: ByteArray, result: MethodChannel.Result) {
    Thread {
      try {
        val bmp = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
        if (bmp == null) {
          runOnUiThread { result.error("DECODE_FAIL", "Could not decode bitmap", null) }
          return@Thread
        }
        val opts = SubjectSegmenterOptions.Builder()
          .enableForegroundConfidenceMask()
          .build()
        val segmenter = SubjectSegmentation.getClient(opts)
        val input = InputImage.fromBitmap(bmp, 0)
        segmenter.process(input)
          .addOnSuccessListener { seg ->
            val buf = seg.foregroundConfidenceMask
            val w = bmp.width
            val h = bmp.height
            if (buf == null) {
              segmenter.close()
              result.error("NO_MASK", "ML Kit returned empty foreground mask", null)
              return@addOnSuccessListener
            }
            buf.rewind()
            val out = ByteArray(w * h)
            var i = 0
            while (buf.hasRemaining() && i < out.size) {
              val v = (buf.get() * 255f).toInt().coerceIn(0, 255)
              out[i++] = v.toByte()
            }
            segmenter.close()
            result.success(hashMapOf("width" to w, "height" to h, "mask" to out))
          }
          .addOnFailureListener { e ->
            segmenter.close()
            result.error("MLKIT_FAIL", e.localizedMessage ?: "ML Kit segmentation failed", null)
          }
      } catch (e: Exception) {
        runOnUiThread { result.error("MLKIT_ERR", e.localizedMessage ?: "Unexpected error", null) }
      }
    }.start()
  }

  private fun runMlKitMultiSubjects(bytes: ByteArray, result: MethodChannel.Result) {
    Thread {
      try {
        val bmp = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
        if (bmp == null) {
          runOnUiThread { result.error("DECODE_FAIL", "Could not decode bitmap", null) }
          return@Thread
        }
        val subjOpts = SubjectSegmenterOptions.SubjectResultOptions.Builder()
          .enableConfidenceMask()
          .build()
        val opts = SubjectSegmenterOptions.Builder()
          .enableMultipleSubjects(subjOpts)
          .build()
        val segmenter = SubjectSegmentation.getClient(opts)
        val input = InputImage.fromBitmap(bmp, 0)
        segmenter.process(input)
          .addOnSuccessListener { seg ->
            val w = bmp.width
            val h = bmp.height
            val list = ArrayList<HashMap<String, Any>>()
            for (subject in seg.subjects) {
              val buf = subject.confidenceMask ?: continue
              buf.rewind()
              val sw = subject.width
              val sh = subject.height
              val maskBytes = ByteArray(sw * sh)
              var i = 0
              while (buf.hasRemaining() && i < maskBytes.size) {
                maskBytes[i++] = (buf.get() * 255f).toInt().coerceIn(0, 255).toByte()
              }
              list.add(
                hashMapOf(
                  "startX" to subject.startX,
                  "startY" to subject.startY,
                  "width" to sw,
                  "height" to sh,
                  "mask" to maskBytes,
                ),
              )
            }
            segmenter.close()
            result.success(hashMapOf("width" to w, "height" to h, "subjects" to list))
          }
          .addOnFailureListener { e ->
            segmenter.close()
            result.error("MLKIT_MULTI_FAIL", e.localizedMessage ?: "ML Kit multi-subject failed", null)
          }
      } catch (e: Exception) {
        runOnUiThread { result.error("MLKIT_ERR", e.localizedMessage ?: "Unexpected error", null) }
      }
    }.start()
  }

  private fun runEncodeImage(
    bytes: ByteArray,
    format: String,
    quality: Int,
    result: MethodChannel.Result,
  ) {
    Thread {
      try {
        val bmp = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
        if (bmp == null) {
          runOnUiThread { result.error("DECODE_FAIL", "Could not decode bitmap", null) }
          return@Thread
        }
        val compressFmt = when (format.lowercase()) {
          "jpg", "jpeg" -> Bitmap.CompressFormat.JPEG
          "webp" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Bitmap.CompressFormat.WEBP_LOSSY
          } else {
            @Suppress("DEPRECATION")
            Bitmap.CompressFormat.WEBP
          }
          else -> Bitmap.CompressFormat.PNG
        }
        val out = ByteArrayOutputStream()
        if (compressFmt == Bitmap.CompressFormat.JPEG) {
          // Flatten transparency over crisp white before JPEG encode.
          val rgb = Bitmap.createBitmap(bmp.width, bmp.height, Bitmap.Config.ARGB_8888)
          val canvas = android.graphics.Canvas(rgb)
          canvas.drawColor(android.graphics.Color.WHITE)
          canvas.drawBitmap(bmp, 0f, 0f, null)
          rgb.compress(compressFmt, quality, out)
          rgb.recycle()
        } else {
          bmp.compress(compressFmt, quality, out)
        }
        bmp.recycle()
        val encoded = out.toByteArray()
        runOnUiThread { result.success(encoded) }
      } catch (e: Exception) {
        runOnUiThread { result.error("ENCODE_ERR", e.localizedMessage ?: "Encode failed", null) }
      }
    }.start()
  }

  /** Crops an image strictly to the card's visible region so hidden overflowing
   * pixels are discarded cleanly, reducing RAM & vault/app storage footprint. */
  private fun runTrimVisibleRegion(
    filePath: String?,
    bytes: ByteArray?,
    cropLeft: Double,
    cropTop: Double,
    cropWidth: Double,
    cropHeight: Double,
    maxDim: Int,
    result: MethodChannel.Result,
  ) {
    Thread {
      try {
        val raw = when {
          bytes != null && bytes.isNotEmpty() -> BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
          !filePath.isNullOrBlank() -> BitmapFactory.decodeFile(filePath)
          else -> null
        }
        if (raw == null) {
          runOnUiThread { result.error("TRIM_DECODE_FAIL", "Could not decode source image", null) }
          return@Thread
        }
        val sx = (cropLeft * raw.width).toInt().coerceIn(0, (raw.width - 2).coerceAtLeast(0))
        val sy = (cropTop * raw.height).toInt().coerceIn(0, (raw.height - 2).coerceAtLeast(0))
        val sw = (cropWidth * raw.width).toInt().coerceIn(2, (raw.width - sx).coerceAtLeast(2))
        val sh = (cropHeight * raw.height).toInt().coerceIn(2, (raw.height - sy).coerceAtLeast(2))

        val cropped = Bitmap.createBitmap(raw, sx, sy, sw, sh)
        if (cropped !== raw) raw.recycle()

        val longest = maxOf(cropped.width, cropped.height)
        val finalBmp = if (longest > maxDim) {
          val ratio = maxDim.toFloat() / longest.toFloat()
          val nw = (cropped.width * ratio).toInt().coerceAtLeast(2)
          val nh = (cropped.height * ratio).toInt().coerceAtLeast(2)
          val scaled = Bitmap.createScaledBitmap(cropped, nw, nh, true)
          if (scaled !== cropped) cropped.recycle()
          scaled
        } else {
          cropped
        }

        val out = ByteArrayOutputStream()
        val fmt = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
          Bitmap.CompressFormat.WEBP_LOSSY
        } else {
          @Suppress("DEPRECATION")
          Bitmap.CompressFormat.WEBP
        }
        finalBmp.compress(fmt, 92, out)
        val outW = finalBmp.width
        val outH = finalBmp.height
        finalBmp.recycle()

        val outBytes = out.toByteArray()
        val fileName = "trimmed_${System.currentTimeMillis()}.webp"
        val dir = File(filesDir, "studio_vault")
        if (!dir.exists()) dir.mkdirs()
        val outFile = File(dir, fileName)
        outFile.writeBytes(outBytes)
        saveBytesToSharedVault(fileName, outBytes, "image/webp")

        runOnUiThread {
          result.success(
            mapOf(
              "path" to outFile.absolutePath,
              "width" to outW,
              "height" to outH,
              "bytesLen" to outBytes.size,
            ),
          )
        }
      } catch (e: Exception) {
        runOnUiThread { result.error("TRIM_ERR", e.localizedMessage ?: "Trim failed", null) }
      }
    }.start()
  }
}
