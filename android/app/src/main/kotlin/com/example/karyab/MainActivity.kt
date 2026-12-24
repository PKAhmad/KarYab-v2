package com.example.karyab

import android.speech.tts.TextToSpeech
import android.speech.tts.Voice
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

// Phase 28: verified OFFLINE device text-to-speech for dynamic texts
// (generated German letter, letter explanations, job cards) when Azure
// is unavailable. Only voices installed on the phone that do not
// require network are used, and only in the requested language: if no
// such voice exists, the call reports false and nothing is spoken.
// It never silently switches to another language or a network voice.
class MainActivity : FlutterActivity() {
    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private val pending = mutableListOf<() -> Unit>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "karyab/device_tts")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasOfflineVoice" -> {
                        val locale = call.argument<String>("locale") ?: ""
                        withTts { engine ->
                            result.success(engine != null && offlineVoice(engine, locale) != null)
                        }
                    }
                    "speak" -> {
                        val text = call.argument<String>("text") ?: ""
                        val locale = call.argument<String>("locale") ?: ""
                        withTts { engine ->
                            val voice = engine?.let { offlineVoice(it, locale) }
                            if (engine == null || voice == null || text.isBlank()) {
                                result.success(false)
                            } else {
                                engine.voice = voice
                                engine.setSpeechRate(0.85f)
                                val code = engine.speak(
                                    text,
                                    TextToSpeech.QUEUE_FLUSH,
                                    null,
                                    "karyab-dynamic",
                                )
                                result.success(code == TextToSpeech.SUCCESS)
                            }
                        }
                    }
                    "stop" -> {
                        tts?.stop()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun withTts(action: (TextToSpeech?) -> Unit) {
        val existing = tts
        if (existing != null && ttsReady) {
            action(existing)
            return
        }
        pending.add { action(if (ttsReady) tts else null) }
        if (existing == null) {
            tts = TextToSpeech(applicationContext) { status ->
                ttsReady = status == TextToSpeech.SUCCESS
                val actions = pending.toList()
                pending.clear()
                actions.forEach { it() }
            }
        }
    }

    // The offline voice for the requested language, preferring an exact
    // locale match (de-DE) over a same-language one (de-AT). Network
    // voices are excluded, and a different language is never accepted.
    private fun offlineVoice(engine: TextToSpeech, localeTag: String): Voice? {
        val wanted = Locale.forLanguageTag(localeTag)
        if (wanted.language.isEmpty()) return null
        val candidates = try {
            engine.voices?.filter {
                !it.isNetworkConnectionRequired &&
                    it.locale.language == wanted.language
            } ?: emptyList()
        } catch (e: Exception) {
            emptyList()
        }
        if (candidates.isEmpty()) return null
        return candidates.firstOrNull {
            it.locale.country.equals(wanted.country, ignoreCase = true) &&
                wanted.country.isNotEmpty()
        } ?: candidates.first()
    }

    override fun onDestroy() {
        tts?.stop()
        tts?.shutdown()
        tts = null
        super.onDestroy()
    }
}
