package com.example.camp_connect_v2

import android.app.Activity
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
