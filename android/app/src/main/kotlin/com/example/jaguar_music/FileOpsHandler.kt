package com.example.jaguar_music

import android.app.Activity
import android.app.RecoverableSecurityException
import android.content.ContentUris
import android.content.ContentValues
import android.content.IntentSender
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

/**
 * Operações em arquivos de música: excluir, renomear e mover para outra pasta.
 *
 * No Android 11+ o sistema mostra um diálogo pedindo a confirmação do usuário
 * (MediaStore.createDeleteRequest / createWriteRequest). No Android 10 a
 * confirmação vem por RecoverableSecurityException. Até o Android 9 o arquivo é
 * alterado diretamente (permissão WRITE_EXTERNAL_STORAGE).
 *
 * Os métodos respondem true (feito), false (usuário cancelou) ou erro.
 */
class FileOpsHandler(private val activity: Activity) : MethodChannel.MethodCallHandler {

    private val executor = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val resolver get() = activity.contentResolver

    private var pendingAction: (() -> Unit)? = null
    private var pendingResult: MethodChannel.Result? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (pendingResult != null) {
            result.error("BUSY", "Já existe uma operação aguardando confirmação", null)
            return
        }
        val ids = call.argument<List<Number>>("ids")?.map { it.toLong() }
            ?: call.argument<Number>("id")?.let { listOf(it.toLong()) }
            ?: emptyList()
        if (ids.isEmpty()) {
            result.error("ARG", "Nenhuma música informada", null)
            return
        }
        when (call.method) {
            "delete" -> delete(ids, result)
            "rename" -> {
                val name = call.argument<String>("name")
                if (name.isNullOrBlank()) result.error("ARG", "Nome vazio", null)
                else rename(ids.first(), name.trim(), result)
            }
            "move" -> {
                val relativePath = call.argument<String>("relativePath")
                if (relativePath.isNullOrBlank()) result.error("ARG", "Pasta vazia", null)
                else move(ids, normalizeRelativePath(relativePath), result)
            }
            else -> result.notImplemented()
        }
    }

    // ------------------------------------------------------------------ excluir

    private fun delete(ids: List<Long>, result: MethodChannel.Result) {
        val uris = ids.map(::uriOf)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val request = MediaStore.createDeleteRequest(resolver, uris)
            askUser(request.intentSender, result) { main.post { result.success(true) } }
            return
        }
        runIo(result) {
            if (Build.VERSION.SDK_INT == Build.VERSION_CODES.Q) {
                try {
                    uris.forEach { resolver.delete(it, null, null) }
                } catch (e: SecurityException) {
                    val sender = recoverableSender(e) ?: throw e
                    main.post { askUser(sender, result) { delete(ids, result) } }
                    return@runIo NO_REPLY
                }
            } else {
                for (uri in uris) {
                    pathOf(uri)?.let { File(it).delete() }
                    resolver.delete(uri, null, null)
                }
            }
            true
        }
    }

    // ------------------------------------------------------------------ renomear

    private fun rename(id: Long, newName: String, result: MethodChannel.Result) {
        val uri = uriOf(id)
        val oldPath = pathOf(uri)
        val extension = oldPath?.substringAfterLast('.', "")?.takeIf { it.isNotEmpty() }
        val baseName = sanitize(newName)
        val displayName = if (extension != null && !baseName.endsWith(".$extension", true)) {
            "$baseName.$extension"
        } else {
            baseName
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            write(listOf(uri), result) {
                val values = ContentValues().apply {
                    put(MediaStore.Audio.Media.DISPLAY_NAME, displayName)
                    put(MediaStore.Audio.Media.TITLE, baseName)
                }
                resolver.update(it, values, null, null)
            }
        } else {
            runIo(result) {
                val old = File(oldPath ?: return@runIo false)
                val target = File(old.parentFile, displayName)
                if (!old.renameTo(target)) error("Não foi possível renomear")
                scan(old.absolutePath, target.absolutePath)
                true
            }
        }
    }

    // ------------------------------------------------------------------ mover

    private fun move(ids: List<Long>, relativePath: String, result: MethodChannel.Result) {
        val uris = ids.map(::uriOf)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            write(uris, result) {
                val values = ContentValues().apply {
                    put(MediaStore.Audio.Media.RELATIVE_PATH, relativePath)
                }
                resolver.update(it, values, null, null)
            }
        } else {
            runIo(result) {
                @Suppress("DEPRECATION")
                val root = Environment.getExternalStorageDirectory()
                val dir = File(root, relativePath).apply { mkdirs() }
                for (uri in uris) {
                    val old = File(pathOf(uri) ?: continue)
                    val target = File(dir, old.name)
                    if (!old.renameTo(target)) error("Não foi possível mover ${old.name}")
                    scan(old.absolutePath, target.absolutePath)
                }
                true
            }
        }
    }

    // ------------------------------------------------------------------ util

    /** Executa [op] em cada uri, pedindo permissão de escrita ao usuário quando preciso. */
    private fun write(uris: List<Uri>, result: MethodChannel.Result, op: (Uri) -> Unit) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val request = MediaStore.createWriteRequest(resolver, uris)
            askUser(request.intentSender, result) {
                runIo(result) { uris.forEach(op); true }
            }
            return
        }
        runIo(result) {
            try {
                uris.forEach(op)
            } catch (e: SecurityException) {
                val sender = recoverableSender(e) ?: throw e
                main.post { askUser(sender, result) { write(uris, result, op) } }
                return@runIo NO_REPLY
            }
            true
        }
    }

    /** No Android 10 o sistema devolve o pedido de confirmação dentro da exceção. */
    private fun recoverableSender(e: SecurityException): IntentSender? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && e is RecoverableSecurityException) {
            e.userAction.actionIntent.intentSender
        } else {
            null
        }

    private fun askUser(sender: IntentSender, result: MethodChannel.Result, onApproved: () -> Unit) {
        pendingResult = result
        pendingAction = onApproved
        try {
            activity.startIntentSenderForResult(sender, REQUEST_CODE, null, 0, 0, 0)
        } catch (e: Exception) {
            pendingResult = null
            pendingAction = null
            result.error("INTENT", e.message, null)
        }
    }

    /** Chamado pela MainActivity. Retorna true se o resultado era desta classe. */
    fun onActivityResult(requestCode: Int, resultCode: Int): Boolean {
        if (requestCode != REQUEST_CODE) return false
        val result = pendingResult
        val action = pendingAction
        pendingResult = null
        pendingAction = null
        if (resultCode == Activity.RESULT_OK) action?.invoke() else result?.success(false)
        return true
    }

    private fun runIo(result: MethodChannel.Result, block: () -> Any?) {
        executor.execute {
            try {
                val value = block()
                if (value !== NO_REPLY) main.post { result.success(value) }
            } catch (e: Exception) {
                main.post { result.error("FILE_OP", e.message, null) }
            }
        }
    }

    private fun uriOf(id: Long): Uri =
        ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id)

    @Suppress("DEPRECATION")
    private fun pathOf(uri: Uri): String? =
        resolver.query(uri, arrayOf(MediaStore.Audio.Media.DATA), null, null, null)?.use {
            if (it.moveToFirst()) it.getString(0) else null
        }

    private fun scan(vararg paths: String) {
        MediaScannerConnection.scanFile(activity, paths, null, null)
    }

    private fun sanitize(name: String): String =
        name.replace(Regex("[\\\\/:*?\"<>|]"), "_").trim().ifEmpty { "musica" }

    private fun normalizeRelativePath(path: String): String {
        val clean = path.trim().trim('/').split('/').filter { it.isNotBlank() }
            .joinToString("/") { sanitize(it) }
        return "$clean/"
    }

    companion object {
        const val REQUEST_CODE = 0x1A6
        private val NO_REPLY = Any()
    }
}
