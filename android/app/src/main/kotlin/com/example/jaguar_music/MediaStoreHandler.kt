package com.example.jaguar_music

import android.content.ContentUris
import android.content.Context
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.util.Size
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger

/**
 * Canal nativo que consulta o MediaStore do Android.
 * Substitui o plugin on_audio_query (abandonado e incompatível com AGP 8+/9).
 */
class MediaStoreHandler(private val context: Context) : MethodChannel.MethodCallHandler {

    private val executor = Executors.newFixedThreadPool(3)
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "querySongs" -> runAsync(result) { querySongs() }
            "getArtwork" -> {
                val id = (call.argument<Number>("id"))?.toLong()
                val size = call.argument<Int>("size") ?: 300
                if (id == null) {
                    result.error("ARG", "id obrigatório", null)
                } else {
                    runAsync(result) { getArtwork(id, size) }
                }
            }
            "scanPaths" -> {
                val paths = call.argument<List<String>>("paths") ?: emptyList()
                scanPaths(paths, result)
            }
            else -> result.notImplemented()
        }
    }

    private fun runAsync(result: MethodChannel.Result, block: () -> Any?) {
        executor.execute {
            try {
                val value = block()
                mainHandler.post { result.success(value) }
            } catch (e: Exception) {
                mainHandler.post { result.error("MEDIASTORE", e.message, null) }
            }
        }
    }

    private fun querySongs(): List<Map<String, Any?>> {
        val songs = ArrayList<Map<String, Any?>>()
        val collection = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL)
        } else {
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        }

        @Suppress("DEPRECATION")
        val projection = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ARTIST_ID,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.ALBUM_ID,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.DATA,
            MediaStore.Audio.Media.TRACK,
            MediaStore.Audio.Media.YEAR,
            MediaStore.Audio.Media.DATE_ADDED,
            MediaStore.Audio.Media.SIZE,
            MediaStore.Audio.Media.DISPLAY_NAME,
        )

        context.contentResolver.query(
            collection,
            projection,
            null,
            null,
            "${MediaStore.Audio.Media.TITLE} COLLATE NOCASE ASC"
        )?.use { c ->
            val idCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val titleCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
            val artistCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val artistIdCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST_ID)
            val albumCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
            val albumIdCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM_ID)
            val durationCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
            @Suppress("DEPRECATION")
            val dataCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)
            val trackCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.TRACK)
            val yearCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.YEAR)
            val dateAddedCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.DATE_ADDED)
            val sizeCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.SIZE)
            val nameCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.DISPLAY_NAME)

            while (c.moveToNext()) {
                val id = c.getLong(idCol)
                val data = c.getString(dataCol) ?: continue
                val uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id)
                val artist = c.getString(artistCol)
                songs.add(
                    mapOf(
                        "id" to id,
                        "title" to (c.getString(titleCol) ?: c.getString(nameCol) ?: "Sem título"),
                        "artist" to (if (artist == "<unknown>") null else artist),
                        "artistId" to c.getLong(artistIdCol),
                        "album" to c.getString(albumCol),
                        "albumId" to c.getLong(albumIdCol),
                        "duration" to c.getLong(durationCol),
                        "uri" to uri.toString(),
                        "data" to data,
                        "trackNumber" to c.getInt(trackCol),
                        "year" to c.getInt(yearCol),
                        "dateAdded" to c.getLong(dateAddedCol),
                        "size" to c.getLong(sizeCol),
                    )
                )
            }
        }
        return songs
    }

    private fun getArtwork(id: Long, size: Int): ByteArray? {
        val uri: Uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            try {
                val bitmap = context.contentResolver.loadThumbnail(uri, Size(size, size), null)
                return compress(bitmap)
            } catch (_: Exception) {
                // Sem miniatura: tenta a capa embutida abaixo.
            }
        }

        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(context, uri)
            retriever.embeddedPicture
        } catch (_: Exception) {
            null
        } finally {
            try {
                retriever.release()
            } catch (_: Exception) {
            }
        }
    }

    private fun compress(bitmap: Bitmap): ByteArray {
        val stream = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.JPEG, 90, stream)
        return stream.toByteArray()
    }

    /** Força o MediaScanner a indexar pastas (arquivos novos que ainda não aparecem). */
    private fun scanPaths(paths: List<String>, result: MethodChannel.Result) {
        executor.execute {
            val files = ArrayList<String>()
            for (p in paths) {
                val root = java.io.File(p)
                if (!root.exists()) continue
                root.walkTopDown()
                    .maxDepth(8)
                    .filter { it.isFile && isAudio(it.name) }
                    .forEach { files.add(it.absolutePath) }
            }
            if (files.isEmpty()) {
                mainHandler.post { result.success(0) }
                return@execute
            }
            val remaining = AtomicInteger(files.size)
            MediaScannerConnection.scanFile(context, files.toTypedArray(), null) { _, _ ->
                if (remaining.decrementAndGet() == 0) {
                    mainHandler.post { result.success(files.size) }
                }
            }
        }
    }

    private fun isAudio(name: String): Boolean {
        val lower = name.lowercase()
        return AUDIO_EXTENSIONS.any { lower.endsWith(it) }
    }

    companion object {
        private val AUDIO_EXTENSIONS = listOf(
            ".mp3", ".m4a", ".aac", ".flac", ".ogg", ".opus", ".wav", ".wma", ".amr", ".mid"
        )
    }
}
