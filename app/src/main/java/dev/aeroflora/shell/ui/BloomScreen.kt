package dev.aeroflora.shell.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import dev.aeroflora.shell.ServerController

@Composable
fun BloomScreen(
    state: ServerController.State,
    onEnter: () -> Unit,
    onRestart: () -> Unit,
) {
    val p = LocalFluent.current

    Column(
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp, vertical = 28.dp)
    ) {
        FluentText("Aeroflora", FluentType.titleLarge)
        Spacer(Modifier.height(4.dp))
        FluentText("酒馆外壳 · 换一束花，就是换一个内核", FluentType.caption, p.textTertiary)

        Spacer(Modifier.height(24.dp))

        FluentCard(Modifier.fillMaxWidth()) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Box(
                    Modifier
                        .size(10.dp)
                        .clip(CircleShape)
                        .background(statusColor(state))
                )
                Spacer(Modifier.width(10.dp))
                FluentText(statusTitle(state), FluentType.subtitle)
            }
            Spacer(Modifier.height(8.dp))
            FluentText(statusDetail(state), FluentType.body, p.textSecondary)

            if (state is ServerController.State.Preparing) {
                Spacer(Modifier.height(12.dp))
                FluentProgress(state.progress / 100f)
                Spacer(Modifier.height(6.dp))
                FluentText("${state.progress}%", FluentType.caption, p.textTertiary)
            }
            if (state is ServerController.State.Running) {
                Spacer(Modifier.height(12.dp))
                FluentText("内核 ${state.version} · 端口 ${state.port}", FluentType.caption, p.textTertiary)
            }
        }

        Spacer(Modifier.height(16.dp))

        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            FluentButton("进入酒馆", primary = true, enabled = state is ServerController.State.Running, onClick = onEnter)
            FluentButton("重启外壳", onClick = onRestart)
        }

        if (state is ServerController.State.Failed) {
            Spacer(Modifier.height(16.dp))
            FluentCard(Modifier.fillMaxWidth()) {
                FluentText("失败原因", FluentType.bodyStrong, p.critical)
                Spacer(Modifier.height(6.dp))
                FluentText(state.message, FluentType.body, p.textSecondary)
                Spacer(Modifier.height(12.dp))
                FluentText("node.log（末尾）", FluentType.bodyStrong)
                Spacer(Modifier.height(6.dp))
                FluentText(
                    text = state.detail,
                    style = TextStyle(fontSize = 11.sp, lineHeight = 15.sp, fontFamily = FontFamily.Monospace),
                    color = p.textTertiary
                )
            }
        }

        Spacer(Modifier.height(28.dp))
        FluentText("Aero 层随 APK 走，flora 层可整体替换；你的角色卡与聊天记录在 data/ 里，不受内核更新影响。", FluentType.caption, p.textTertiary)
    }
}

@Composable
private fun statusColor(state: ServerController.State): Color = when (state) {
    is ServerController.State.Failed -> LocalFluent.current.critical
    is ServerController.State.Running -> LocalFluent.current.success
    is ServerController.State.Booting -> LocalFluent.current.caution
    else -> LocalFluent.current.textTertiary
}

private fun statusTitle(state: ServerController.State): String = when (state) {
    ServerController.State.Idle -> "待启动"
    is ServerController.State.Preparing -> "准备内核"
    is ServerController.State.Booting -> "正在启动酒馆"
    is ServerController.State.Running -> "已就绪"
    is ServerController.State.Failed -> "启动失败"
}

private fun statusDetail(state: ServerController.State): String = when (state) {
    ServerController.State.Idle -> "尚未开始"
    is ServerController.State.Preparing -> state.message
    is ServerController.State.Booting -> state.message
    is ServerController.State.Running -> "酒馆已在本机运行，进入后即正常使用。"
    is ServerController.State.Failed -> "外壳没有假装成功：下面是真实错误，修好再启动。"
}
