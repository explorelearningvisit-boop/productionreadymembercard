package com.voicenet.bridge

import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.Typeface
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import android.graphics.drawable.GradientDrawable

class MainActivity : Activity() {
    private val queue = PacketQueue()
    private lateinit var internetValue: TextView
    private lateinit var queueValue: TextView
    private lateinit var activityValue: TextView
    private var networkCallback: ConnectivityManager.NetworkCallback? = null
    private val audioTransport = AudioTransport()
    private var nextSequence = 1
    private lateinit var audioValue: TextView
    private lateinit var listenButton: Button

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(buildScreen())
        refreshNetworkStatus()
    }

    override fun onStart() {
        super.onStart()
        registerNetworkCallback()
    }

    override fun onStop() {
        networkCallback?.let { (getSystemService(CONNECTIVITY_SERVICE) as ConnectivityManager).unregisterNetworkCallback(it) }
        networkCallback = null
        super.onStop()
    }

    private fun buildScreen(): View {
        val scroll = ScrollView(this).apply { setBackgroundColor(Color.rgb(244, 247, 244)) }
        val content = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(20), dp(18), dp(20), dp(28))
        }
        scroll.addView(content)

        content.addView(label("VoiceNet Bridge", 28f, Color.rgb(24, 49, 46), true))
        content.addView(label("Experimental voice-bearer internet tunnel", 14f, Color.rgb(91, 112, 107), false))
        content.addView(space(18))

        content.addView(card("RESEARCH BOUNDARY", "This app cannot access the protected internal cellular call stream. It can only test an audible speaker/microphone side-channel during a user-started call; no carrier interception or general IP tunnel is enabled.", Color.rgb(255, 242, 219)))
        content.addView(space(12))

        val status = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        status.addView(statusCard("Internet connectivity", "Checking…").also { internetValue = it.second }.first)
        status.addView(statusCard("Gateway", "Not configured").also { activityValue = it.second }.first)
        status.addView(statusCard("Voice transport", "Controlled audio experiment only").first)
        content.addView(status)
        content.addView(space(12))

        val stats = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        stats.addView(stat("UPLOAD", "0 B").first, weightParams())
        stats.addView(stat("DOWNLOAD", "0 B").first, weightParams())
        stats.addView(stat("QUEUE", "0").also { queueValue = it.second }.first, weightParams())
        content.addView(stats)
        content.addView(space(12))

        content.addView(label("MESSAGE CONSOLE", 12f, Color.rgb(91, 112, 107), true))
        val message = EditText(this).apply {
            hint = "Type a small control message"
            minLines = 2
            setPadding(dp(14), dp(12), dp(14), dp(12))
            background = rounded(Color.WHITE, 14)
        }
        content.addView(message, LinearLayout.LayoutParams(-1, dp(80)).apply { topMargin = dp(7) })
        val enqueue = Button(this).apply {
            text = "Queue priority 1 packet"
            setOnClickListener {
                val text = message.text.toString().trim()
                if (text.isNotEmpty()) {
                    queue.offer(BridgePacket(text, priority = 1))
                    message.text.clear()
                    queueValue.text = queue.size().toString()
                    activityValue.text = "Queued locally · gateway not configured"
                }
            }
        }
        content.addView(enqueue, LinearLayout.LayoutParams(-1, dp(52)).apply { topMargin = dp(8) })
        content.addView(space(12))

        content.addView(label("ACOUSTIC DATA LINK", 12f, Color.rgb(91, 112, 107), true))
        audioValue = label("Idle · receiver listens first, sender waits for ACK", 14f, Color.rgb(56, 75, 71), false)
        content.addView(audioValue, LinearLayout.LayoutParams(-1, -2).apply { topMargin = dp(6) })
        val transmit = Button(this).apply {
            text = "Transmit binary text by speaker"
            setOnClickListener {
                val text = message.text.toString().trim().ifEmpty { "VNLP ping" }
                withAudioPermission { transmitAudio(text) }
            }
        }
        content.addView(transmit, LinearLayout.LayoutParams(-1, dp(52)).apply { topMargin = dp(8) })
        listenButton = Button(this).apply {
            text = "Listen for binary frame"
            setOnClickListener { withAudioPermission { listenAudio() } }
        }
        content.addView(listenButton, LinearLayout.LayoutParams(-1, dp(52)).apply { topMargin = dp(8) })
        content.addView(space(12))

        content.addView(card(
            "CALL SIDE-CHANNEL EXPERIMENT",
            "For a distant test: place a normal voice call, manually enable speakerphone on both phones, then press Listen on the receiver before Transmit on the sender. This uses audible speaker/microphone coupling through the call; it is not direct carrier-audio capture and cannot provide a transparent hotspot.",
            Color.rgb(255, 235, 226),
        ))
        val callMode = Button(this).apply {
            text = "Prepare call side-channel mode"
            setOnClickListener { prepareCallSideChannel() }
        }
        content.addView(callMode, LinearLayout.LayoutParams(-1, dp(52)).apply { topMargin = dp(8) })
        content.addView(space(12))

        content.addView(card("DIAGNOSTICS", "Packet loss: —\nLatency: —\nAdaptive rate: pending measurement\nVPN routing: scaffold only", Color.rgb(231, 243, 240)))
        content.addView(space(12))
        content.addView(label("PHASE 1 / 2", 11f, Color.rgb(91, 112, 107), true))
        content.addView(label("Binary FSK speaker/microphone transport with CRC, ACK and one retry. Call mode is a speakerphone side-channel, not direct call-audio access.", 14f, Color.rgb(56, 75, 71), false))
        return scroll
    }

    private fun statusCard(title: String, value: String): Pair<View, TextView> {
        val box = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(15), dp(12), dp(15), dp(12))
            background = rounded(Color.WHITE, 16)
        }
        box.addView(label(title, 12f, Color.rgb(91, 112, 107), true))
        val valueView = label(value, 16f, Color.rgb(24, 49, 46), false)
        box.addView(valueView, LinearLayout.LayoutParams(-1, -2).apply { topMargin = dp(4) })
        val params = LinearLayout.LayoutParams(-1, -2).apply { bottomMargin = dp(8) }
        return box.also { root -> root.layoutParams = params } to valueView
    }

    private fun stat(title: String, value: String): Pair<View, TextView> {
        val box = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(10), dp(12), dp(10), dp(12))
            background = rounded(Color.rgb(255, 251, 246), 14)
        }
        box.addView(label(title, 10f, Color.rgb(91, 112, 107), true))
        val valueView = label(value, 17f, Color.rgb(24, 49, 46), true)
        box.addView(valueView, LinearLayout.LayoutParams(-1, -2).apply { topMargin = dp(3) })
        return box to valueView
    }

    private fun card(title: String, body: String, color: Int): View = LinearLayout(this).apply {
        orientation = LinearLayout.VERTICAL
        setPadding(dp(15), dp(13), dp(15), dp(13))
        background = rounded(color, 16)
        addView(label(title, 11f, Color.rgb(70, 94, 88), true))
        addView(label(body, 14f, Color.rgb(45, 63, 59), false).apply { setLineSpacing(0f, 1.15f) }, LinearLayout.LayoutParams(-1, -2).apply { topMargin = dp(6) })
    }

    private fun label(text: String, size: Float, color: Int, bold: Boolean): TextView = TextView(this).apply {
        this.text = text
        textSize = size
        setTextColor(color)
        typeface = if (bold) Typeface.DEFAULT_BOLD else Typeface.DEFAULT
    }

    private fun rounded(color: Int, radius: Int) = GradientDrawable().apply {
        setColor(color)
        cornerRadius = dp(radius).toFloat()
    }

    private fun space(height: Int) = View(this).apply { layoutParams = LinearLayout.LayoutParams(1, dp(height)) }
    private fun weightParams() = LinearLayout.LayoutParams(0, -2, 1f).apply { marginEnd = dp(6) }
    private fun dp(value: Int): Int = (value * resources.displayMetrics.density).toInt()

    private fun registerNetworkCallback() {
        val manager = getSystemService(CONNECTIVITY_SERVICE) as ConnectivityManager
        val callback = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) = runOnUiThread { refreshNetworkStatus() }
            override fun onLost(network: Network) = runOnUiThread { refreshNetworkStatus() }
        }
        manager.registerDefaultNetworkCallback(callback)
        networkCallback = callback
    }

    private fun refreshNetworkStatus() {
        val manager = getSystemService(CONNECTIVITY_SERVICE) as ConnectivityManager
        val capabilities = manager.getNetworkCapabilities(manager.activeNetwork)
        val connected = capabilities?.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) == true
        if (::internetValue.isInitialized) internetValue.text = if (connected) "Online · Android network available" else "Offline · waiting for network"
    }

    private fun prepareCallSideChannel() {
        val audioManager = getSystemService(AUDIO_SERVICE) as AudioManager
        audioManager.mode = AudioManager.MODE_IN_COMMUNICATION
        audioTransport.setCallSideChannel(true)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val speaker = audioManager.availableCommunicationDevices.firstOrNull {
                it.type == AudioDeviceInfo.TYPE_BUILTIN_SPEAKER
            }
            val selected = speaker != null && audioManager.setCommunicationDevice(speaker)
            audioValue.text = if (selected) {
                "Call side-channel ready · speakerphone must be enabled on both phones"
            } else {
                "Call mode selected · enable speakerphone manually on both phones"
            }
        } else {
            @Suppress("DEPRECATION")
            run { audioManager.isSpeakerphoneOn = true }
            audioValue.text = "Call side-channel ready · speakerphone must be enabled on both phones"
        }
    }

    private fun withAudioPermission(action: () -> Unit) {
        if (checkSelfPermission(android.Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
            action()
        } else {
            requestPermissions(arrayOf(android.Manifest.permission.RECORD_AUDIO), 77)
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 77 && grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
            audioValue.text = "Microphone permission granted · press a transport button again"
        } else if (requestCode == 77) {
            audioValue.text = "Microphone permission denied"
        }
    }

    private fun transmitAudio(text: String) {
        val sequence = nextSequence++
        val frame = VnlpAudio.encode(text.toByteArray(Charsets.UTF_8), sequence)
        audioValue.text = "Transmitting seq=$sequence · ${text.length} chars · ${frame.size} samples"
        Thread {
            try {
                var acknowledged = false
                for (attempt in 1..2) {
                    if (attempt > 1) runOnUiThread { audioValue.text = "Retrying seq=$sequence · waiting for ACK" }
                    audioTransport.transmit(frame)
                    runOnUiThread { audioValue.text = "TX attempt $attempt complete · waiting for ACK" }
                    val response = audioTransport.listen(4_000)
                    if (response?.packetType == VnlpAudio.PACKET_ACK && response.ackSequence == sequence) {
                        acknowledged = true
                        break
                    }
                }
                runOnUiThread {
                    audioValue.text = if (acknowledged) {
                        "ACK confirmed seq=$sequence · acoustic delivery complete"
                    } else {
                        "TX sent seq=$sequence · no ACK after 1 retry"
                    }
                }
            } catch (error: Exception) {
                runOnUiThread { audioValue.text = "TX error: ${error.message ?: "audio unavailable"}" }
            }
        }.start()
    }

    private fun listenAudio() {
        listenButton.isEnabled = false
        audioValue.text = "Listening 8 seconds · place second phone speaker near this microphone"
        Thread {
            try {
                val frame = audioTransport.listen(8_000)
                runOnUiThread {
                    listenButton.isEnabled = true
                    audioValue.text = if (frame == null) {
                        "No valid VNLP frame · retry closer/louder"
                    } else if (frame.packetType == VnlpAudio.PACKET_DATA) {
                        "RX seq=${frame.sequence} priority=${frame.priority} · sending ACK"
                    } else {
                        "RX control packet type=${frame.packetType} ack=${frame.ackSequence}"
                    }
                }
                if (frame?.packetType == VnlpAudio.PACKET_DATA) {
                    val ack = VnlpAudio.encode(
                        payload = ByteArray(0),
                        sequence = frame.sequence,
                        packetType = VnlpAudio.PACKET_ACK,
                        flags = 0,
                        priority = frame.priority,
                        ackSequence = frame.sequence,
                    )
                    audioTransport.transmit(ack)
                    runOnUiThread {
                        audioValue.text = "RX seq=${frame.sequence} · ACK sent · ${frame.payload.toString(Charsets.UTF_8)}"
                    }
                }
            } catch (error: Exception) {
                runOnUiThread {
                    listenButton.isEnabled = true
                    audioValue.text = "RX error: ${error.message ?: "microphone unavailable"}"
                }
            }
        }.start()
    }
}
