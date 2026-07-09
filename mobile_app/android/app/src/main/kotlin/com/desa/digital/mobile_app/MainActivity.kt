package com.desa.digital.mobile_app

import android.content.ContentValues
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.io.OutputStream

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.desa.digital.mobile_app/gallery"

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "saveImageToGallery") {
                val imageBytes = call.argument<ByteArray>("imageBytes")
                val filename = call.argument<String>("filename") ?: "lacak_code_${System.currentTimeMillis()}.png"
                if (imageBytes != null) {
                    val success = saveBytesToGallery(imageBytes, filename)
                    if (success != null) {
                        result.success(success)
                    } else {
                        result.error("UNAVAILABLE", "Failed to save image to gallery", null)
                    }
                } else {
                    result.error("INVALID_ARGUMENT", "Bytes are null", null)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    private fun saveBytesToGallery(bytes: ByteArray, filename: String): String? {
        val bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size) ?: return null
        val resolver = contentResolver
        val imageCollection = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        } else {
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        }

        val contentValues = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, filename)
            put(MediaStore.Images.Media.MIME_TYPE, "image/png")
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/DesaPenebal")
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }
        }

        var imageUri: Uri? = null
        var outputStream: OutputStream? = null

        try {
            imageUri = resolver.insert(imageCollection, contentValues)
            if (imageUri != null) {
                outputStream = resolver.openOutputStream(imageUri)
                if (outputStream != null) {
                    bitmap.compress(Bitmap.CompressFormat.PNG, 100, outputStream)
                    outputStream.flush()
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    contentValues.clear()
                    contentValues.put(MediaStore.Images.Media.IS_PENDING, 0)
                    resolver.update(imageUri, contentValues, null, null)
                }
                return imageUri.toString()
            }
        } catch (e: Exception) {
            e.printStackTrace()
            if (imageUri != null) {
                resolver.delete(imageUri, null, null)
            }
        } finally {
            outputStream?.close()
        }

        // Fallback for older Android versions
        try {
            val imagesDir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES)
            val desaDir = File(imagesDir, "DesaPenebal")
            if (!desaDir.exists()) desaDir.mkdirs()
            val file = File(desaDir, filename)
            val fos = FileOutputStream(file)
            fos.write(bytes)
            fos.flush()
            fos.close()
            return file.absolutePath
        } catch (e: Exception) {
            e.printStackTrace()
        }

        return null
    }
}
