package com.ruoioo.diary.thought_diary

import android.app.Activity
import android.content.ContentUris
import android.content.ContentValues
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val SYSTEM_CHANNEL = "com.ruoioo.diary/system"
    private val PICK_FILE_REQUEST = 4101

    private var systemChannel: MethodChannel? = null
    private var pendingPickResult: MethodChannel.Result? = null
    private var initialSharedText: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        extractShareIntent(intent, pushLive = false)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        extractShareIntent(intent, pushLive = true)
    }

    private fun extractShareIntent(intent: Intent?, pushLive: Boolean) {
        if (intent == null) return
        if (Intent.ACTION_SEND == intent.action && intent.type?.startsWith("text/") == true) {
            val sharedBody = intent.getStringExtra(Intent.EXTRA_TEXT)?.trim() ?: ""
            val sharedSubject = intent.getStringExtra(Intent.EXTRA_SUBJECT)?.trim() ?: ""
            if (sharedBody.isNotEmpty()) {
                val combined = if (sharedSubject.isNotEmpty() && !sharedBody.contains(sharedSubject)) {
                    "$sharedSubject\n$sharedBody"
                } else {
                    sharedBody
                }
                // Clear action so configuration changes don't re-trigger duplicate share
                intent.action = Intent.ACTION_MAIN
                if (pushLive && systemChannel != null) {
                    systemChannel?.invokeMethod("onSharedText", combined)
                } else {
                    initialSharedText = combined
                }
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SYSTEM_CHANNEL)
        systemChannel = channel

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getStoragePath" -> {
                    result.success(filesDir.absolutePath)
                }
                "consumeInitialShare" -> {
                    val payload = initialSharedText
                    initialSharedText = null
                    result.success(payload)
                }
                "saveToDownloads" -> {
                    val content = call.argument<String>("content") ?: ""
                    val fileName = call.argument<String>("fileName") ?: "dnevnik_backup.json"
                    val mimeType = call.argument<String>("mimeType") ?: "application/json"
                    try {
                        val path = saveToMediaStoreDownloads(fileName, content, mimeType)
                        result.success(path)
                    } catch (e: Exception) {
                        result.error("SAVE_ERROR", e.message, null)
                    }
                }
                "readFromDownloads" -> {
                    val fileName = call.argument<String>("fileName") ?: "dnevnik_backup.json"
                    try {
                        val content = readFromMediaStoreDownloads(fileName)
                        result.success(content)
                    } catch (e: Exception) {
                        result.error("READ_ERROR", e.message, null)
                    }
                }
                "pickFile" -> {
                    try {
                        pendingPickResult = result
                        val pickIntent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "*/*"
                            putExtra(
                                Intent.EXTRA_MIME_TYPES,
                                arrayOf("application/json", "text/plain", "application/octet-stream")
                            )
                        }
                        startActivityForResult(pickIntent, PICK_FILE_REQUEST)
                    } catch (e: Exception) {
                        pendingPickResult = null
                        result.error("PICK_ERROR", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == PICK_FILE_REQUEST) {
            val callback = pendingPickResult
            pendingPickResult = null
            if (callback == null) return

            if (resultCode == Activity.RESULT_OK && data?.data != null) {
                try {
                    val uri = data.data!!
                    val text = contentResolver.openInputStream(uri)?.use { stream ->
                        stream.bufferedReader(Charsets.UTF_8).use { it.readText() }
                    } ?: ""
                    callback.success(text)
                } catch (e: Exception) {
                    callback.error("READ_URI_ERROR", e.message, null)
                }
            } else {
                callback.success(null)
            }
        }
    }

    private fun saveToMediaStoreDownloads(fileName: String, content: String, mimeType: String): String {
        try {
            File(filesDir, fileName).writeText(content, Charsets.UTF_8)
        } catch (_: Exception) {}

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = contentResolver
            try {
                val uri = MediaStore.Downloads.EXTERNAL_CONTENT_URI
                resolver.query(
                    uri,
                    arrayOf(MediaStore.MediaColumns._ID),
                    "${MediaStore.MediaColumns.DISPLAY_NAME} = ?",
                    arrayOf(fileName),
                    null
                )?.use { cursor ->
                    val idCol = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns._ID)
                    while (cursor.moveToNext()) {
                        val id = cursor.getLong(idCol)
                        resolver.delete(ContentUris.withAppendedId(uri, id), null, null)
                    }
                }
            } catch (_: Exception) {}

            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
            }
            val insertUri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw Exception("Cannot create file in MediaStore.Downloads")
            resolver.openOutputStream(insertUri)?.use { os ->
                os.write(content.toByteArray(Charsets.UTF_8))
                os.flush()
            }
            return "/storage/emulated/0/Download/$fileName"
        } else {
            val downloadDir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
            if (!downloadDir.exists()) downloadDir.mkdirs()
            val file = File(downloadDir, fileName)
            file.writeText(content, Charsets.UTF_8)
            return file.absolutePath
        }
    }

    private fun readFromMediaStoreDownloads(fileName: String): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = contentResolver
            val uri = MediaStore.Downloads.EXTERNAL_CONTENT_URI
            resolver.query(
                uri,
                arrayOf(MediaStore.MediaColumns._ID),
                "${MediaStore.MediaColumns.DISPLAY_NAME} = ?",
                arrayOf(fileName),
                null
            )?.use { cursor ->
                val idCol = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns._ID)
                if (cursor.moveToLast()) {
                    val id = cursor.getLong(idCol)
                    val itemUri = ContentUris.withAppendedId(uri, id)
                    resolver.openInputStream(itemUri)?.use { stream ->
                        return stream.bufferedReader(Charsets.UTF_8).use { it.readText() }
                    }
                }
            }
        }

        val candidates = listOf(
            File("/storage/emulated/0/Download", fileName),
            File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS), fileName),
            File(filesDir, fileName)
        )
        for (f in candidates) {
            if (f.exists() && f.canRead()) {
                val t = f.readText(Charsets.UTF_8)
                if (t.isNotEmpty()) return t
            }
        }
        throw Exception("Файл $fileName не найден в Загрузках")
    }
}
