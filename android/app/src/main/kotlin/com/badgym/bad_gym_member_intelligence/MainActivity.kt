package com.badgym.bad_gym_member_intelligence

import android.app.Activity
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.util.zip.ZipInputStream

class MainActivity : FlutterActivity() {
  private val channelName = "bad_gym/asset_picker"
  private val pickImageReq = 9412
  private var pendingResult: MethodChannel.Result? = null
  private var pendingFolder: String = ""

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
            pendingFolder = sanitizeFolder(call.argument<String>("folder") ?: "")
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
              addCategory(Intent.CATEGORY_OPENABLE)
              type = "*/*"
              putExtra(
                Intent.EXTRA_MIME_TYPES,
                arrayOf("image/*", "application/zip", "application/x-zip-compressed")
              )
            }
            startActivityForResult(intent, pickImageReq)
          }
          "listUploadedImages" -> {
            val dir = assetsRoot()
            val paths = if (dir.exists()) {
              dir.walkTopDown()
                .filter { it.isFile }
                .sortedByDescending { it.lastModified() }
                .map { it.absolutePath }
                .toList()
            } else {
              emptyList()
            }
            result.success(paths)
          }
          "listAssetFolders" -> {
            val dir = assetsRoot()
            val folders = if (dir.exists()) {
              dir.listFiles()?.filter { it.isDirectory }?.map { it.name } ?: emptyList()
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
            val path = call.argument<String>("path")
            if (path != null) {
              val f = File(path)
              val root = assetsRoot().canonicalPath
              if (f.exists() && f.canonicalPath.startsWith("$root/")) {
                f.delete()
              }
            }
            result.success(true)
          }
          "saveProcessedImage" -> {
            val folder = sanitizeFolder(call.argument<String>("folder") ?: "edited")
            val rawName = (call.argument<String>("name") ?: "edited.png")
              .replace(Regex("[^A-Za-z0-9._-]"), "_")
            val bytes = call.argument<ByteArray>("bytes")
            if (bytes == null) {
              result.success(null)
            } else {
              val dir = if (folder.isEmpty()) assetsRoot() else File(assetsRoot(), folder)
              dir.mkdirs()
              val safeName = if (rawName.isBlank()) "edited.png" else rawName
              val outFile = File(dir, "${System.currentTimeMillis()}_$safeName")
              outFile.writeBytes(bytes)
              result.success(outFile.absolutePath)
            }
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
          "saveSpecToDownloads" -> {
            val json = call.argument<String>("json") ?: "{}"
            val fileName = call.argument<String>("fileName") ?: "BADGYM_STUDIO_SPEC.json"
            result.success(exportSpecFile(fileName, json))
          }
          else -> result.notImplemented()
        }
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
    if (requestCode != pickImageReq) return
    val res = pendingResult ?: return
    pendingResult = null
    if (resultCode != Activity.RESULT_OK || data?.data == null) {
      pendingFolder = ""
      res.success(null)
      return
    }
    try {
      val uri = data.data!!
      val savedPath = copyOrExtractUriToAssetsDir(uri)
      pendingFolder = ""
      res.success(savedPath)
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
                val outFile = File(dir, "${System.currentTimeMillis()}_$baseName")
                FileOutputStream(outFile).use { out -> zis.copyTo(out) }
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
    return outFile.absolutePath
  }

  private fun exportSpecFile(fileName: String, content: String): String {
    return try {
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
        val resolver = contentResolver
        val selection = "${MediaStore.Downloads.DISPLAY_NAME} = ?"
        resolver.delete(MediaStore.Downloads.EXTERNAL_CONTENT_URI, selection, arrayOf(fileName))
        val values = ContentValues().apply {
          put(MediaStore.Downloads.DISPLAY_NAME, fileName)
          put(MediaStore.Downloads.MIME_TYPE, "application/json")
          put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
        }
        val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
        if (uri != null) {
          resolver.openOutputStream(uri)?.use { it.write(content.toByteArray()) }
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
}
