package dev.aeroflora.shell

import android.content.Context
import java.io.File
import java.io.IOException
import java.util.zip.ZipInputStream

/**
 * flora 层：酒馆内核。
 * 内核按版本落在 core/<version>/，替换整目录即可，data/ 完全不受影响。
 */
class KernelManager(private val ctx: Context) {

    private val coreRoot = File(ctx.filesDir, "core")
    private val marker = File(ctx.filesDir, "kernel.version")

    fun assetVersion(): String =
        ctx.assets.open("kernel/VERSION").bufferedReader().use { it.readText().trim() }

    fun installedVersion(): String? =
        marker.takeIf { it.isFile }?.readText()?.trim()?.takeIf { it.isNotEmpty() }

    fun coreDir(version: String) = File(coreRoot, version)

    /** 解压内置 bouquet。onProgress(阶段说明, 0..100)。 */
    fun ensure(onProgress: (String, Int) -> Unit): File {
        val version = assetVersion()
        val target = coreDir(version)
        if (installedVersion() == version && File(target, "server.js").isFile) {
            onProgress("内核已就绪", 100)
            return target
        }

        coreRoot.mkdirs()
        val staging = File(coreRoot, "$version.staging")
        staging.deleteRecursively()
        if (!staging.mkdirs()) throw IOException("无法创建暂存目录：${staging.absolutePath}")

        onProgress("解压内核 $version", 0)
        val assetPath = "kernel/bouquet.zip"
        val assetExists = runCatching { ctx.assets.open(assetPath).close() }.isSuccess
        if (!assetExists) {
            throw IOException(
                "APK 内缺少内核包 assets/$assetPath。" +
                    "本仓库不提交这个大文件：构建前须执行 scripts/make-bouquet.sh，" +
                    "或直接使用 CI 产出的 APK（CI 会自动打内核）。"
            )
        }
        ctx.assets.open(assetPath).use { raw ->
            ZipInputStream(raw.buffered(1 shl 16)).use { zip ->
                var count = 0
                var entry = zip.nextEntry
                while (entry != null) {
                    val name = entry.name
                    if (name.contains("..")) throw IOException("bouquet 内含非法路径：$name")
                    val out = File(staging, name)
                    if (entry.isDirectory) {
                        out.mkdirs()
                    } else {
                        out.parentFile?.mkdirs()
                        out.outputStream().buffered(1 shl 16).use { os -> zip.copyTo(os, 1 shl 16) }
                    }
                    zip.closeEntry()
                    count++
                    if (count % 400 == 0) onProgress("解压内核 $count 个文件", (count / 220).coerceAtMost(95))
                    entry = zip.nextEntry
                }
            }
        }

        if (!File(staging, "server.js").isFile) {
            throw IOException("内核包不完整：缺少 server.js（bouquet 打包有误）")
        }

        target.deleteRecursively()
        if (!staging.renameTo(target)) throw IOException("内核目录切换失败：${staging.absolutePath} → ${target.absolutePath}")
        marker.writeText(version)
        onProgress("内核 $version 就绪", 100)
        return target
    }
}
