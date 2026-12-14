package com.example.jaguar_music

import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "jaguar_music/media")
            .setMethodCallHandler(MediaStoreHandler(applicationContext))
        MethodChannel(messenger, "jaguar_music/updater")
            .setMethodCallHandler(UpdateInstaller(this))
    }
}
