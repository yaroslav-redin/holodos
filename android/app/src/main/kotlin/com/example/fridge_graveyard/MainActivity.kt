package com.example.fridge_graveyard

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.provider.MediaStore
import androidx.core.content.FileProvider
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private var photo: File? = null

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "holodos/label").setMethodCallHandler { call, result ->
            when {
                call.method != "read" -> result.notImplemented()
                pending != null -> result.error("busy", null, null)
                else -> {
                    pending = result
                    if (checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) capture()
                    else requestPermissions(arrayOf(Manifest.permission.CAMERA), 6412)
                }
            }
        }
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, results: IntArray) {
        super.onRequestPermissionsResult(code, permissions, results)
        if (code == 6412) {
            if (results.firstOrNull() == PackageManager.PERMISSION_GRANTED) capture() else complete(null, true)
        }
    }

    private fun capture() {
        try {
            val folder = File(cacheDir, "labels").apply { mkdirs() }
            val file = File.createTempFile("label", ".jpg", folder)
            photo = file
            val uri = FileProvider.getUriForFile(this, "$packageName.labels", file)
            startActivityForResult(Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
                putExtra(MediaStore.EXTRA_OUTPUT, uri)
                addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }, 6413)
        } catch (_: Exception) { complete(null, true) }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != 6413) return super.onActivityResult(requestCode, resultCode, data)
        if (resultCode != RESULT_OK || pending == null) return complete(null)
        try {
            val image = InputImage.fromFilePath(this, android.net.Uri.fromFile(requireNotNull(photo)))
            val reader = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
            reader.process(image).addOnCompleteListener {
                reader.close()
                val output = mutableMapOf<String, Any>("text" to (if (it.isSuccessful) it.result.text else ""))
                val source = image.bitmapInternal
                if (source == null) {
                    complete(output)
                } else {
                    Thread {
                        try {
                            val scale = minOf(1.0, 1440.0 / maxOf(source.width, source.height))
                            val bitmap = android.graphics.Bitmap.createScaledBitmap(source,
                                maxOf(1, (source.width * scale).toInt()), maxOf(1, (source.height * scale).toInt()), true)
                            val w = bitmap.width
                            val pixels = IntArray(w * bitmap.height)
                            bitmap.getPixels(pixels, 0, w, 0, 0, w, bitmap.height)
                            output["width"] = w
                            output["pixels"] = ByteArray(pixels.size) { i -> (pixels[i] ushr 8).toByte() }
                        } finally {
                            runOnUiThread { complete(output) }
                        }
                    }.start()
                }
            }
        } catch (_: Exception) { complete(null, true) }
    }

    private fun complete(text: Any?, failed: Boolean = false) {
        photo?.delete()
        photo = null
        if (failed) pending?.error("camera", null, null) else pending?.success(text)
        pending = null
    }
}
