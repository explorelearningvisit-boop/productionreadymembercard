package com.badgym.bad_gym_member_intelligence

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
  private val channelName = "bad_gym/asset_picker"
  private val pickImageReq = 9412
  private var pendingResult: MethodChannel.Result? = null

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
      .setMethodCallHandler { call, result ->
        when (call.method) {
          "pickImage" -> {
            if (pendingResult != null) {
              result.error("BUSY", "Picker already active", null)
              return@setMethodCallHandler
            }
            pendingResult = result
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
              addCategory(Intent.CATEGORY_OPENABLE)
              type = "image/*"
            }
            startActivityForResult(intent, pickImageReq)
          }
          "listUploadedImages" -> {
            val dir = File(filesDir, "uploaded_assets")
            val paths = if (dir.exists()) {
              dir.listFiles()?.filter { it.isFile }?.sortedByDescending { it.lastModified() }
                ?.map { it.absolutePath } ?: emptyList()
            } else {
              emptyList()
            }
            result.success(paths)
          }
          "deleteUploadedImage" -> {
            val path = call.argument<String>("path")
            if (path != null) {
              val f = File(path)
              if (f.exists() && f.parentFile?.name == "uploaded_assets") {
                f.delete()
              }
            }
            result.success(true)
          }
          "saveOverrides" -> {
            val json = call.argument<String>("json") ?: "{}"
            File(filesDir, "debug_studio_overrides.json").writeText(json)
            result.success(true)
          }
          "loadOverrides" -> {
            val f = File(filesDir, "debug_studio_overrides.json")
            result.success(if (f.exists()) f.readText() else null)
          }
          else -> result.notImplemented()
        }
      }
  }

  override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
    super.onActivityResult(requestCode, resultCode, data)
    if (requestCode != pickImageReq) return
    val res = pendingResult ?: return
    pendingResult = null
    if (resultCode != Activity.RESULT_OK || data?.data == null) {
      res.success(null)
      return
    }
    try {
      val uri = data.data!!
      val savedPath = copyUriToAssetsDir(uri)
      res.success(savedPath)
    } catch (e: Exception) {
      res.error("COPY_FAILED", e.message, null)
    }
  }

  private fun copyUriToAssetsDir(uri: Uri): String {
    val dir = File(filesDir, "uploaded_assets")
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
    val outFile = File(dir, displayName)
    contentResolver.openInputStream(uri)?.use { input ->
      FileOutputStream(outFile).use { output ->
        input.copyTo(output)
      }
    }
    return outFile.absolutePath
  }
}
