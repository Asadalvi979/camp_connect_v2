package com.example.camp_connect_v2

import android.app.Activity
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import java.io.ByteArrayOutputStream
import java.io.File
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private var document: ByteArray? = null
    private val exportRequest = 7193

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "campconnect/direct-pdf").setMethodCallHandler { call, reply ->
            val bytes = call.argument<ByteArray>("bytes")
            val page = call.argument<Int>("page") ?: 0
            if (call.method != "render" || bytes == null || bytes.size !in 1..2000000 || page < 1) {
                reply.error("invalid", "Invalid PDF preview.", null)
                return@setMethodCallHandler
            }
            Thread {
                try {
                    val file = File.createTempFile("direct-preview-", ".pdf", cacheDir)
                    val result = try {
                        ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_WRITE).use { descriptor ->
                            // Unlink before writing. Only the open descriptor retains the bytes.
                            check(file.delete())
                            ParcelFileDescriptor.AutoCloseOutputStream(ParcelFileDescriptor.dup(descriptor.fileDescriptor)).use { stream ->
                                stream.write(bytes)
                                val duplicate = ParcelFileDescriptor.dup(descriptor.fileDescriptor)
                                PdfRenderer(duplicate).use { renderer ->
                                    renderer.openPage(page - 1).use { pdfPage ->
                                        val scale = 1200.0 / maxOf(pdfPage.width, pdfPage.height)
                                        val bitmap = Bitmap.createBitmap(maxOf(1,(pdfPage.width * scale).toInt()), maxOf(1,(pdfPage.height * scale).toInt()), Bitmap.Config.ARGB_8888)
                                        try {
                                            bitmap.eraseColor(Color.WHITE)
                                            pdfPage.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                                            val out = ByteArrayOutputStream()
                                            bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
                                            mapOf("image" to out.toByteArray(), "count" to renderer.pageCount)
                                        } finally { bitmap.recycle() }
                                    }
                                }
                            }
                        }
                    } finally { if (file.exists()) file.delete() }
                    runOnUiThread { reply.success(result) }
                } catch (e: Exception) {
                    runOnUiThread { reply.error("unavailable", "PDF preview unavailable.", null) }
                }
            }.start()
        }
        MethodChannel(engine.dartExecutor.binaryMessenger, "campconnect/academic-export").setMethodCallHandler { call, reply ->
            if (call.method != "save") { reply.notImplemented(); return@setMethodCallHandler }
            val bytes = call.argument<ByteArray>("bytes")
            if (pending != null || bytes == null || bytes.size !in 1..10000000) {
                reply.error("unavailable", "Export unavailable.", null); return@setMethodCallHandler
            }
            pending = reply
            document = bytes
            try {
                startActivityForResult(Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = call.argument<String>("mime") ?: "application/octet-stream"
                    putExtra(Intent.EXTRA_TITLE, call.argument<String>("name"))
                }, exportRequest)
            } catch (e: Exception) {
                pending = null; document = null; reply.error("unavailable","Document picker unavailable.",null)
            }
        }
    }
    @Deprecated("Framework activity result bridge")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != exportRequest) return
        val reply = pending ?: return
        val bytes = document
        pending = null; document = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null || bytes == null) { reply.success(false); return }
        Thread {
            try {
                val stream = contentResolver.openOutputStream(uri) ?: throw java.io.IOException()
                stream.use { it.write(bytes) }
                runOnUiThread { reply.success(true) }
            } catch (e: Exception) { runOnUiThread { reply.error("write_failed","Export failed.",null) } }
        }.start()
    }
}
