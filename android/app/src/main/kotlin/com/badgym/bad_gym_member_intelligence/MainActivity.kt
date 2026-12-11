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
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.zip.ZipEntry
import java.util.zip.ZipInputStream
import java.util.zip.ZipOutputStream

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
              // Owner b72: multi-select upload in one go.
              putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
            }
            startActivityForResult(intent, pickImageReq)
          }
          "listUploadedImages" -> {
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
            result.success(paths)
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
            result.success(exportAssetsZip())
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

  /** Owner b72: zip the whole uploaded-assets tree (minus trash) to
   * Downloads so the owner can version it (e.g. a PulseVault folder
   * on GitHub) from the file manager / any backup tool. */
  private fun exportAssetsZip(): String {
    val fileName = "badgym_assets_backup.zip"
    fun writeZip(out: java.io.OutputStream) {
      val root = assetsRoot()
      ZipOutputStream(out).use { zos ->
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
