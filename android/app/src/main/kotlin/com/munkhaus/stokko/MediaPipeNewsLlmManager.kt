package com.munkhaus.stokko

import android.content.Context
import android.os.Handler
import android.os.Looper
import com.google.mediapipe.tasks.genai.llminference.LlmInference
import java.io.BufferedInputStream
import java.io.File
import java.io.FileOutputStream
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger

/**
 * On-device MediaPipe LLM manager for interpreting financial news headlines
 * using the public, ungated Qwen2.5-0.5B-Instruct LiteRT .task bundle (~521 MB).
 */
class MediaPipeNewsLlmManager(private val appContext: Context) {

    companion object {
        const val MODEL_NAME = "Qwen2.5-0.5B (MediaPipe)"
        private const val MODEL_FILENAME = "stokko_news_qwen25_05b.task"
        private const val MODEL_URL =
            "https://huggingface.co/litert-community/Qwen2.5-0.5B-Instruct/resolve/main/Qwen2.5-0.5B-Instruct_multi-prefill-seq_q8_ekv1280.task"
        private const val EXPECTED_BYTES = 546660344L
    }

    private val downloadExecutor = Executors.newSingleThreadExecutor()
    private val inferenceExecutor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    private val isDownloading = AtomicBoolean(false)
    private val progressPct = AtomicInteger(0)
    @Volatile
    private var lastError: String? = null
    @Volatile
    private var llmInference: LlmInference? = null

    private fun modelFile(): File {
        val dir = File(appContext.filesDir, "models")
        if (!dir.exists()) dir.mkdirs()
        return File(dir, MODEL_FILENAME)
    }

    fun getStatusMap(): Map<String, Any?> {
        val file = modelFile()
        val downloaded = file.exists() && file.length() > 100_000_000L
        return mapOf(
            "supported" to true,
            "downloaded" to downloaded,
            "downloading" to isDownloading.get(),
            "progressPct" to if (downloaded) 100 else progressPct.get(),
            "sizeBytes" to if (downloaded) file.length() else EXPECTED_BYTES,
            "modelName" to MODEL_NAME,
            "error" to lastError
        )
    }

    fun startDownload(): Boolean {
        val target = modelFile()
        if (target.exists() && target.length() > 100_000_000L) {
            progressPct.set(100)
            return true
        }
        if (!isDownloading.compareAndSet(false, true)) {
            return true
        }
        lastError = null
        progressPct.set(1)

        downloadExecutor.execute {
            val partFile = File(target.parentFile, "$MODEL_FILENAME.part")
            var conn: HttpURLConnection? = null
            try {
                var currentUrl = MODEL_URL
                var redirects = 0
                while (redirects < 6) {
                    conn = (URL(currentUrl).openConnection() as HttpURLConnection).apply {
                        connectTimeout = 20_000
                        readTimeout = 30_000
                        instanceFollowRedirects = false
                        setRequestProperty("User-Agent", "Stokko-Android/1.0")
                    }
                    val code = conn.responseCode
                    if (code in 300..399) {
                        val loc = conn.getHeaderField("Location") ?: break
                        conn.disconnect()
                        currentUrl = loc
                        redirects++
                    } else {
                        break
                    }
                }
                val active = conn ?: throw IllegalStateException("Connection failed")
                if (active.responseCode != HttpURLConnection.HTTP_OK) {
                    throw IllegalStateException("HTTP ${active.responseCode}")
                }
                val total = active.contentLengthLong.takeIf { it > 0 } ?: EXPECTED_BYTES
                var downloadedBytes = 0L
                BufferedInputStream(active.inputStream, 65_536).use { input ->
                    FileOutputStream(partFile).use { output ->
                        val buffer = ByteArray(65_536)
                        while (true) {
                            val read = input.read(buffer)
                            if (read == -1) break
                            output.write(buffer, 0, read)
                            downloadedBytes += read
                            val pct = ((downloadedBytes * 100L) / total).toInt().coerceIn(1, 99)
                            progressPct.set(pct)
                        }
                        output.flush()
                    }
                }
                if (target.exists()) target.delete()
                if (!partFile.renameTo(target)) {
                    partFile.copyTo(target, overwrite = true)
                    partFile.delete()
                }
                progressPct.set(100)
            } catch (e: Exception) {
                lastError = e.message ?: "Download failed"
                if (partFile.exists()) partFile.delete()
                progressPct.set(0)
            } finally {
                conn?.disconnect()
                isDownloading.set(false)
            }
        }
        return true
    }

    fun deleteModel(): Boolean {
        inferenceExecutor.execute {
            try {
                llmInference?.close()
            } catch (_: Exception) {
            }
            llmInference = null
        }
        val target = modelFile()
        val part = File(target.parentFile, "$MODEL_FILENAME.part")
        if (part.exists()) part.delete()
        val deleted = !target.exists() || target.delete()
        progressPct.set(0)
        lastError = null
        return deleted
    }

    fun analyzePrompt(prompt: String, onResult: (String?) -> Unit) {
        val target = modelFile()
        if (!target.exists() || target.length() < 100_000_000L) {
            mainHandler.post { onResult(null) }
            return
        }
        inferenceExecutor.execute {
            val output = try {
                val engine = llmInference ?: run {
                    val options = LlmInference.LlmInferenceOptions.builder()
                        .setModelPath(target.absolutePath)
                        .setMaxTokens(256)
                        .build()
                    LlmInference.createFromOptions(appContext, options).also {
                        llmInference = it
                    }
                }
                engine.generateResponse(prompt)
            } catch (e: Exception) {
                lastError = e.message
                null
            }
            mainHandler.post { onResult(output) }
        }
    }

    fun close() {
        try {
            llmInference?.close()
        } catch (_: Exception) {
        }
        llmInference = null
    }
}
