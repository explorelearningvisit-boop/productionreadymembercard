package com.badgym.bad_gym_member_intelligence

import android.content.BroadcastReceiver
import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.database.Cursor
import android.database.MatrixCursor
import android.net.Uri
import android.os.ParcelFileDescriptor
import java.io.File
import java.io.FileOutputStream

/**
 * Exposes Studio's active JSON spec and uploaded custom assets read-only to
 * BAD GYM User (`com.badgym.bad_gym_member_intelligence.user`) on the same phone
 * without hitting Android 11+ Scoped Storage restrictions.
 */
class LiveSyncAssetProvider : ContentProvider() {
  override fun onCreate(): Boolean = true

  override fun query(
    uri: Uri,
    projection: Array<out String>?,
    selection: String?,
    selectionArgs: Array<out String>?,
    sortOrder: String?,
  ): Cursor? {
    val ctx = context ?: return null
    if (uri.path != "/spec") return null
    val specFile = File(ctx.filesDir, "debug_studio_overrides.json")
    val prefs = ctx.getSharedPreferences("badgym_live_sync", Context.MODE_PRIVATE)
    val ts = maxOf(
      prefs.getLong("studio_last_ts", 0L),
      if (specFile.exists()) specFile.lastModified() else 0L,
    )
    val spec = if (specFile.exists()) runCatching { specFile.readText() }.getOrNull() ?: "" else ""
    return MatrixCursor(arrayOf("ts", "spec")).apply {
      addRow(arrayOf<Any>(ts, spec))
    }
  }

  override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor? {
    val ctx = context ?: return null
    if (!mode.startsWith("r")) return null
    return when (uri.path) {
      "/spec" -> {
        val f = File(ctx.filesDir, "debug_studio_overrides.json")
        if (!f.exists()) null else ParcelFileDescriptor.open(f, ParcelFileDescriptor.MODE_READ_ONLY)
      }
      "/asset" -> {
        val reqPath = uri.getQueryParameter("path")?.trim().orEmpty()
        val reqName = uri.getQueryParameter("name")?.trim().orEmpty()
        val filesCanon = ctx.filesDir.canonicalPath
        var candidate: File? = null
        if (reqPath.isNotEmpty()) {
          val f = File(reqPath)
          if (f.exists() && f.isFile && f.canonicalPath.startsWith("$filesCanon/")) {
            candidate = f
          } else {
            val baseName = f.name
            val assetsDir = File(ctx.filesDir, "uploaded_assets")
            candidate = assetsDir.walkTopDown().firstOrNull { it.isFile && it.name == baseName }
          }
        } else if (reqName.isNotEmpty()) {
          val clean = File(reqName).name
          val assetsDir = File(ctx.filesDir, "uploaded_assets")
          candidate = assetsDir.walkTopDown().firstOrNull { it.isFile && it.name == clean }
        }
        val target = candidate
        if (target == null || !target.exists() || !target.canonicalPath.startsWith("$filesCanon/")) {
          null
        } else {
          ParcelFileDescriptor.open(target, ParcelFileDescriptor.MODE_READ_ONLY)
        }
      }
      else -> null
    }
  }

  override fun getType(uri: Uri): String? = when (uri.path) {
    "/spec" -> "application/json"
    "/asset" -> "application/octet-stream"
    else -> null
  }

  override fun insert(uri: Uri, values: ContentValues?): Uri? = null
  override fun delete(uri: Uri, selection: String?, selectionArgs: Array<out String>?): Int = 0
  override fun update(
    uri: Uri,
    values: ContentValues?,
    selection: String?,
    selectionArgs: Array<out String>?,
  ): Int = 0
}

/**
 * Manifest-registered receiver for BAD GYM User so design specs + custom asset
 * references pushed from Studio are captured even while User app is closed.
 */
class LiveSyncReceiver : BroadcastReceiver() {
  override fun onReceive(context: Context?, intent: Intent?) {
    val ctx = context ?: return
    if (!ctx.packageName.endsWith(".user")) return
    if (intent?.action != "com.badgym.LIVE_DESIGN_SYNC") return
    val ts = intent.getLongExtra("ts", System.currentTimeMillis())
    val pending = goAsync()
    Thread {
      try {
        var spec = intent.getStringExtra("spec")?.trim().orEmpty()
        if (spec.isEmpty()) {
          val specUri = Uri.parse("content://com.badgym.bad_gym_member_intelligence.livesync/spec")
          spec = ctx.contentResolver.openInputStream(specUri)?.bufferedReader()?.use { it.readText() }?.trim().orEmpty()
        }
        if (spec.startsWith("{") && spec.endsWith("}")) {
          val prefs = ctx.getSharedPreferences("badgym_live_sync", Context.MODE_PRIVATE)
          val prevTs = prefs.getLong("last_ts", 0L)
          if (ts > prevTs) {
            val localized = localizeStudioAssetPaths(ctx, spec)
            prefs.edit()
              .putLong("last_ts", ts)
              .putLong("pending_bg_ts", ts)
              .apply()
            runCatching {
              File(ctx.filesDir, "debug_studio_overrides.json").writeText(localized)
            }
          }
        }
      } catch (_: Exception) {
      } finally {
        pending.finish()
      }
    }.start()
  }

  companion object {
    fun localizeStudioAssetPaths(ctx: Context, specJson: String): String {
      val regex = Regex("\"(/[^\"]*?/com\\.badgym\\.bad_gym_member_intelligence/files/[^\"]+)\"")
      val matches = regex.findAll(specJson).map { it.groupValues[1] }.distinct().toList()
      if (matches.isEmpty()) return specJson
      val syncedDir = File(ctx.filesDir, "uploaded_assets/live_synced").apply { mkdirs() }
      var rewritten = specJson
      for (studioPath in matches) {
        try {
          val fileName = File(studioPath).name.replace(Regex("[^A-Za-z0-9._-]"), "_")
          if (fileName.isBlank()) continue
          val localFile = File(syncedDir, fileName)
          if (!localFile.exists() || localFile.length() == 0L) {
            val assetUri = Uri.parse(
              "content://com.badgym.bad_gym_member_intelligence.livesync/asset?path=${Uri.encode(studioPath)}"
            )
            ctx.contentResolver.openInputStream(assetUri)?.use { input ->
              FileOutputStream(localFile).use { out -> input.copyTo(out) }
            }
          }
          if (localFile.exists() && localFile.length() > 0L) {
            rewritten = rewritten.replace(studioPath, localFile.absolutePath)
          }
        } catch (_: Exception) {}
      }
      return rewritten
    }
  }
}
