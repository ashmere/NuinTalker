package com.nuintalker.nuintalker

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageFormat
import android.graphics.Rect
import android.graphics.YuvImage
import android.util.Log
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.framework.image.MPImage
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.facelandmarker.FaceLandmarker
import com.google.mediapipe.tasks.vision.facelandmarker.FaceLandmarkerResult
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream

/**
 * Handler for MediaPipe Face Landmarker with iris tracking
 * 
 * This provides direct access to MediaPipe's 478-landmark model,
 * including real iris tracking that ML Kit wrappers don't expose.
 */
class MediaPipeHandler(private val context: Context) {
    private var faceLandmarker: FaceLandmarker? = null
    private val TAG = "MediaPipeHandler"
    
    companion object {
        private const val MODEL_ASSET_PATH = "face_landmarker.task"
    }
    
    /**
     * Initializes MediaPipe Face Landmarker with iris tracking enabled
     */
    fun initialize(result: MethodChannel.Result) {
        try {
            Log.d(TAG, "Initializing MediaPipe Face Landmarker...")
            
            // Use model from assets (will be bundled in APK)
            // Note: Model needs to be manually added to android/app/src/main/assets/
            val baseOptions = BaseOptions.builder()
                .setModelAssetPath(MODEL_ASSET_PATH)
                .build()
            
            val options = FaceLandmarker.FaceLandmarkerOptions.builder()
                .setBaseOptions(baseOptions)
                .setRunningMode(RunningMode.IMAGE)  // Process single images
                .setNumFaces(1)  // Track one face at a time
                .setMinFaceDetectionConfidence(0.15f)  // Very low for better detection reliability
                .setMinFacePresenceConfidence(0.15f)  // Very low threshold
                .setMinTrackingConfidence(0.15f)      // Very low threshold
                .setOutputFaceBlendshapes(false)  // Don't need expressions
                .setOutputFacialTransformationMatrixes(false)  // Don't need 3D transform
                .build()
                // Note: Iris landmarks are included by default in Face Landmarker (landmarks 468-477)
            
            faceLandmarker = FaceLandmarker.createFromOptions(context, options)
            
            Log.d(TAG, "✨ MediaPipe Face Landmarker initialized successfully with iris tracking!")
            result.success(true)
            
        } catch (e: Exception) {
            Log.e(TAG, "Failed to initialize MediaPipe: ${e.message}", e)
            result.error("INIT_ERROR", "Failed to initialize MediaPipe: ${e.message}", null)
        }
    }
    
    
    /**
     * Processes a camera frame and detects face landmarks with iris
     * 
     * @param imageData Map containing image bytes and metadata
     * @return Map with face landmarks (478 points including iris)
     */
    fun processImage(imageData: Map<String, Any>, result: MethodChannel.Result) {
        try {
            val landmarker = faceLandmarker
            if (landmarker == null) {
                result.error("NOT_INITIALIZED", "MediaPipe not initialized", null)
                return
            }
            
            // Extract image data
            val bytes = imageData["bytes"] as ByteArray
            val width = (imageData["width"] as Number).toInt()
            val height = (imageData["height"] as Number).toInt()
            val rotation = (imageData["rotation"] as Number).toInt()
            
            // Convert YUV to Bitmap (assuming NV21 format from camera)
            val bitmap = yuv420ToBitmap(bytes, width, height)
            
            if (bitmap == null) {
                result.error("CONVERSION_ERROR", "Failed to convert image", null)
                return
            }
            
            // Create MPImage from bitmap
            val mpImage = BitmapImageBuilder(bitmap).build()
            
            // Detect face landmarks
            val landmarkerResult = landmarker.detect(mpImage)
            
            // Debug: Log detection results (commented out for normal use)
            // if (landmarkerResult.faceLandmarks().isEmpty()) {
            //     Log.d(TAG, "⚠️ No face detected in frame (image: ${width}x${height})")
            // } else {
            //     Log.d(TAG, "✅ Detected face with ${landmarkerResult.faceLandmarks()[0].size} landmarks")
            // }
            
            // Convert result to map
            val resultMap = convertResultToMap(landmarkerResult)
            
            result.success(resultMap)
            
        } catch (e: Exception) {
            Log.e(TAG, "Error processing image: ${e.message}", e)
            result.error("PROCESS_ERROR", "Error processing image: ${e.message}", null)
        }
    }
    
    /**
     * Converts YUV420 (NV21) bytes to Bitmap
     * Note: Camera frames from Flutter are in YUV format and need conversion
     */
    private fun yuv420ToBitmap(data: ByteArray, width: Int, height: Int): Bitmap? {
        return try {
            val yuvImage = YuvImage(data, ImageFormat.NV21, width, height, null)
            val out = ByteArrayOutputStream()
            // Use high quality JPEG (100) for better face detection
            yuvImage.compressToJpeg(Rect(0, 0, width, height), 100, out)
            val imageBytes = out.toByteArray()
            val bitmap = BitmapFactory.decodeByteArray(imageBytes, 0, imageBytes.size)
            
            if (bitmap == null) {
                Log.e(TAG, "Failed to decode bitmap from JPEG")
            }
            // Removed noisy success logging
            
            bitmap
        } catch (e: Exception) {
            Log.e(TAG, "Error converting YUV to Bitmap: ${e.message}", e)
            null
        }
    }
    
    /**
     * Converts MediaPipe result to Flutter-friendly map
     */
    private fun convertResultToMap(landmarkerResult: FaceLandmarkerResult): Map<String, Any> {
        val faceLandmarks = landmarkerResult.faceLandmarks()
        
        if (faceLandmarks.isEmpty()) {
            return mapOf("faces" to emptyList<Map<String, Any>>())
        }
        
        val faces = faceLandmarks.map { landmarks ->
            // Convert landmarks to list of maps
            val points = landmarks.mapIndexed { index, landmark ->
                mapOf(
                    "index" to index,
                    "x" to landmark.x(),
                    "y" to landmark.y(),
                    "z" to landmark.z()
                )
            }
            
            mapOf(
                "landmarks" to points,
                "landmarkCount" to points.size  // Should be 478 with iris!
            )
        }
        
        // Log.d(TAG, "Detected ${faces.size} face(s) with ${faces[0]["landmarkCount"]} landmarks")
        
        return mapOf("faces" to faces)
    }
    
    /**
     * Closes the landmarker and releases resources
     */
    fun close() {
        faceLandmarker?.close()
        faceLandmarker = null
        Log.d(TAG, "MediaPipe Face Landmarker closed")
    }
}

