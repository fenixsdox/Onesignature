package game

import android.app.Activity
import android.content.Intent
import android.content.ComponentCallbacks2
import android.content.res.Configuration
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.UsedByGodot
import java.io.File
import java.io.InputStream
import java.security.MessageDigest
import java.util.concurrent.Executors

class LocalAI(godot: Godot): GodotPlugin(godot) {
    companion object {
        init { System.loadLibrary("signature") }
        const val HASH = "b139949c5bd74937ad8ed8c8cf3d9ffb1e99c866c823204dc42c0d91fa181897"
    }
    private external fun infer(path: ByteArray, sys: ByteArray, user: ByteArray, grammar: ByteArray): ByteArray
    private external fun reset()
    private external fun cancel()
    private external fun release()
    private val worker = Executors.newSingleThreadExecutor()
    @Volatile private var busy = false
    @Volatile private var result = ""
    private val callbacks = object: ComponentCallbacks2 {
        override fun onConfigurationChanged(c: Configuration) {}
        override fun onLowMemory() { dropIdleModel() }
        override fun onTrimMemory(level:Int) {
            if(level >= ComponentCallbacks2.TRIM_MEMORY_RUNNING_LOW) dropIdleModel()
        }
    }
    private fun dropIdleModel() {
        if(!busy && !worker.isShutdown) worker.execute { if(!busy) release() }
    }
    override fun onMainCreate(activity:Activity?):android.view.View? {
        activity?.application?.registerComponentCallbacks(callbacks)
        return null
    }
    override fun getPluginName() = "LocalAI"
    private fun copyModel(input: InputStream, file: File) {
        val temp = File(file.parentFile, "weights.part")
        require(file.parentFile!!.usableSpace > 1150000000L)
        val digest = MessageDigest.getInstance("SHA-256")
        try {
            input.use { src -> temp.outputStream().use { dst ->
                val data = ByteArray(1048576)
                var total = 0L
                while(true) {
                    val n = src.read(data)
                    if(n < 0) break
                    total += n
                    require(total <= 1107409472L)
                    digest.update(data,0,n)
                    dst.write(data,0,n)
                }
                dst.fd.sync()
            }}
            require(digest.digest().joinToString("") { "%02x".format(it) } == HASH)
            release()
            check(temp.renameTo(file))
        } finally { temp.delete() }
    }
    @UsedByGodot fun shareReport(message:String) {
        val host=activity ?: return
        host.runOnUiThread {
            val send=android.content.Intent(android.content.Intent.ACTION_SEND).apply {
                type="text/plain"
                putExtra(android.content.Intent.EXTRA_TEXT,message)
            }
            host.startActivity(android.content.Intent.createChooser(send,"Диагностика One Signature"))
        }
    }
    @Volatile private var preparationMs = 0L
    @Volatile private var inferenceMs = 0L
    @UsedByGodot fun timings():String = "Подготовка файла ${preparationMs} мс · Вызов JNI ${inferenceMs} мс"
    @UsedByGodot fun analyze(sys:String, user:String, grammar:String):Boolean {
        val a = activity ?: return false
        if(busy) return false
        busy = true
        result = ""
        reset()
        worker.execute {
            try {
                val file = File(a.filesDir, "qwen-$HASH.gguf")
                val begin = android.os.SystemClock.elapsedRealtime()
                if(file.length()!=1107409472L) copyModel(a.assets.open("weights.gguf"), file)
                val ready = android.os.SystemClock.elapsedRealtime()
                preparationMs = ready - begin
                result = String(infer(file.absolutePath.toByteArray(), sys.toByteArray(), user.toByteArray(), grammar.toByteArray()),Charsets.UTF_8)
                inferenceMs = android.os.SystemClock.elapsedRealtime() - ready
                if(result.isEmpty()) result = "EMPTY"
            } catch(e:Exception) { result = "MODEL" }
            finally { busy = false }
        }
        return true
    }
    @UsedByGodot fun poll():String = if(busy) "" else result
    @UsedByGodot fun abortRequest() { cancel() }
    @UsedByGodot fun pickModel():Boolean {
        if(busy || activity == null) return false
        busy = true
        result = ""
        runOnHostThread {
            try {
                activity!!.startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    type = "*/*"; addCategory(Intent.CATEGORY_OPENABLE)
                }, 5271)
            } catch(e:Exception) { result="MODEL"; busy=false }
        }
        return true
    }
    override fun onMainActivityResult(requestCode:Int,resultCode:Int,data:Intent?) {
        if(requestCode!=5271) return
        val uri=data?.data
        val a=activity
        if(resultCode!=Activity.RESULT_OK || uri==null || a==null) { result="STOP";busy=false;return }
        worker.execute {
            try {
                copyModel(a.contentResolver.openInputStream(uri)!!,File(a.filesDir,"qwen-$HASH.gguf"))
                result="IMPORTED"
            } catch(e:Exception) { result="MODEL" }
            finally { busy=false }
        }
    }
    override fun onMainDestroy() {
        activity?.application?.unregisterComponentCallbacks(callbacks)
        cancel()
        worker.execute { release() }
        worker.shutdown()
    }
}
