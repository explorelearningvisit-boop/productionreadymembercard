package com.badgym.runner_hud

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.app.AlertDialog
import android.app.DownloadManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.inputmethod.EditorInfo
import android.webkit.CookieManager
import android.webkit.JavascriptInterface
import android.webkit.PermissionRequest
import android.webkit.URLUtil
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.HorizontalScrollView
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
    private val onBridgeAction: (String, String) -> Unit = { _, _ -> },
) {
    private val panes = LinkedHashMap<String, PaneViews>()
    private var currentTab: String = MainActivity.TAB_HUD
    private val mainHandler = Handler(Looper.getMainLooper())
    private val bridgeExecutor = java.util.concurrent.Executors.newSingleThreadExecutor()
    @Volatile private var bridgeRunning = false

    data class PaneViews(
        val root: LinearLayout,
        val topBar: LinearLayout,
        val webView: WebView,
        val progress: ProgressBar,
        val urlBar: EditText,
        val urlSupplier: () -> String,
        var loadedOnce: Boolean = false,
    )

    private fun dp(v: Int): Int =
        TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v.toFloat(), activity.resources.displayMetrics).toInt()

    fun attachPanes(container: FrameLayout) {
        try {
            WebView.setWebContentsDebuggingEnabled(true)
        } catch (_: Throwable) {
        }
        registerPane(
            key = MainActivity.TAB_ANTIGEM,
            label = "AntiGem Cloud Studio (:443)",
            container = container,
            urlSupplier = { prefs.antigemWebUrl() },
        )
        registerPane(
            key = MainActivity.TAB_BROWSER,
            label = "Power Browser & Cloud Chrome",
            container = container,
            urlSupplier = {
                prefs.browserLastUrl.takeIf { it.startsWith("http") && !it.contains(":10000") }
                    ?: "https://www.google.com/"
            },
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
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(Color.parseColor("#0B0F17"))
            setPadding(dp(8), dp(6), dp(8), dp(6))
        }

        val navRow = LinearLayout(activity).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        val backBtn = makeTopChip("←", "#1E293B", "#E2E8F0") {
            panes[key]?.webView?.let { if (it.canGoBack()) it.goBack() }
        }
        val fwdBtn = makeTopChip("→", "#1E293B", "#E2E8F0") {
            panes[key]?.webView?.let { if (it.canGoForward()) it.goForward() }
        }
        val urlBar = EditText(activity).apply {
            setText(urlSupplier())
            hint = "URL or Google search..."
            textSize = 11.5f
            setSingleLine(true)
            imeOptions = EditorInfo.IME_ACTION_GO
            setTextColor(Color.parseColor("#F8FAFC"))
            setHintTextColor(Color.parseColor("#64748B"))
            setPadding(dp(8), dp(5), dp(8), dp(5))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#161B22"))
                setStroke(dp(1), Color.parseColor("#334155"))
                cornerRadius = dp(8).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
                marginStart = dp(4)
                marginEnd = dp(4)
            }
        }
        fun navigateFromBar() {
            val target = HudPrefs.normalizeBrowserUrl(urlBar.text.toString())
            urlBar.setText(target)
            panes[key]?.webView?.loadUrl(target)
        }
        urlBar.setOnEditorActionListener { _, actionId, _ ->
            if (actionId == EditorInfo.IME_ACTION_GO || actionId == EditorInfo.IME_ACTION_DONE) {
                navigateFromBar()
                true
            } else false
        }
        val goBtn = makeTopChip("Go", "#1F3315", "#A3E635") { navigateFromBar() }
        val reloadBtn = makeTopChip("↻", "#1E293B", "#A3E635") {
            panes[key]?.webView?.let { wv ->
                if (wv.url.isNullOrBlank()) wv.loadUrl(urlSupplier()) else wv.reload()
            }
        }
        lateinit var uaChip: TextView
        uaChip = makeTopChip(if (prefs.desktopModeBrowser) "🖥" else "📱", "#1E293B", "#93C5FD") {
            prefs.desktopModeBrowser = !prefs.desktopModeBrowser
            uaChip.text = if (prefs.desktopModeBrowser) "🖥" else "📱"
            panes[key]?.webView?.let { wv ->
                applyUserAgent(wv)
                wv.reload()
            }
            Toast.makeText(
                activity,
                if (prefs.desktopModeBrowser) "Desktop Mode ON" else "Mobile Mode ON",
                Toast.LENGTH_SHORT,
            ).show()
        }
        navRow.addView(backBtn)
        navRow.addView(fwdBtn)
        navRow.addView(urlBar)
        navRow.addView(goBtn)
        navRow.addView(reloadBtn)
        navRow.addView(uaChip)

        val quickScroll = HorizontalScrollView(activity).apply {
            isHorizontalScrollBarEnabled = false
            setPadding(0, dp(5), 0, 0)
        }
        val quickRow = LinearLayout(activity).apply { orientation = LinearLayout.HORIZONTAL }
        quickRow.addView(makeTopChip("AntiGem", "#1E1B4B", "#C4B5FD") {
            panes[key]?.webView?.loadUrl(prefs.antigemWebUrl())
        })
        quickRow.addView(makeTopChip("GitHub", "#1F2937", "#E2E8F0") {
            panes[key]?.webView?.loadUrl("https://github.com/codespaces")
        })
        quickRow.addView(makeTopChip("Chrome :10000", "#281D12", "#FCD34D") {
            panes[key]?.webView?.loadUrl(prefs.ubuntuDesktopUrl())
        })
        quickRow.addView(makeTopChip("Google", "#0F172A", "#93C5FD") {
            panes[key]?.webView?.loadUrl("https://www.google.com/")
        })
        quickRow.addView(makeTopChip("🧩 Scripts", "#172554", "#7DD3FC") {
            openUserscriptDialog(panes[key]?.webView)
        })
        quickScroll.addView(quickRow)

        topBar.addView(navRow)
        topBar.addView(quickScroll)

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
        webView.addJavascriptInterface(StudioJsBridge(), "CloudStudioBridge")
        configureWebView(key, webView, progressBar, urlBar)

        topBar.visibility = View.GONE
        root.addView(topBar)
        root.addView(progressBar)
        root.addView(webView)
        container.addView(root)

        panes[key] = PaneViews(root, topBar, webView, progressBar, urlBar, urlSupplier)
    }

    private fun applyUserAgent(wv: WebView) {
        wv.settings.userAgentString = if (prefs.desktopModeBrowser) {
            "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
        } else {
            null
        }
    }

    private fun openUserscriptDialog(wv: WebView?) {
        val box = EditText(activity).apply {
            setText(prefs.browserUserscript)
            hint = "// Custom JS extension (runs on every page load)\n// e.g. document.body.style.zoom='1.05';"
            minLines = 5
            maxLines = 10
            textSize = 12f
        }
        AlertDialog.Builder(activity)
            .setTitle("Browser Extensions / Userscript JS")
            .setView(box)
            .setPositiveButton("Save & Run") { _, _ ->
                val js = box.text.toString()
                prefs.browserUserscript = js
                if (js.isNotBlank()) wv?.evaluateJavascript(js, null)
                Toast.makeText(activity, "Userscript saved permanently ✓", Toast.LENGTH_SHORT).show()
            }
            .setNeutralButton("Clear") { _, _ ->
                prefs.browserUserscript = ""
                Toast.makeText(activity, "Userscript cleared", Toast.LENGTH_SHORT).show()
            }
            .setNegativeButton("Cancel", null)
            .show()
    }

    fun setChromeVisible(visible: Boolean) {
        for (pv in panes.values) {
            pv.topBar.visibility = if (visible) View.VISIBLE else View.GONE
        }
    }

    fun startRemoteBridge() {
        if (bridgeRunning) return
        bridgeRunning = true
        bridgeExecutor.execute {
            while (bridgeRunning) {
                try {
                    val activeTab = currentTab
                    val base = prefs.monitorHealthBaseUrl().trimEnd('/')
                    val tok = prefs.monitorToken.trim()
                    if (activeTab != MainActivity.TAB_HUD && base.isNotBlank() && tok.isNotBlank()) {
                        val conn = (java.net.URL("$base/api/webview/next-cmd").openConnection() as java.net.HttpURLConnection).apply {
                            requestMethod = "GET"
                            connectTimeout = 2500
                            readTimeout = 2500
                            setRequestProperty("Authorization", "Bearer $tok")
                        }
                        val code = conn.responseCode
                        val body = if (code == 200) conn.inputStream.bufferedReader().use { it.readText() } else ""
                        conn.disconnect()
                        if (body.isNotBlank()) {
                            val cmd = org.json.JSONObject(body).optJSONObject("cmd")
                            if (cmd != null) {
                                handleRemoteCmd(base, tok, cmd)
                            }
                        }
                    }
                } catch (_: Throwable) {
                }
                try {
                    Thread.sleep(1500L)
                } catch (_: InterruptedException) {
                    break
                }
            }
        }
    }

    private fun postRemoteResult(base: String, tok: String, id: String, ok: Boolean, result: String?, error: String?) {
        bridgeExecutor.execute {
            try {
                val payload = org.json.JSONObject().apply {
                    put("id", id)
                    put("ok", ok)
                    if (result != null) put("result", result)
                    if (error != null) put("error", error)
                }.toString()
                val conn = (java.net.URL("$base/api/webview/result").openConnection() as java.net.HttpURLConnection).apply {
                    requestMethod = "POST"
                    doOutput = true
                    connectTimeout = 3000
                    readTimeout = 3000
                    setRequestProperty("Authorization", "Bearer $tok")
                    setRequestProperty("Content-Type", "application/json")
                }
                conn.outputStream.use { it.write(payload.toByteArray(Charsets.UTF_8)) }
                conn.responseCode
                conn.disconnect()
            } catch (_: Throwable) {
            }
        }
    }

    private fun handleRemoteCmd(base: String, tok: String, cmd: org.json.JSONObject) {
        val id = cmd.optString("id")
        val action = cmd.optString("action")
        mainHandler.post {
            val targetKey = cmd.optString("tab").takeIf { panes.containsKey(it) } ?: currentTab
            val pv = panes[targetKey] ?: panes[MainActivity.TAB_ANTIGEM]
            if (pv == null) {
                postRemoteResult(base, tok, id, false, null, "No WebView active")
                return@post
            }
            when (action) {
                "open_url" -> {
                    val u = cmd.optString("url")
                    openUrlInTab(targetKey, u)
                    postRemoteResult(base, tok, id, true, "Loaded $u", null)
                }
                "eval_js" -> {
                    val js = cmd.optString("script")
                    pv.webView.evaluateJavascript(js) { res ->
                        postRemoteResult(base, tok, id, true, res ?: "null", null)
                    }
                }
                "dom_snapshot" -> {
                    val snapJs = """
                        (function(){
                          var btns = [].slice.call(document.querySelectorAll('button,a,[role=button]')).slice(0,25).map(function(e){
                            return (e.innerText||'').trim().slice(0,40);
                          }).filter(Boolean);
                          return JSON.stringify({url:location.href,title:document.title,buttons:btns,text:(document.body&&document.body.innerText||'').slice(0,1500)});
                        })()
                    """.trimIndent()
                    pv.webView.evaluateJavascript(snapJs) { res ->
                        postRemoteResult(base, tok, id, true, res ?: "{}", null)
                    }
                }
                "click_selector" -> {
                    val sel = cmd.optString("selector").replace("'", "\\'")
                    val clickJs = """
                        (function(){
                          var el = document.querySelector('$sel');
                          if(!el) return JSON.stringify({clicked:false,reason:'not_found'});
                          var r = el.getBoundingClientRect();
                          var dot = document.getElementById('__bg_mcp_cursor') || (function(){
                            var d = document.createElement('div');
                            d.id = '__bg_mcp_cursor';
                            d.style.cssText = 'position:fixed;width:18px;height:18px;border-radius:50%;background:#A3E635;border:2px solid #0B1106;box-shadow:0 0 12px #A3E635;z-index:2147483647;pointer-events:none;transition:all 0.25s ease;';
                            document.body.appendChild(d);
                            return d;
                          })();
                          dot.style.left = (r.left + r.width/2 - 9) + 'px';
                          dot.style.top = (r.top + r.height/2 - 9) + 'px';
                          setTimeout(function(){ el.click(); }, 180);
                          return JSON.stringify({clicked:true,text:(el.innerText||'').trim().slice(0,50)});
                        })()
                    """.trimIndent()
                    pv.webView.evaluateJavascript(clickJs) { res ->
                        postRemoteResult(base, tok, id, true, res ?: "{}", null)
                    }
                }
                "extract_styles" -> {
                    val styleJs = """
                        (function(){
                          var kfs = [];
                          for (var s = 0; s < document.styleSheets.length; s++) {
                            try {
                              var rules = document.styleSheets[s].cssRules || [];
                              for (var r = 0; r < rules.length; r++) {
                                if (rules[r].type === 7 && kfs.length < 25) kfs.push(rules[r].cssText.slice(0, 300));
                              }
                            } catch(e) {}
                          }
                          var csRoot = getComputedStyle(document.documentElement);
                          var csBody = getComputedStyle(document.body || document.documentElement);
                          var animated = [].slice.call(document.querySelectorAll('*')).filter(function(el){
                            var cs = getComputedStyle(el);
                            return (cs.animationName && cs.animationName !== 'none') || (cs.transitionDuration && cs.transitionDuration !== '0s');
                          }).slice(0, 20).map(function(el){
                            var cs = getComputedStyle(el);
                            return {tag:el.tagName, cls:String(el.className||'').slice(0,40), anim:cs.animationName, trans:cs.transitionDuration};
                          });
                          return JSON.stringify({
                            url: location.href,
                            title: document.title,
                            fontFamily: csBody.fontFamily,
                            bgColor: csBody.backgroundColor,
                            textColor: csBody.color,
                            keyframes: kfs,
                            animatedNodes: animated,
                            bodyText: (document.body && document.body.innerText || '').slice(0, 1200)
                          });
                        })()
                    """.trimIndent()
                    pv.webView.evaluateJavascript(styleJs) { res ->
                        postRemoteResult(base, tok, id, true, res ?: "{}", null)
                    }
                }
                else -> postRemoteResult(base, tok, id, false, null, "Unknown action $action")
            }
        }
    }

    @SuppressLint("SetJavaScriptEnabled")
    private fun configureWebView(paneKey: String, wv: WebView, progressBar: ProgressBar, urlBar: EditText) {
        val cm = CookieManager.getInstance()
        cm.setAcceptCookie(true)
        cm.setAcceptThirdPartyCookies(wv, true)

        wv.settings.apply {
            javaScriptEnabled = true
            domStorageEnabled = true
            databaseEnabled = true
            cacheMode = WebSettings.LOAD_DEFAULT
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
        applyUserAgent(wv)

        wv.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean {
                val url = request.url.toString()
                if (url.startsWith("http://") || url.startsWith("https://")) {
                    // Keep EVERY login/OAuth/website inside the in-app persistent WebView
                    return false
                }
                try {
                    activity.startActivity(Intent(Intent.ACTION_VIEW, request.url))
                } catch (_: Throwable) {
                }
                return true
            }

            override fun onPageFinished(view: WebView?, url: String?) {
                super.onPageFinished(view, url)
                try {
                    CookieManager.getInstance().flush()
                } catch (_: Throwable) {
                }
                if (!url.isNullOrBlank() && url.startsWith("http")) {
                    urlBar.setText(url)
                    if (paneKey == MainActivity.TAB_BROWSER) {
                        prefs.browserLastUrl = url
                    }
                }
                val us = prefs.browserUserscript
                if (us.isNotBlank()) {
                    view?.evaluateJavascript(us, null)
                }
                if (paneKey == MainActivity.TAB_ANTIGEM) {
                    view?.evaluateJavascript(
                        """
                        (function(){
                          if(window.__bgSwUpd4) return;
                          window.__bgSwUpd4 = 1;
                          if('caches' in window){
                            caches.keys().then(function(ks){
                              var old = ks.filter(function(k){ return k.indexOf('badgym-agweb')===0 && k.indexOf('-v4')<0; });
                              if(old.length){
                                Promise.all(old.map(function(k){ return caches.delete(k); })).then(function(){
                                  navigator.serviceWorker && navigator.serviceWorker.getRegistrations().then(function(rs){
                                    Promise.all(rs.map(function(r){ return r.unregister(); })).then(function(){ location.reload(); });
                                  });
                                });
                              }
                            });
                          }
                        })();
                        """.trimIndent(),
                        null,
                    )
                }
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
        bridgeRunning = false
        try {
            CookieManager.getInstance().flush()
        } catch (_: Throwable) {
        }
        for (pv in panes.values) {
            try {
                pv.webView.stopLoading()
                pv.webView.destroy()
            } catch (_: Throwable) {
            }
        }
        panes.clear()
    }

    fun hotReloadAll() {
        activity.runOnUiThread {
            for (pv in panes.values) {
                if (pv.loadedOnce) {
                    pv.webView.reload()
                }
            }
            Toast.makeText(activity, "Hot Reloaded Cloud UIs ⚡", Toast.LENGTH_SHORT).show()
        }
    }

    inner class StudioJsBridge {
        @JavascriptInterface
        fun openTab(tab: String) {
            activity.runOnUiThread { onBridgeAction("open_tab", tab) }
        }

        @JavascriptInterface
        fun toggleFloatingHud() {
            activity.runOnUiThread { onBridgeAction("toggle_hud", "") }
        }

        @JavascriptInterface
        fun setThemePreset(themeId: String) {
            activity.runOnUiThread { onBridgeAction("set_theme", themeId) }
        }

        @JavascriptInterface
        fun hotReload() {
            hotReloadAll()
        }

        @JavascriptInterface
        fun getAppVersion(): String {
            val (name, code) = HudPrefs.readAppVersion(activity)
            return HudPrefs.formatVersionBadge(name, code)
        }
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
