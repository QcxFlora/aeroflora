package dev.aeroflora.shell.ui

import android.annotation.SuppressLint
import android.app.DownloadManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Environment
import android.webkit.CookieManager
import android.webkit.URLUtil
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.Toast
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.viewinterop.AndroidView
import androidx.core.net.toUri

@SuppressLint("SetJavaScriptEnabled")
@Composable
fun TavernScreen(port: Int, onExit: () -> Unit) {
    val webViewHolder = remember { mutableStateOf<WebView?>(null) }
    val fileCallback = remember { mutableStateOf<ValueCallback<Array<Uri>>?>(null) }

    val picker = rememberLauncherForActivityResult(ActivityResultContracts.StartActivityForResult()) { result ->
        val cb = fileCallback.value
        fileCallback.value = null
        if (cb == null) return@rememberLauncherForActivityResult
        val uri = result.data?.data
        cb.onReceiveValue(if (uri != null) arrayOf(uri) else null)
    }

    AndroidView(
        modifier = Modifier.fillMaxSize(),
        factory = { ctx ->
            WebView(ctx).apply {
                settings.apply {
                    javaScriptEnabled = true
                    domStorageEnabled = true
                    databaseEnabled = true
                    useWideViewPort = true
                    loadWithOverviewMode = true
                    mediaPlaybackRequiresUserGesture = false
                    allowFileAccess = true
                    allowContentAccess = true
                    mixedContentMode = WebSettings.MIXED_CONTENT_ALWAYS_ALLOW
                }
                webChromeClient = object : WebChromeClient() {
                    override fun onShowFileChooser(
                        view: WebView?,
                        callback: ValueCallback<Array<Uri>>?,
                        params: FileChooserParams?
                    ): Boolean {
                        fileCallback.value = callback
                        val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "*/*"
                            if (params?.mode == FileChooserParams.MODE_OPEN_MULTIPLE) {
                                putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
                            }
                        }
                        picker.launch(Intent.createChooser(intent, "选择文件"))
                        return true
                    }
                }
                // 导出聊天/备份走的是下载；不接这个回调，WebView 会静默什么都不做
                setDownloadListener { url, _, contentDisposition, mimeType, _ ->
                    when {
                        url.startsWith("blob:") -> Toast.makeText(
                            ctx,
                            "blob 导出暂不支持（P3 接入）。请改用「备份」导出到应用目录。",
                            Toast.LENGTH_LONG
                        ).show()

                        url.startsWith("data:") -> Toast.makeText(
                            ctx,
                            "data: 导出暂不支持（P3 接入）",
                            Toast.LENGTH_LONG
                        ).show()

                        else -> {
                            val name = URLUtil.guessFileName(url, contentDisposition, mimeType)
                            val request = DownloadManager.Request(Uri.parse(url))
                                .setMimeType(mimeType)
                                .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                                .setDestinationInExternalFilesDir(ctx, Environment.DIRECTORY_DOWNLOADS, name)
                                .addRequestHeader("Cookie", CookieManager.getInstance().getCookie(url) ?: "")
                            (ctx.getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager).enqueue(request)
                            Toast.makeText(ctx, "已开始下载：$name", Toast.LENGTH_SHORT).show()
                        }
                    }
                }

                webViewClient = object : WebViewClient() {
                    override fun shouldOverrideUrlLoading(
                        view: WebView?,
                        url: String?
                    ): Boolean {
                        val target = url?.toUri() ?: return false
                        val host = target.host
                        if (host == "127.0.0.1" || host == "localhost") return false
                        // 外链交给系统浏览器，别把用户困在 WebView 里
                        runCatching { ctx.startActivity(Intent(Intent.ACTION_VIEW, target)) }
                        return true
                    }
                }
                loadUrl("http://127.0.0.1:$port/")
                webViewHolder.value = this
            }
        }
    )

    BackHandler {
        val web = webViewHolder.value
        if (web != null && web.canGoBack()) web.goBack() else onExit()
    }

    DisposableEffect(Unit) {
        onDispose {
            webViewHolder.value?.apply {
                stopLoading()
                destroy()
            }
            webViewHolder.value = null
        }
    }
}
