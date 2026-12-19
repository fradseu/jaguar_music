package com.example.jaguar_music

import android.content.Intent
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private var fileOps: FileOpsHandler? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "jaguar_music/media")
            .setMethodCallHandler(MediaStoreHandler(applicationContext))
        MethodChannel(messenger, "jaguar_music/updater")
            .setMethodCallHandler(UpdateInstaller(this))
        fileOps = FileOpsHandler(this).also {
            MethodChannel(messenger, "jaguar_music/files").setMethodCallHandler(it)
        }
    }

    @Deprecated("Necessário para receber a confirmação do MediaStore")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (fileOps?.onActivityResult(requestCode, resultCode) == true) return
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }
}
