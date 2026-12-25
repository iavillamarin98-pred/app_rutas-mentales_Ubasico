package ec.edu.uteq.aristoteles

import android.os.Bundle
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

/** Además de abrir la app, lee textos con la voz del celular. La llama lib/servicios/voz.dart. */
class MainActivity : FlutterActivity() {
    private var voz: TextToSpeech? = null
    private var canal: MethodChannel? = null
    private var lectura = 0

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        canal = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aristoteles/voz").apply {
            setMethodCallHandler { pedido, respuesta ->
                when (pedido.method) {
                    "leer" -> conVoz { motor ->
                        respuesta.success(
                            motor != null && leer(
                                motor,
                                pedido.argument<String>("texto")!!,
                                pedido.argument<String>("idioma")!!,
                                pedido.argument<Double>("velocidad")!!.toFloat(),
                            )
                        )
                    }
                    "callar" -> {
                        voz?.stop()
                        respuesta.success(null)
                    }
                    else -> respuesta.notImplemented()
                }
            }
        }
    }

    /** La voz se prepara la primera vez que se usa. null = el celular no tiene. */
    private fun conVoz(usar: (TextToSpeech?) -> Unit) {
        voz?.let { return usar(it) }
        var nueva: TextToSpeech? = null
        nueva = TextToSpeech(applicationContext) { estado ->
            // Puede avisar antes de que termine de crearse: se espera al siguiente turno.
            runOnUiThread {
                window.decorView.post {
                    if (estado == TextToSpeech.SUCCESS) {
                        voz = nueva
                        nueva?.setOnUtteranceProgressListener(avisos)
                        usar(nueva)
                    } else {
                        usar(null)
                    }
                }
            }
        }
    }

    private fun leer(motor: TextToSpeech, texto: String, idioma: String, velocidad: Float): Boolean {
        if (motor.setLanguage(Locale.forLanguageTag(idioma)) < TextToSpeech.LANG_AVAILABLE) return false
        motor.setSpeechRate(velocidad)
        lectura++
        return motor.speak(texto, TextToSpeech.QUEUE_FLUSH, Bundle(), "$lectura") == TextToSpeech.SUCCESS
    }

    private val avisos = object : UtteranceProgressListener() {
        override fun onStart(id: String) = Unit
        override fun onDone(id: String) = termino(id)
        override fun onStop(id: String, interrupted: Boolean) = termino(id)
        @Deprecated("Lo pide Android")
        override fun onError(id: String) = termino(id)
        override fun onError(id: String, errorCode: Int) = termino(id)
    }

    /** Solo cuenta la última lectura: al empezar otra, la anterior también "termina". */
    private fun termino(id: String) = runOnUiThread {
        if (id == "$lectura") canal?.invokeMethod("termino", null)
    }

    override fun onDestroy() {
        voz?.shutdown()
        voz = null
        super.onDestroy()
    }
}
