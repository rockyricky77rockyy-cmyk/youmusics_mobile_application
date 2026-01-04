package com.onlyformusic.youmusics

import android.media.audiofx.Equalizer
import androidx.annotation.NonNull
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: AudioServiceActivity() {
    private val CHANNEL = "com.youmusics.equalizer/audio_effects"
    private var equalizer: Equalizer? = null

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "init" -> {
                    val sessionId = call.argument<Int>("sessionId") ?: 0
                    try {
                        equalizer = Equalizer(0, sessionId)
                        // CRITICAL FIX: Start DISABLED. Only enable if explicitly requested.
                        equalizer?.enabled = false

                        val numBands = equalizer?.numberOfBands ?: 0
                        val bandLevelRange = equalizer?.bandLevelRange ?: shortArrayOf(0, 0)
                        val bands = ArrayList<Int>()
                        val centerFreqs = ArrayList<Int>()
                        
                        for (i in 0 until numBands) {
                            bands.add(equalizer?.getBandLevel(i.toShort())?.toInt() ?: 0)
                            centerFreqs.add(equalizer?.getCenterFreq(i.toShort())?.toInt() ?: 0)
                        }
                        
                        result.success(mapOf(
                            "bands" to bands,
                            "centerFreqs" to centerFreqs,
                            "bandLevelRange" to listOf(bandLevelRange[0].toInt(), bandLevelRange[1].toInt())
                        ))
                    } catch (e: Exception) {
                        result.error("INIT_ERROR", e.message, null)
                    }
                }
                "setEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    equalizer?.enabled = enabled
                    result.success(true)
                }
                "setBandLevel" -> {
                    val bandId = call.argument<Int>("bandId")
                    val level = call.argument<Int>("level")
                    if (bandId != null && level != null) {
                        equalizer?.setBandLevel(bandId.toShort(), level.toShort())
                        result.success(true)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
