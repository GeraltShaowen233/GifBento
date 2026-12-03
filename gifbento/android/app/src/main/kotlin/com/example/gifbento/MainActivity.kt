package com.example.gifbento

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.os.Debug
import android.os.SystemClock
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.framework.image.ByteBufferExtractor
import com.google.mediapipe.tasks.components.containers.NormalizedKeypoint
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.vision.interactivesegmenter.InteractiveSegmenter
import com.google.mediapipe.tasks.vision.interactivesegmenter.InteractiveSegmenterOptions
import com.google.mediapipe.tasks.vision.interactivesegmenter.Stroke
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var segmenter: InteractiveSegmenter? = null
    private var executor: ExecutorService? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        executor = Executors.newSingleThreadExecutor()
        channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_NAME,
        ).also { methodChannel ->
            methodChannel.setMethodCallHandler(::handleMethodCall)
        }
    }

    private fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "segment" -> segment(call, result)
            "dispose" -> disposeSegmenter(result)
            else -> result.notImplemented()
        }
    }

    private fun segment(call: MethodCall, result: MethodChannel.Result) {
        val imageBytes = call.argument<ByteArray>("image")
        val strokeMaps = call.argument<List<Map<String, Any>>>("strokes")
        if (imageBytes == null || strokeMaps.isNullOrEmpty()) {
            result.error("invalid_input", "Image and at least one stroke are required.", null)
            return
        }
        val worker = executor
        if (worker == null) {
            result.error("not_ready", "The local segmentation worker is unavailable.", null)
            return
        }
        worker.execute {
            try {
                val startedAt = SystemClock.elapsedRealtimeNanos()
                val localSegmenter = segmenter ?: createSegmenter().also { segmenter = it }
                val bitmap = BitmapFactory.decodeByteArray(imageBytes, 0, imageBytes.size)
                    ?: error("The selected GIF frame could not be decoded.")
                localSegmenter.setImage(BitmapImageBuilder(bitmap).build())
                val strokes = strokeMaps.map(::createStroke)
                val maskImage = localSegmenter.segment(strokes)
                val maskBuffer = ByteBufferExtractor.extract(maskImage).asFloatBuffer()
                val width = maskImage.width
                val height = maskImage.height
                val pixels = IntArray(width * height)
                val cutoutPixels = IntArray(width * height)
                val sourcePixels = IntArray(width * height)
                val cutoutSource = if (bitmap.width == width && bitmap.height == height) {
                    bitmap
                } else {
                    Bitmap.createScaledBitmap(bitmap, width, height, true)
                }
                cutoutSource.getPixels(sourcePixels, 0, width, 0, 0, width, height)
                var foregroundX = 0L
                var foregroundY = 0L
                var foregroundPixels = 0L
                maskBuffer.rewind()
                for (index in pixels.indices) {
                    val confidence = maskBuffer.get().coerceIn(0f, 1f)
                    pixels[index] = Color.argb((confidence * 220).toInt(), 118, 87, 232)
                    val source = sourcePixels[index]
                    cutoutPixels[index] = Color.argb(
                        if (confidence >= 0.5f) 255 else 0,
                        Color.red(source),
                        Color.green(source),
                        Color.blue(source),
                    )
                    if (confidence >= 0.5f) {
                        foregroundX += (index % width).toLong()
                        foregroundY += (index / width).toLong()
                        foregroundPixels++
                    }
                }
                val maskBitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                maskBitmap.setPixels(pixels, 0, width, 0, 0, width, height)
                val output = ByteArrayOutputStream()
                maskBitmap.compress(Bitmap.CompressFormat.PNG, 100, output)
                maskBitmap.recycle()
                val cutoutBitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                cutoutBitmap.setPixels(cutoutPixels, 0, width, 0, 0, width, height)
                val cutoutOutput = ByteArrayOutputStream()
                cutoutBitmap.compress(Bitmap.CompressFormat.PNG, 100, cutoutOutput)
                cutoutBitmap.recycle()
                if (cutoutSource !== bitmap) cutoutSource.recycle()
                bitmap.recycle()
                val elapsedMs = (SystemClock.elapsedRealtimeNanos() - startedAt) / 1_000_000
                val response = mapOf(
                    "mask" to output.toByteArray(),
                    "cutout" to cutoutOutput.toByteArray(),
                    "inferenceMs" to elapsedMs,
                    "modelBytes" to modelByteLength(),
                    "memoryBytes" to processMemoryBytes(),
                    "maskWidth" to width,
                    "maskHeight" to height,
                    "foregroundCenterX" to if (foregroundPixels == 0L) null else
                        foregroundX.toDouble() / foregroundPixels / width,
                    "foregroundCenterY" to if (foregroundPixels == 0L) null else
                        foregroundY.toDouble() / foregroundPixels / height,
                )
                runOnUiThread { result.success(response) }
            } catch (error: Throwable) {
                runOnUiThread {
                    result.error(
                        "segmentation_failed",
                        error.message ?: "Local segmentation failed.",
                        null,
                    )
                }
            }
        }
    }

    private fun createStroke(values: Map<String, Any>): Stroke {
        val x = (values["x"] as Number).toFloat().coerceIn(0f, 1f)
        val y = (values["y"] as Number).toFloat().coerceIn(0f, 1f)
        val isForeground = values["foreground"] as? Boolean ?: true
        return Stroke.builder()
            .setBrushMode(
                if (isForeground) Stroke.BrushMode.POSITIVE else Stroke.BrushMode.NEGATIVE,
            )
            .setPoints(listOf(NormalizedKeypoint.create(x, y)))
            .setCompleted(true)
            .build()
    }

    private fun createSegmenter(): InteractiveSegmenter {
        val baseOptions = BaseOptions.builder()
            .setModelAssetPath(MODEL_ASSET)
            .build()
        val options = InteractiveSegmenterOptions.builder()
            .setBaseOptions(baseOptions)
            .build()
        return InteractiveSegmenter.createFromOptions(this, options)
    }

    private fun modelByteLength(): Long = assets.openFd(MODEL_ASSET).use { it.length }

    private fun processMemoryBytes(): Long {
        val memoryInfo = Debug.MemoryInfo()
        Debug.getMemoryInfo(memoryInfo)
        return memoryInfo.totalPss.toLong() * 1024
    }

    private fun disposeSegmenter(result: MethodChannel.Result) {
        val worker = executor
        if (worker == null) {
            result.success(null)
            return
        }
        worker.execute {
            segmenter?.close()
            segmenter = null
            runOnUiThread { result.success(null) }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        channel?.setMethodCallHandler(null)
        channel = null
        executor?.execute {
            segmenter?.close()
            segmenter = null
        }
        executor?.shutdown()
        executor = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    companion object {
        private const val CHANNEL_NAME = "com.example.gifbento/interactive_segmentation"
        private const val MODEL_ASSET = "interactive_segmentation.task"
    }
}
