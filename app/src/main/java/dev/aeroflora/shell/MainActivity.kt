package dev.aeroflora.shell

import android.content.Intent
import android.os.Bundle
import android.webkit.WebView
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import dev.aeroflora.shell.ui.BloomScreen
import dev.aeroflora.shell.ui.DarkPalette
import dev.aeroflora.shell.ui.LightPalette
import dev.aeroflora.shell.ui.LocalFluent
import dev.aeroflora.shell.ui.MicaSurface
import dev.aeroflora.shell.ui.TavernScreen

class MainActivity : ComponentActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WebView.setWebContentsDebuggingEnabled(true)

        val server = (application as App).server
        server.start()

        setContent {
            val state by server.state.collectAsState()
            var showTavern by rememberSaveable { mutableStateOf(false) }
            val palette = if (isSystemInDarkTheme()) DarkPalette else LightPalette

            CompositionLocalProvider(LocalFluent provides palette) {
                MicaSurface {
                    val running = state as? ServerController.State.Running
                    if (showTavern && running != null) {
                        TavernScreen(port = running.port, onExit = { showTavern = false })
                    } else {
                        BloomScreen(
                            state = state,
                            onEnter = { showTavern = true },
                            onRestart = { relaunch() }
                        )
                    }
                }
            }
        }
    }

    /** Node 的 V8 一个进程只能启动一次，改配置后必须换进程，不做"假装重启"。 */
    private fun relaunch() {
        val intent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)
        }
        startActivity(intent)
        Runtime.getRuntime().exit(0)
    }
}
