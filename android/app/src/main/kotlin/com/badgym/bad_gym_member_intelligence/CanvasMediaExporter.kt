package com.badgym.bad_gym_member_intelligence

import android.content.ContentValues
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Rect
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream

/**
 * Pure Android SDK multi-format canvas renderer (PNG, JPG, WebP, Animated GIF89a,
 * and hardware H.264 MP4 via MediaCodec Surface + MediaMuxer) with zero native
 * FFmpeg bloat. Works cleanly across Studio and User editions.
 */
object CanvasMediaExporter {

  fun saveToInboxAndGallery(
    ctx: Context,
    bytes: ByteArray,
    fileName: String,
    mimeType: String,
    addToPicturesGallery: Boolean = false,
  ): String {
    val cleanName = fileName.replace(Regex("[^A-Za-z0-9._-]"), "_")
    var savedPath = ""

    try {
      val inboxDir = File(
        Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
        "BADGYM_ASSETS_INBOX/exports",
      )
      if (inboxDir.exists() || inboxDir.mkdirs()) {
        val target = File(inboxDir, cleanName)
        target.writeBytes(bytes)
        savedPath = target.absolutePath
      }
    } catch (_: Exception) {}

    if (savedPath.isEmpty()) {
      val fallbackDir = File(ctx.filesDir, "exports").apply { mkdirs() }
      val target = File(fallbackDir, cleanName)
      target.writeBytes(bytes)
      savedPath = target.absolutePath
    }

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
      try {
        val dlVals = ContentValues().apply {
          put(MediaStore.Downloads.DISPLAY_NAME, cleanName)
          put(MediaStore.Downloads.MIME_TYPE, mimeType)
          put(
            MediaStore.Downloads.RELATIVE_PATH,
            "${Environment.DIRECTORY_DOWNLOADS}/BADGYM_ASSETS_INBOX/exports",
          )
        }
        ctx.contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, dlVals)?.let { uri ->
          ctx.contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
        }
      } catch (_: Exception) {}

      if (addToPicturesGallery && mimeType.startsWith("image/")) {
        try {
          val imgVals = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, cleanName)
            put(MediaStore.Images.Media.MIME_TYPE, mimeType)
            put(MediaStore.Images.Media.RELATIVE_PATH, "${Environment.DIRECTORY_PICTURES}/BADGYM_Studio")
          }
          ctx.contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, imgVals)?.let { uri ->
            ctx.contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
          }
        } catch (_: Exception) {}
      }
    } else if (addToPicturesGallery) {
      MediaScannerConnection.scanFile(ctx, arrayOf(savedPath), arrayOf(mimeType), null)
    }

    return savedPath
  }

  /**
   * Encodes captured RGBA frames into an infinite-loop GIF89a using a
   * uniform 256-color (6x7x6 + grays) palette and clean LZW bit-packing.
   */
  fun encodeAnimatedGif(
    ctx: Context,
    framePngs: List<ByteArray>,
    delayMs: Int,
  ): Pair<String, Int> {
    if (framePngs.isEmpty()) throw IllegalArgumentException("No frames supplied")
    val first = BitmapFactory.decodeByteArray(framePngs[0], 0, framePngs[0].size)
      ?: throw IllegalArgumentException("Invalid first GIF frame")

    val maxDim = 480
    val scale = if (maxOf(first.width, first.height) > maxDim) {
      maxDim.toFloat() / maxOf(first.width, first.height).toFloat()
    } else {
      1f
    }
    val w = ((first.width * scale).toInt() and 0xFFFE).coerceAtLeast(16)
    val h = ((first.height * scale).toInt() and 0xFFFE).coerceAtLeast(16)
    first.recycle()

    val palette = build256Palette()
    val out = ByteArrayOutputStream(256 * 1024)

    // GIF89a Header + Logical Screen Descriptor
    out.write("GIF89a".toByteArray(Charsets.US_ASCII))
    writeLe16(out, w)
    writeLe16(out, h)
    // GCT flag=1, color res=7 (8-bit), sort=0, size=7 (256 colors) -> 0xF7
    out.write(0xF7)
    out.write(0) // bg index
    out.write(0) // aspect ratio
    out.write(palette)

    // NETSCAPE2.0 infinite loop Application Extension
    out.write(0x21)
    out.write(0xFF)
    out.write(11)
    out.write("NETSCAPE2.0".toByteArray(Charsets.US_ASCII))
    out.write(3)
    out.write(1)
    writeLe16(out, 0) // 0 = loop forever
    out.write(0)

    val delayCs = (delayMs / 10).coerceIn(3, 500)
    val pixels = IntArray(w * h)
    val indices = ByteArray(w * h)

    for (rawBytes in framePngs) {
      val dec = BitmapFactory.decodeByteArray(rawBytes, 0, rawBytes.size) ?: continue
      val scaled = if (dec.width == w && dec.height == h) dec else {
        Bitmap.createScaledBitmap(dec, w, h, true).also { dec.recycle() }
      }
      scaled.getPixels(pixels, 0, w, 0, 0, w, h)
      scaled.recycle()

      for (i in pixels.indices) {
        indices[i] = quantizeColor676(pixels[i]).toByte()
      }

      // Graphic Control Extension
      out.write(0x21)
      out.write(0xF9)
      out.write(4)
      out.write(0x04) // disposal = do not dispose
      writeLe16(out, delayCs)
      out.write(0)
      out.write(0)

      // Image Descriptor
      out.write(0x2C)
      writeLe16(out, 0)
      writeLe16(out, 0)
      writeLe16(out, w)
      writeLe16(out, h)
      out.write(0) // no LCT

      // LZW raster
      writeGifLzwImageData(out, indices, 8)
    }
    out.write(0x3B) // Trailer

    val gifBytes = out.toByteArray()
    val name = "badgym_anim_${System.currentTimeMillis()}.gif"
    val path = saveToInboxAndGallery(ctx, gifBytes, name, "image/gif", addToPicturesGallery = true)
    return Pair(path, gifBytes.size)
  }

  /**
   * Hardware-encodes captured frames into H.264 `.mp4` using MediaCodec's
   * Surface input + MediaMuxer for clean cross-device compatibility.
   */
  fun encodeFramesToMp4(
    ctx: Context,
    framePngs: List<ByteArray>,
    fps: Int,
  ): Pair<String, Int> {
    if (framePngs.isEmpty()) throw IllegalArgumentException("No frames supplied")
    val first = BitmapFactory.decodeByteArray(framePngs[0], 0, framePngs[0].size)
      ?: throw IllegalArgumentException("Invalid first MP4 frame")

    val maxDim = 720
    val scale = if (maxOf(first.width, first.height) > maxDim) {
      maxDim.toFloat() / maxOf(first.width, first.height).toFloat()
    } else {
      1f
    }
    // H.264 encoders require even dimensions (multiple of 2; 16 is safest).
    val w = (((first.width * scale).toInt() + 8) / 16 * 16).coerceAtLeast(64)
    val h = (((first.height * scale).toInt() + 8) / 16 * 16).coerceAtLeast(64)
    first.recycle()

    val safeFps = fps.coerceIn(5, 30)
    val tmpFile = File(ctx.cacheDir, "render_${System.currentTimeMillis()}.mp4")
    if (tmpFile.exists()) tmpFile.delete()

    val format = MediaFormat.createVideoFormat(MediaFormat.MIMETYPE_VIDEO_AVC, w, h).apply {
      setInteger(MediaFormat.KEY_COLOR_FORMAT, MediaCodecInfo.CodecCapabilities.COLOR_FormatSurface)
      setInteger(MediaFormat.KEY_BIT_RATE, (w * h * 4).coerceIn(1_200_000, 6_000_000))
      setInteger(MediaFormat.KEY_FRAME_RATE, safeFps)
      setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1)
    }

    val codec = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_VIDEO_AVC)
    codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
    val inputSurface = codec.createInputSurface()
    val muxer = MediaMuxer(tmpFile.absolutePath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
    var trackIdx = -1
    var muxerStarted = false
    val bufInfo = MediaCodec.BufferInfo()

    fun drainEncoder(endOfStream: Boolean) {
      if (endOfStream) codec.signalEndOfInputStream()
      while (true) {
        val status = codec.dequeueOutputBuffer(bufInfo, 10_000)
        if (status == MediaCodec.INFO_TRY_AGAIN_LATER) {
          if (!endOfStream) break
        } else if (status == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
          if (!muxerStarted) {
            trackIdx = muxer.addTrack(codec.outputFormat)
            muxer.start()
            muxerStarted = true
          }
        } else if (status >= 0) {
          val encoded = codec.getOutputBuffer(status)
          if (encoded != null && (bufInfo.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG) == 0 && bufInfo.size > 0) {
            if (muxerStarted) {
              encoded.position(bufInfo.offset)
              encoded.limit(bufInfo.offset + bufInfo.size)
              muxer.writeSampleData(trackIdx, encoded, bufInfo)
            }
          }
          codec.releaseOutputBuffer(status, false)
          if ((bufInfo.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) break
        }
      }
    }

    try {
      codec.start()
      val dstRect = Rect(0, 0, w, h)
      val repeatEach = if (framePngs.size <= 3) safeFps else 1
      var frameIndex = 0
      for (rawBytes in framePngs) {
        val bmp = BitmapFactory.decodeByteArray(rawBytes, 0, rawBytes.size) ?: continue
        for (r in 0 until repeatEach) {
          val canvas = inputSurface.lockCanvas(null)
          canvas.drawColor(android.graphics.Color.BLACK)
          canvas.drawBitmap(bmp, null, dstRect, null)
          inputSurface.unlockCanvasAndPost(canvas)
          drainEncoder(false)
          frameIndex++
        }
        bmp.recycle()
      }
      if (frameIndex == 0) {
        throw IllegalStateException("No valid frames drawn")
      }
      drainEncoder(true)
    } finally {
      runCatching { codec.stop() }
      runCatching { codec.release() }
      runCatching { inputSurface.release() }
      runCatching {
        if (muxerStarted) muxer.stop()
        muxer.release()
      }
    }

    val mp4Bytes = FileInputStream(tmpFile).use { it.readBytes() }
    tmpFile.delete()
    val name = "badgym_video_${System.currentTimeMillis()}.mp4"
    val path = saveToInboxAndGallery(ctx, mp4Bytes, name, "video/mp4", addToPicturesGallery = false)
    return Pair(path, mp4Bytes.size)
  }

  private fun writeLe16(out: ByteArrayOutputStream, v: Int) {
    out.write(v and 0xFF)
    out.write((v shr 8) and 0xFF)
  }

  // Uniform 252 (6x7x6) color cube + 4 extra grays = 256 entries.
  private fun build256Palette(): ByteArray {
    val pal = ByteArray(256 * 3)
    var idx = 0
    for (r in 0 until 6) {
      for (g in 0 until 7) {
        for (b in 0 until 6) {
          pal[idx++] = (r * 51).toByte()
          pal[idx++] = (g * 42).coerceAtMost(255).toByte()
          pal[idx++] = (b * 51).toByte()
        }
      }
    }
    while (idx < 256 * 3) {
      val gray = (((idx / 3) - 252) * 64 + 32).coerceIn(0, 255).toByte()
      pal[idx++] = gray
      pal[idx++] = gray
      pal[idx++] = gray
    }
    return pal
  }

  private fun quantizeColor676(argb: Int): Int {
    val r = (argb ushr 16) and 0xFF
    val g = (argb ushr 8) and 0xFF
    val b = argb and 0xFF
    val ri = (r * 5 + 127) / 255
    val gi = (g * 6 + 127) / 255
    val bi = (b * 5 + 127) / 255
    return ((ri * 7 + gi) * 6 + bi).coerceIn(0, 251)
  }

  private fun writeGifLzwImageData(
    out: ByteArrayOutputStream,
    pixels: ByteArray,
    minCodeSize: Int,
  ) {
    out.write(minCodeSize)
    val subBlock = ByteArray(255)
    var subLen = 0
    var bitBuf = 0
    var bitCount = 0

    fun flushSubBlock() {
      if (subLen > 0) {
        out.write(subLen)
        out.write(subBlock, 0, subLen)
        subLen = 0
      }
    }

    fun emitBits(code: Int, size: Int) {
      bitBuf = bitBuf or (code shl bitCount)
      bitCount += size
      while (bitCount >= 8) {
        subBlock[subLen++] = (bitBuf and 0xFF).toByte()
        if (subLen == 255) flushSubBlock()
        bitBuf = bitBuf ushr 8
        bitCount -= 8
      }
    }

    val clearCode = 1 shl minCodeSize
    val eoiCode = clearCode + 1
    var codeSize = minCodeSize + 1
    var nextCode = eoiCode + 1
    val tableSize = 4096
    val keys = IntArray(tableSize) { -1 }
    val vals = IntArray(tableSize)

    fun resetDict() {
      keys.fill(-1)
      nextCode = eoiCode + 1
      codeSize = minCodeSize + 1
    }

    emitBits(clearCode, codeSize)
    var prefix = pixels[0].toInt() and 0xFF

    for (i in 1 until pixels.size) {
      val k = pixels[i].toInt() and 0xFF
      val key = (prefix shl 12) or k
      // Open addressing hash lookup in 4096-entry table using prime probe step
      var slot = ((prefix shl 4) xor k) % 4093
      if (slot < 0) slot += 4093
      var found = -1
      var probes = 0
      while (keys[slot] != -1 && probes < 64) {
        if (keys[slot] == key) {
          found = vals[slot]
          break
        }
        slot = (slot + 17) % 4093
        probes++
      }
      if (found != -1) {
        prefix = found
      } else {
        emitBits(prefix, codeSize)
        if (nextCode < 4096) {
          if (keys[slot] == -1) {
            keys[slot] = key
            vals[slot] = nextCode
          }
          nextCode++
          if (nextCode > (1 shl codeSize) && codeSize < 12) {
            codeSize++
          }
        } else {
          emitBits(clearCode, codeSize)
          resetDict()
        }
        prefix = k
      }
    }
    emitBits(prefix, codeSize)
    emitBits(eoiCode, codeSize)
    if (bitCount > 0) {
      subBlock[subLen++] = (bitBuf and 0xFF).toByte()
    }
    flushSubBlock()
    out.write(0) // Block terminator
  }
}
