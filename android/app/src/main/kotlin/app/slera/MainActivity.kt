package app.slera

import android.content.Context
import android.media.AudioManager
import android.provider.Settings
import android.speech.tts.TextToSpeech
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity(), TextToSpeech.OnInitListener {
    private val channelName = "slera/cooking_voice_guide"
    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var pendingSpeech: Map<String, Any?>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "speak" -> {
                    val args = call.arguments as? Map<*, *> ?: emptyMap<Any, Any>()
                    val text = args["text"] as? String ?: ""
                    val languageCode = args["languageCode"] as? String ?: "en"
                    val speechRate = (args["speechRate"] as? Number)?.toFloat() ?: 1.0f
                    val interrupt = args["interrupt"] as? Boolean ?: true
                    speak(text, languageCode, speechRate, interrupt)
                    result.success(null)
                }
                "stop" -> {
                    tts?.stop()
                    pendingSpeech = null
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "slera/screen_security"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "enableSecureScreen" -> {
                    window.addFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE)
                    result.success(true)
                }
                "disableSecureScreen" -> {
                    window.clearFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "slera/audio_device"
        ).setMethodCallHandler { call, result ->
            val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            when (call.method) {
                "canPlaySoundEffects" -> {
                    if (audioManager == null) {
                        result.success(true)
                        return@setMethodCallHandler
                    }
                    val ringerNormal = audioManager.ringerMode == AudioManager.RINGER_MODE_NORMAL
                    val systemSfxEnabled = Settings.System.getInt(
                        contentResolver,
                        Settings.System.SOUND_EFFECTS_ENABLED,
                        1
                    ) != 0
                    val systemVolume = audioManager.getStreamVolume(AudioManager.STREAM_SYSTEM)
                    result.success(ringerNormal && systemSfxEnabled && systemVolume > 0)
                }
                "canPlayAlarm" -> {
                    if (audioManager == null) {
                        result.success(true)
                        return@setMethodCallHandler
                    }
                    val alarmVolume = audioManager.getStreamVolume(AudioManager.STREAM_ALARM)
                    result.success(alarmVolume > 0)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onInit(status: Int) {
        ttsReady = status == TextToSpeech.SUCCESS
        pendingSpeech?.let {
            pendingSpeech = null
            speak(
                it["text"] as? String ?: "",
                it["languageCode"] as? String ?: "en",
                (it["speechRate"] as? Number)?.toFloat() ?: 1.0f,
                it["interrupt"] as? Boolean ?: true
            )
        }
    }

    private fun speak(text: String, languageCode: String, speechRate: Float, interrupt: Boolean) {
        if (text.isBlank()) return
        if (tts == null) {
            pendingSpeech = mapOf(
                "text" to text,
                "languageCode" to languageCode,
                "speechRate" to speechRate,
                "interrupt" to interrupt
            )
            tts = TextToSpeech(this, this)
            return
        }
        if (!ttsReady) {
            pendingSpeech = mapOf(
                "text" to text,
                "languageCode" to languageCode,
                "speechRate" to speechRate,
                "interrupt" to interrupt
            )
            return
        }
        val locale = if (languageCode.lowercase(Locale.ROOT).startsWith("id")) {
            Locale("id", "ID")
        } else {
            Locale.US
        }
        tts?.language = locale
        tts?.setSpeechRate(speechRate.coerceIn(0.6f, 1.4f))
        val queueMode = if (interrupt) TextToSpeech.QUEUE_FLUSH else TextToSpeech.QUEUE_ADD
        tts?.speak(text, queueMode, null, "slera_cooking_voice")
    }

    override fun onDestroy() {
        tts?.stop()
        tts?.shutdown()
        tts = null
        super.onDestroy()
    }
}
