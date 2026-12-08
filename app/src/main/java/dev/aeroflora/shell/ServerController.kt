package dev.aeroflora.shell

import android.content.Context
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch
import java.io.File
import java.net.HttpURLConnection
import java.net.URL

/**
 * 负责把 flora 层拉起来：解包 → 起 Node → 等健康检查。
 * 失败必须落到 Failed，不允许"看起来在跑但实际没起来"。
 */
class ServerController(private val ctx: Context) {

    sealed interface State {
        data object Idle : State
        data class Preparing(val message: String, val progress: Int) : State
        data class Booting(val message: String) : State
        data class Running(val port: Int, val version: String) : State
        data class Failed(val message: String, val detail: String) : State
    }

    private val kernel = KernelManager(ctx)
    private val dataDir = File(ctx.filesDir, "data").apply { mkdirs() }
    private val logDir = File(ctx.filesDir, "logs").apply { mkdirs() }
    private val nodeLog = File(logDir, "node.log")

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    private val _state = MutableStateFlow<State>(State.Idle)
    val state: StateFlow<State> = _state

    @Volatile private var launched = false

    fun start() {
        if (launched) return
        launched = true
        scope.launch { boot() }
    }

    private fun boot() {
        try {
            val version = kernel.assetVersion()
            _state.value = State.Preparing("准备内核", 0)
            val core = kernel.ensure { msg, p -> _state.value = State.Preparing(msg, p) }

            val port = pickPort(8000)
            _state.value = State.Booting("启动 Node 运行时…")

            if (nodeLog.exists() && nodeLog.length() > 2L * 1024 * 1024) nodeLog.delete()

            val argv = listOf(
                "node", "server.js",
                "--port", port.toString(),
                "--listen", "false",
                "--dataRoot", dataDir.absolutePath,
                // 不弹浏览器：嵌入式环境没有浏览器，open() 会走 child_process，在 nodejs-mobile 上不可用
                "--browserLaunchEnabled", "false"
            )
            val env = mapOf(
                "NODE_ENV" to "production",
                "HOME" to ctx.filesDir.absolutePath,
                "TMPDIR" to ctx.cacheDir.absolutePath,
                "AEROFLORA_LOG" to nodeLog.absolutePath
            )
            val rc = NodeBridge.start(argv, core.absolutePath, env)
            if (rc != 0) {
                throw IllegalStateException("Node 启动失败，native 返回码 $rc（-2 chdir 失败 / -3 线程创建失败）")
            }

            _state.value = State.Booting("酒馆正在编译前端，首次启动需要几分钟…")
            waitHealthy(port, timeoutMs = 360_000)
            _state.value = State.Running(port, version)
        } catch (t: Throwable) {
            _state.value = State.Failed(
                message = t.message ?: t.javaClass.simpleName,
                detail = logTail()
            )
        }
    }

    private fun pickPort(preferred: Int): Int {
        for (p in preferred until preferred + 20) {
            try {
                java.net.ServerSocket().use { s ->
                    s.bind(java.net.InetSocketAddress("127.0.0.1", p))
                    return p
                }
            } catch (_: Exception) {
                // 端口被占，试下一个；这是正常流程，不是异常吞掉
            }
        }
        throw IllegalStateException("8000-8019 端口全部被占用，无法启动酒馆")
    }

    private fun waitHealthy(port: Int, timeoutMs: Long) {
        val deadline = System.currentTimeMillis() + timeoutMs
        var lastError = "未知"
        while (System.currentTimeMillis() < deadline) {
            if (!nodeLog.exists()) {
                Thread.sleep(500)
                continue
            }
            try {
                val conn = (URL("http://127.0.0.1:$port/").openConnection() as HttpURLConnection).apply {
                    connectTimeout = 2000
                    readTimeout = 2000
                    instanceFollowRedirects = false
                    requestMethod = "GET"
                }
                val code = conn.responseCode
                conn.disconnect()
                if (code in 200..399) return
                lastError = "HTTP $code"
            } catch (e: Exception) {
                lastError = e.message ?: e.javaClass.simpleName
            }
            Thread.sleep(700)
        }
        throw IllegalStateException("等待酒馆就绪超时（$lastError）。最后日志：\n${logTail()}")
    }

    fun logTail(lines: Int = 40): String {
        if (!nodeLog.isFile) return "（暂无日志：node.log 未生成，Node 可能在写出第一行前就退出了）"
        return runCatching {
            nodeLog.readLines().takeLast(lines).joinToString("\n")
        }.getOrElse { "读取日志失败：${it.message}" }
    }
}
