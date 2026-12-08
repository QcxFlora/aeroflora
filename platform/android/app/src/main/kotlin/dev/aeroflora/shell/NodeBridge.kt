package dev.aeroflora.shell

import android.util.Log

/**
 * 与 libnode.so 的唯一通道。
 * 顺序不能反：先 libnode，再 launcher（launcher 链接了 libnode 的 node::Start）。
 */
object NodeBridge {
    private const val TAG = "AerofloraNode"

    @Volatile
    private var loaded = false

    fun ensureLoaded(): Result<Unit> {
        if (loaded) return Result.success(Unit)
        return runCatching {
            System.loadLibrary("node")
            System.loadLibrary("libc++_shared")
            System.loadLibrary("aeroflora_node")
            loaded = true
            Log.i(TAG, "libnode.so 与 launcher 已加载")
        }
    }

    fun isLoaded() = loaded

    private external fun nativeStart(argv: Array<String>, cwd: String, env: Array<String>): Int

    /** 返回 0 表示线程已拉起；非 0 见 node_launcher.cpp 的错误码。 */
    fun start(argv: List<String>, cwd: String, env: Map<String, String>): Int {
        check(loaded) { "NodeBridge 未加载：必须先调用 ensureLoaded()" }
        return nativeStart(
            argv.toTypedArray(),
            cwd,
            env.map { "${it.key}=${it.value}" }.toTypedArray()
        )
    }
}
