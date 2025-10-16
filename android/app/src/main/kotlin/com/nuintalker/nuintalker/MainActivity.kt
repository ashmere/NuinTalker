package com.nuintalker.nuintalker

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "nuintalker.com/mediapipe"
    private var mediaPipeHandler: MediaPipeHandler? = null
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Create MediaPipe handler
        mediaPipeHandler = MediaPipeHandler(this)
        
        // Setup method channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "initialize" -> {
                    mediaPipeHandler?.initialize(result)
                }
                "processImage" -> {
                    val imageData = call.arguments as? Map<String, Any>
                    if (imageData != null) {
                        mediaPipeHandler?.processImage(imageData, result)
                    } else {
                        result.error("INVALID_ARGS", "Image data is null", null)
                    }
                }
                "close" -> {
                    mediaPipeHandler?.close()
                    result.success(null)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }
    
    override fun onDestroy() {
        mediaPipeHandler?.close()
        super.onDestroy()
    }
}
