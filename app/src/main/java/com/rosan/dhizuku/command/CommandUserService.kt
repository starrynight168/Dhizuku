package com.rosan.dhizuku.command

import android.os.Process
import androidx.annotation.Keep
import org.json.JSONObject
import java.io.InputStream
import java.util.concurrent.Executors
import java.util.concurrent.Future
import java.util.concurrent.TimeUnit

@Keep
class CommandUserService : ICommandUserService.Stub() {
    override fun execute(command: String): String {
        val process = ProcessBuilder("sh", "-c", command).start()
        val readers = Executors.newFixedThreadPool(2)
        try {
            process.outputStream.close()
            val stdoutFuture = readers.submit<String> { process.inputStream.readLimited(MAX_STREAM_CHARS) }
            val stderrFuture = readers.submit<String> { process.errorStream.readLimited(MAX_STREAM_CHARS) }
            val completed = process.waitFor(60, TimeUnit.SECONDS)
            if (!completed) process.destroyForcibly()
            val stdoutResult = stdoutFuture.awaitOutput("stdout")
            val stderrResult = if (completed) {
                stderrFuture.awaitOutput("stderr")
            } else {
                StreamReadResult("Command timed out after 60 seconds", null)
            }
            val stderrCombined = buildString {
                if (stderrResult.text.isNotEmpty()) append(stderrResult.text)
                val readNotes = listOfNotNull(stdoutResult.warning, stderrResult.warning)
                if (readNotes.isNotEmpty()) {
                    if (isNotEmpty()) append('\n')
                    append(readNotes.joinToString("\n"))
                }
            }
            val exitCode = if (completed) process.exitValue() else 124
            return encodeResult(stdoutResult.text, stderrCombined, exitCode)
        } finally {
            process.destroy()
            readers.shutdownNow()
        }
    }

    override fun destroy() {
        Process.killProcess(Process.myPid())
    }

    private data class StreamReadResult(val text: String, val warning: String?)

    private fun Future<String>.awaitOutput(streamName: String): StreamReadResult = try {
        StreamReadResult(get(5, TimeUnit.SECONDS), null)
    } catch (error: Throwable) {
        StreamReadResult(
            "",
            "[output incomplete: failed to read $streamName (${error.javaClass.simpleName})]"
        )
    }

    private fun encodeResult(stdout: String, stderr: String, exitCode: Int): String {
        val initial = buildResultJson(stdout, stderr, exitCode)
        if (initial.length <= MAX_RESULT_CHARS) return initial
        var outBudget = minOf(stdout.length, MAX_SAFE_FIELD_CHARS)
        var errBudget = minOf(stderr.length, MAX_SAFE_FIELD_CHARS)
        var encoded = buildResultJson(
            stdout.truncateWithMarker(outBudget),
            stderr.truncateWithMarker(errBudget),
            exitCode
        )
        while (encoded.length > MAX_RESULT_CHARS && (outBudget > 0 || errBudget > 0)) {
            outBudget /= 2
            errBudget /= 2
            encoded = buildResultJson(
                stdout.truncateWithMarker(outBudget),
                stderr.truncateWithMarker(errBudget),
                exitCode
            )
        }
        return encoded
    }

    private fun buildResultJson(stdout: String, stderr: String, exitCode: Int): String =
        JSONObject()
            .put("stdout", stdout)
            .put("stderr", stderr)
            .put("exitCode", exitCode)
            .toString()

    private fun String.truncateWithMarker(limit: Int): String {
        if (length <= limit) return this
        if (limit <= 0) return TRUNCATED_MARKER.trimStart()
        return substring(0, limit) + TRUNCATED_MARKER
    }

    private fun InputStream.readLimited(limit: Int = MAX_STREAM_CHARS): String = bufferedReader().use { reader ->
        val output = StringBuilder()
        val buffer = CharArray(4096)
        var truncated = false
        while (true) {
            val count = reader.read(buffer)
            if (count < 0) break
            val remaining = limit - output.length
            if (remaining > 0) output.append(buffer, 0, minOf(count, remaining))
            if (count > remaining) truncated = true
        }
        if (truncated) output.append(TRUNCATED_MARKER)
        output.toString()
    }

    private companion object {
        const val MAX_STREAM_CHARS = 65_536
        const val MAX_SAFE_FIELD_CHARS = 32_768
        const val MAX_RESULT_CHARS = 131_072
        const val TRUNCATED_MARKER = "\n[output truncated]"
    }
}
