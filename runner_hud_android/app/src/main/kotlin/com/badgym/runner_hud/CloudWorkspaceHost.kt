package com.badgym.runner_hud

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.app.DownloadManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Environment
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.webkit.CookieManager
import android.webkit.PermissionRequest
import android.webkit.URLUtil
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.TextView
import android.widget.Toast

/**
 * Embedded full-screen WebView host inside BAD GYM Runner HUD so Cloud AntiGem (:443),
 * Cloud Chromium Browser (:10000), and Cloud Monitor (:8443) run natively inside the HUD app
 * with full file/image picker, voice mic capture, downloads, zoom, and instant tab switching.
 */
class CloudWorkspaceHost(
    private val activity: Activity,
    private val prefs: HudPrefs,
    private val onLaunchFileChooser: (ValueCallback<Array<Uri>>, Intent) -> Unit,
    private val onRequestAudioPerm: () -> Unit,
) {
    private val panes = LinkedHashMap<String, PaneViews>()
    private var currentTab: String = MainActivity.TAB_HUD

    data class PaneViews(
        val root: LinearLayout,
        val webView: WebView,
        val progress: ProgressBar,
        val titleLabel: TextView,
        val urlSupplier: () -> String,
        var loadedOnce: Boolean = false,
    )

    private fun dp(v: Int): Int =
        TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v.toFloat(), activity.resources.displayMetrics).toInt()

    fun attachPanes(container: FrameLayout) {
        registerPane(
            key = MainActivity.TAB_ANTIGEM,
            label = "AntiGem Cloud Studio (:443)",
            container = container,
            urlSupplier = { prefs.antigemWebUrl() },
        )
        registerPane(
            key = MainActivity.TAB_BROWSER,
            label = "Cloud Chromium Browser (:10000)",
            container = container,
            urlSupplier = { prefs.ubuntuDesktopUrl() },
        )
        registerPane(
            key = MainActivity.TAB_MONITOR,
            label = "Workstation Monitor & Voice (:8443)",
            container = container,
            urlSupplier = { prefs.monitorWebUrl() },
        )
    }

    @SuppressLint("SetJavaScriptEnabled")
    private fun registerPane(
        key: String,
        label: String,
        container: FrameLayout,
        urlSupplier: () -> String,
    ) {
        val root = LinearLayout(activity).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(Color.parseColor("#0D1117"))
            visibility = View.GONE
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT,
            )
        }

        val topBar = LinearLayout(activity).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setBackgroundColor(Color.parseColor("#0B0F17"))
            setPadding(dp(8), dp(6), dp(8), dp(6))
        }

        val backBtn = makeTopChip("←", "#1E293B", "#E2E8F0") {
            val pv = panes[key]
            if (pv != null && pv.webView.canGoBack()) pv.webView.goBack()
        }
        val titleTv = TextView(activity).apply {
            text = label
            textSize = 12f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor("#E2E8F0"))
            maxLines = 1
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
                marginStart = dp(6)
                marginEnd = dp(6)
            }
        }
        val reloadBtn = makeTopChip("↻", "#1E293B", "#A3E635") {
            panes[key]?.let { it.webView.loadUrl(it.urlSupplier()) }
        }
        val cacheBtn = makeTopChip("Sync", "#172554", "#93C5FD") {
            panes[key]?.let {
                it.webView.clearCache(true)
                it.webView.loadUrl(it.urlSupplier())
                Toast.makeText(activity, "Cache cleared & reloading...", Toast.LENGTH_SHORT).show()
            }
        }
        val ghBtn = makeTopChip("GitHub", "#1F2937", "#E2E8F0") {
            panes[key]?.let { it.webView.loadUrl("https://github.com/codespaces") }
        }
        val agBtn = makeTopChip("AntiGem", "#1E1B4B", "#C4B5FD") {
            panes[key]?.let { it.webView.loadUrl(prefs.antigemWebUrl()) }
        }
        topBar.addView(backBtn)
        topBar.addView(titleTv)
        topBar.addView(reloadBtn)
        topBar.addView(cacheBtn)
        if (key == MainActivity.TAB_BROWSER) {
            topBar.addView(ghBtn)
            topBar.addView(agBtn)
        }

        val progressBar = ProgressBar(activity, null, android.R.attr.progressBarStyleHorizontal).apply {
            max = 100
            progress = 0
            visibility = View.GONE
            layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(3))
        }

        val webView = WebView(activity).apply {
            layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f)
            setBackgroundColor(Color.parseColor("#111217"))
        }
        configureWebView(webView, progressBar)

        root.addView(topBar)
        root.addView(progressBar)
        root.addView(webView)
        container.addView(root)

        panes[key] = PaneViews(root, webView, progressBar, titleTv, urlSupplier)
    }

    @SuppressLint("SetJavaScriptEnabled")
    private fun configureWebView(wv: WebView, progressBar: ProgressBar) {
        val cm = CookieManager.getInstance()
        cm.setAcceptCookie(true)
        cm.setAcceptThirdPartyCookies(wv, true)

        wv.settings.apply {
            javaScriptEnabled = true
            domStorageEnabled = true
            databaseEnabled = true
            allowFileAccess = true
            allowContentAccess = true
            mediaPlaybackRequiresUserGesture = false
            mixedContentMode = WebSettings.MIXED_CONTENT_COMPATIBILITY_MODE
            setSupportZoom(true)
            builtInZoomControls = true
            displayZoomControls = false
            useWideViewPort = true
            loadWithOverviewMode = true
        }

        wv.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean {
                val url = request.url.toString()
                val host = request.url.host.orEmpty()
                val keepInside = host.endsWith(".ts.net") ||
                    host.endsWith(".github.dev") ||
                    host.startsWith("100.") ||
                    host == "127.0.0.1" ||
                    host == "github.com" ||
                    host.endsWith(".github.io")
                if (keepInside || !url.startsWith("http")) {
                    return false
                }
                try {
                    activity.startActivity(Intent(Intent.ACTION_VIEW, request.url))
                } catch (_: Throwable) {
                }
                return true
            }
        }

        wv.webChromeClient = object : WebChromeClient() {
            override fun onProgressChanged(view: WebView?, newProgress: Int) {
                if (newProgress in 1..99) {
                    progressBar.visibility = View.VISIBLE
                    progressBar.progress = newProgress
                } else {
                    progressBar.visibility = View.GONE
                }
            }

            override fun onPermissionRequest(request: PermissionRequest?) {
                if (request == null) return
                val hasAudio = activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED
                if (!hasAudio && request.resources.contains(PermissionRequest.RESOURCE_AUDIO_CAPTURE)) {
                    onRequestAudioPerm()
                }
                activity.runOnUiThread {
                    try {
                        request.grant(request.resources)
                    } catch (_: Throwable) {
                    }
                }
            }

            override fun onShowFileChooser(
                webView: WebView?,
                filePathCallback: ValueCallback<Array<Uri>>?,
                fileChooserParams: FileChooserParams?,
            ): Boolean {
                if (filePathCallback == null) return false
                val intent = try {
                    (fileChooserParams?.createIntent() ?: Intent(Intent.ACTION_GET_CONTENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "*/*"
                    }).apply {
                        putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
                    }
                } catch (_: Throwable) {
                    Intent(Intent.ACTION_GET_CONTENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "*/*"
                        putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
                    }
                }
                onLaunchFileChooser(filePathCallback, intent)
                return true
            }
        }

        wv.setDownloadListener { url, userAgent, contentDisposition, mimetype, _ ->
            try {
                val req = DownloadManager.Request(Uri.parse(url)).apply {
                    setMimeType(mimetype)
                    addRequestHeader("User-Agent", userAgent)
                    val filename = URLUtil.guessFileName(url, contentDisposition, mimetype)
                    setTitle(filename)
                    setDescription("Downloading from BAD GYM Cloud...")
                    setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                    setDestinationInExternalPublicDir(Environment.DIRECTORY_DOWNLOADS, filename)
                }
                val dm = activity.getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
                dm.enqueue(req)
                Toast.makeText(activity, "Downloading to Downloads...", Toast.LENGTH_SHORT).show()
            } catch (_: Throwable) {
                try {
                    activity.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                } catch (_: Throwable) {
                }
            }
        }
    }

    fun showTab(tab: String, forceReload: Boolean = false) {
        currentTab = tab
        for ((key, pv) in panes) {
            val active = key == tab
            pv.root.visibility = if (active) View.VISIBLE else View.GONE
            if (active && (!pv.loadedOnce || forceReload)) {
                pv.loadedOnce = true
                pv.webView.loadUrl(pv.urlSupplier())
            }
        }
    }

    fun openUrlInTab(tab: String, url: String) {
        currentTab = tab
        for ((key, pv) in panes) {
            val active = key == tab
            pv.root.visibility = if (active) View.VISIBLE else View.GONE
            if (active) {
                pv.loadedOnce = true
                pv.webView.loadUrl(url)
            }
        }
    }

    fun reloadAllLoaded() {
        for (pv in panes.values) {
            if (pv.loadedOnce) {
                pv.webView.loadUrl(pv.urlSupplier())
            }
        }
    }

    fun handleBackPressed(): Boolean {
        val pv = panes[currentTab] ?: return false
        if (pv.webView.canGoBack()) {
            pv.webView.goBack()
            return true
        }
        return false
    }

    fun destroyAll() {
        for (pv in panes.values) {
            try {
                pv.webView.stopLoading()
                pv.webView.destroy()
            } catch (_: Throwable) {
            }
        }
        panes.clear()
    }

    private fun makeTopChip(label: String, bgHex: String, fgHex: String, onClick: () -> Unit): TextView {
        return TextView(activity).apply {
            text = label
            textSize = 11f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor(fgHex))
            setPadding(dp(9), dp(5), dp(9), dp(5))
            background = GradientDrawable().apply {
                setColor(Color.parseColor(bgHex))
                cornerRadius = dp(8).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { marginEnd = dp(4) }
            setOnClickListener { onClick() }
        }
    }
}
