package dev.aeroflora.shell

import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.zip.ZipInputStream

/**
 * 原生宿主只做两件事：加载 libnode、把内核包解到指定目录。
 * 版本管理、端口选择、健康检查都在 Dart 里，桌面端可以复用同一套逻辑。
 */
class MainActivity : FlutterActivity() {

    private val channelName = "dev.aeroflora/host"
    private val main = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "loadNode" -> try {
                        NodeBridge.ensureLoaded().getOrThrow()
                        result.success(null)
                    } catch (t: Throwable) {
                        // 失败时把实际装到设备上的 .so 列出来：下次定位不用猜
                        val installed = File(applicationInfo.nativeLibraryDir)
                            .list()?.sorted()?.joinToString("、") ?: "（目录不可读）"
                        result.error(
                            "node_load",
                            "libnode.so 加载失败：${t.message}\n" +
                                "设备上的原生库：$installed\n" +
                                "期望包含：libnode.so、libaeroflora_node.so、libc++_shared.so",
                            null
                        )
                    }

                    "startNode" -> {
                        val argv = call.argument<List<String>>("argv")
                        val cwd = call.argument<String>("cwd")
                        val env = call.argument<List<String>>("env")
                        if (argv == null || cwd == null || env == null) {
                            result.error("bad_args", "startNode 需要 argv/cwd/env", null)
                            return@setMethodCallHandler
                        }
                        val envMap = env.mapNotNull { kv ->
                            val i = kv.indexOf('=')
                            if (i <= 0) null else kv.substring(0, i) to kv.substring(i + 1)
                        }.toMap()
                        val rc = NodeBridge.start(argv, cwd, envMap)
                        result.success(rc)
                    }

                    "extractKernel" -> {
                        val asset = call.argument<String>("asset")
                        val dest = call.argument<String>("dest")
                        if (asset == null || dest == null) {
                            result.error("bad_args", "extractKernel 需要 asset/dest", null)
                            return@setMethodCallHandler
                        }
                        Thread {
                            try {
                                extract(asset, File(dest))
                                main.post { result.success(null) }
                            } catch (t: Throwable) {
                                main.post { result.error("extract_failed", t.message, null) }
                            }
                        }.start()
                    }

                    "extractZip" -> {
                        val path = call.argument<String>("path")
                        val dest = call.argument<String>("dest")
                        if (path == null || dest == null) {
                            result.error("bad_args", "extractZip 需要 path/dest", null)
                            return@setMethodCallHandler
                        }
                        Thread {
                            try {
                                val zip = File(path)
                                if (!zip.isFile) throw IOException("内核包不存在：$path")
                                zip.inputStream().use { extractStream(it, File(dest), path) }
                                main.post { result.success(null) }
                            } catch (t: Throwable) {
                                main.post { result.error("extract_failed", t.message, null) }
                            }
                        }.start()
                    }

                    "logPath" ->
                        result.success(File(filesDir, "logs/node.log").absolutePath)

                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Flutter 会把 pubspec 里声明的资源放到 assets/flutter_assets/ 下，
     * 直接用 assets.open("assets/...") 会找不到。两条路径都试，
     * 都失败就明确报错（错误信息里带候选路径，便于定位）。
     */
    private fun openAsset(path: String): java.io.InputStream {
        val candidates = listOf(path, "flutter_assets/$path")
        for (c in candidates) {
            try {
                return assets.open(c)
            } catch (_: java.io.FileNotFoundException) {
                // 换下一个候选路径，这是预期分支，不是吞异常
            }
        }
        throw IOException(
            "APK 内找不到资源：$path。已尝试：${candidates.joinToString("、")}。" +
                "请确认 pubspec.yaml 的 assets 声明与打包步骤。"
        )
    }

    private fun extract(assetPath: String, destDir: File) {
        openAsset(assetPath).use { raw -> extractStream(raw, destDir, assetPath) }
    }

    private fun extractStream(raw: java.io.InputStream, destDir: File, label: String) {
        if (!destDir.exists() && !destDir.mkdirs()) {
            throw IOException("无法创建目录：${destDir.absolutePath}")
        }
        val canonicalDest = destDir.canonicalPath + File.separator

        ZipInputStream(raw.buffered(1 shl 16)).use { zip ->
            var entry = zip.nextEntry
            var count = 0
            while (entry != null) {
                val out = File(destDir, entry.name)
                // 防目录穿越：解压目标必须仍在 dest 内
                if (!out.canonicalPath.startsWith(canonicalDest)) {
                    throw IOException("内核包含非法路径：${entry.name}")
                }
                if (entry.isDirectory) {
                    out.mkdirs()
                } else {
                    out.parentFile?.mkdirs()
                    out.outputStream().buffered(1 shl 16).use { zip.copyTo(it, 1 shl 16) }
                }
                zip.closeEntry()
                count++
                entry = zip.nextEntry
            }
            if (count == 0) throw IOException("内核包为空：$label")
        }
    }
}
