package com.badgym.bad_gym_member_intelligence

import android.annotation.SuppressLint
import android.content.Context
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.view.View
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import java.lang.ref.WeakReference

/**
 * Native Opt-In Studio Companion WebView allowing the owner to browse authorized
 * design sites (Pinterest, Dribbble, Flutter Docs) directly inside Studio while
 * emitting real domain-allowlisted navigation, dwell & selected-image events.
 */
class CompanionWebViewFactory(
  private val messenger: BinaryMessenger,
  private val eventChannel: MethodChannel,
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {

  private var activeWebView: WeakReference<WebView>? = null
  @Volatile private var optInEnabled: Boolean = false

  init {
    MethodChannel(messenger, "bad_gym/companion_webview_ctl").setMethodCallHandler { call, result ->
      val wv = activeWebView?.get()
      when (call.method) {
        "loadUrl" -> {
          val rawUrl = (call.argument<String>("url") ?: "").trim()
          if (!isAllowedUrl(rawUrl)) {
            result.error("BLOCKED_URL", "Domain outside supported allowlist", null)
            return@setMethodCallHandler
          }
          wv?.loadUrl(rawUrl)
          result.success(true)
        }
        "goBack" -> {
          if (wv != null && wv.canGoBack()) {
            wv.goBack()
            result.success(true)
          } else {
            result.success(false)
          }
        }
        "setOptIn" -> {
          optInEnabled = call.argument<Boolean>("enabled") ?: false
          result.success(optInEnabled)
        }
        else -> result.notImplemented()
      }
    }
  }

  override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
    @Suppress("UNCHECKED_CAST")
    val params = args as? Map<String, Any?> ?: emptyMap()
    val initUrl = (params["url"] as? String)?.takeIf { isAllowedUrl(it) }
      ?: "https://www.pinterest.com/search/pins/?q=mobile%20ui%20glassmorphism"
    optInEnabled = (params["optIn"] as? Boolean) ?: optInEnabled
    return CompanionWebPlatformView(context, initUrl, eventChannel, { optInEnabled }) { ref ->
      activeWebView = WeakReference(ref)
    }
  }

  companion object {
    private val ALLOWED_DOMAINS = setOf(
      "pinterest.com",
      "dribbble.com",
      "behance.net",
      "figma.com",
      "flutter.dev",
      "pub.dev",
      "material.io",
    )

    fun isAllowedUrl(raw: String): Boolean {
      val uri = runCatching { Uri.parse(raw) }.getOrNull() ?: return false
      if (uri.scheme != "https") return false
      val host = uri.host?.lowercase() ?: return false
      return ALLOWED_DOMAINS.any { d -> host == d || host.endsWith(".$d") }
    }
  }
}

private class CompanionWebPlatformView(
  context: Context,
  initUrl: String,
  private val eventChannel: MethodChannel,
  private val isOptIn: () -> Boolean,
  onCreated: (WebView) -> Unit,
) : PlatformView {
  private val webView: WebView = WebView(context)
  private val mainHandler = Handler(Looper.getMainLooper())
  private var pageEnteredMs: Long = System.currentTimeMillis()
  private var lastUrl: String = initUrl
  private var lastScrollEmitMs: Long = 0L

  init {
    setupWebView(initUrl)
    onCreated(webView)
  }

  @SuppressLint("SetJavaScriptEnabled")
  private fun setupWebView(initUrl: String) {
    webView.settings.javaScriptEnabled = true
    webView.settings.domStorageEnabled = true
    webView.settings.allowFileAccess = false
    webView.settings.allowContentAccess = false
    webView.webViewClient = object : WebViewClient() {
      override fun shouldOverrideUrlLoading(view: WebView?, request: WebResourceRequest?): Boolean {
        val next = request?.url?.toString() ?: return true
        return !CompanionWebViewFactory.isAllowedUrl(next)
      }

      override fun onPageFinished(view: WebView?, url: String?) {
        val now = System.currentTimeMillis()
        val dwell = (now - pageEnteredMs).coerceAtLeast(300L)
        val u = url ?: lastUrl
        val title = view?.title ?: "Design Reference"
        pageEnteredMs = now
        lastUrl = u
        emitEvent(u, title, dwell.toInt(), approved = false, tags = inferTags("$u $title"))
      }
    }

    webView.setOnScrollChangeListener { _, _, _, _, _ ->
      val now = System.currentTimeMillis()
      if (now - lastScrollEmitMs < 4800L) return@setOnScrollChangeListener
      lastScrollEmitMs = now
      val dwell = (now - pageEnteredMs).coerceAtLeast(500L)
      val title = webView.title ?: "Scroll Inspect"
      emitEvent(lastUrl, title, dwell.toInt(), approved = false, tags = inferTags("$lastUrl $title"))
    }

    webView.setOnLongClickListener {
      val hit = webView.hitTestResult
      if (hit.type == WebView.HitTestResult.IMAGE_TYPE ||
        hit.type == WebView.HitTestResult.SRC_IMAGE_ANCHOR_TYPE
      ) {
        val imgSrc = hit.extra ?: lastUrl
        emitEvent(lastUrl, imgSrc, 6500, approved = true, tags = inferTags("$imgSrc ${webView.title ?: ""}"))
      }
      false
    }

    webView.loadUrl(initUrl)
  }

  private fun emitEvent(url: String, title: String, dwellMs: Int, approved: Boolean, tags: List<String>) {
    if (!isOptIn()) return
    val host = runCatching { Uri.parse(url).host ?: "" }.getOrDefault("").lowercase()
    if (!CompanionWebViewFactory.isAllowedUrl(url)) return
    mainHandler.post {
      eventChannel.invokeMethod(
        "onCompanionBrowserEvent",
        mapOf(
          "domain" to host,
          "itemTitle" to title.take(120),
          "dwellMs" to dwellMs,
          "userApprovedDownload" to approved,
          "styleTags" to tags,
        ),
      )
    }
  }

  private fun inferTags(text: String): List<String> {
    val l = text.lowercase()
    val out = mutableListOf<String>()
    if (l.contains("glass") || l.contains("frost")) out.add("frosted_glass")
    if (l.contains("border") || l.contains("card")) out.add("card_border")
    if (l.contains("neon") || l.contains("lime")) out.add("neon_lime")
    if (l.contains("dark") || l.contains("graphite")) out.add("dark_graphite")
    if (l.contains("flutter")) out.add("flutter_ui")
    if (out.isEmpty()) out.add("visual_ref")
    return out
  }

  override fun getView(): View = webView

  override fun dispose() {
    webView.destroy()
  }
}
