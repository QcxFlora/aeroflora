package dev.aeroflora.shell.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

/**
 * Fluent 2 / WinUI 3 令牌。
 * 这是 P2 之前的手写版，值取自 WinUI 主题资源；P2 会改成由 tokens.json 生成，
 * 届时本文件只剩"语义别名 → 组件"的映射，不再出现字面量。
 *
 * 已知偏差（不是遗忘）：
 * - Segoe UI Variable 无法随包分发（专有字体），回退 Android 系统无衬线体；
 * - Mica 在 Android 上无合成器支持，用静态渐变近似（WinUI 在关闭透明效果时同样回退实色）。
 */
@Immutable
data class FluentPalette(
    val mica: Color,
    val micaTint: Color,
    val cardFill: Color,
    val cardStroke: Color,
    val textPrimary: Color,
    val textSecondary: Color,
    val textTertiary: Color,
    val controlFill: Color,
    val controlFillPressed: Color,
    val controlStroke: Color,
    val accentFill: Color,
    val accentFillPressed: Color,
    val onAccent: Color,
    val success: Color,
    val caution: Color,
    val critical: Color,
)

val LightPalette = FluentPalette(
    mica = Color(0xFFF3F3F3),
    micaTint = Color(0xFFEDEDED),
    cardFill = Color(0xB3FFFFFF),
    cardStroke = Color(0x0F000000),
    textPrimary = Color(0xE4000000),
    textSecondary = Color(0x9E000000),
    textTertiary = Color(0x72000000),
    controlFill = Color(0xB3FFFFFF),
    controlFillPressed = Color(0x4D000000),
    controlStroke = Color(0x14000000),
    accentFill = Color(0xFF0078D4),
    accentFillPressed = Color(0xFF005FB8),
    onAccent = Color(0xFFFFFFFF),
    success = Color(0xFF0F7B0F),
    caution = Color(0xFF9D5D00),
    critical = Color(0xFFC42B1C),
)

val DarkPalette = FluentPalette(
    mica = Color(0xFF202020),
    micaTint = Color(0xFF272727),
    cardFill = Color(0x4D3A3A3A),
    cardStroke = Color(0x18FFFFFF),
    textPrimary = Color(0xFFFFFFFF),
    textSecondary = Color(0xC5FFFFFF),
    textTertiary = Color(0x87FFFFFF),
    controlFill = Color(0x0FFFFFFF),
    controlFillPressed = Color(0x1FFFFFFF),
    controlStroke = Color(0x18FFFFFF),
    accentFill = Color(0xFF0078D4),
    accentFillPressed = Color(0xFF2C8FE0),
    onAccent = Color(0xFFFFFFFF),
    success = Color(0xFF6CCB5F),
    caution = Color(0xFFFCE100),
    critical = Color(0xFFFF99A4),
)

val LocalFluent = compositionLocalOf { LightPalette }

object FluentType {
    // WinUI 字阶：全程零字距（Fluent 靠 Segoe 的光学尺寸，不靠 tracking）
    val caption = TextStyle(fontSize = 12.sp, lineHeight = 16.sp)
    val body = TextStyle(fontSize = 14.sp, lineHeight = 20.sp)
    val bodyStrong = TextStyle(fontSize = 14.sp, lineHeight = 20.sp, fontWeight = FontWeight.SemiBold)
    val subtitle = TextStyle(fontSize = 20.sp, lineHeight = 28.sp, fontWeight = FontWeight.SemiBold)
    val title = TextStyle(fontSize = 28.sp, lineHeight = 36.sp, fontWeight = FontWeight.SemiBold)
    val titleLarge = TextStyle(fontSize = 40.sp, lineHeight = 52.sp, fontWeight = FontWeight.SemiBold)
}

@Composable
fun FluentText(
    text: String,
    style: TextStyle,
    color: Color = LocalFluent.current.textPrimary,
    modifier: Modifier = Modifier,
) {
    BasicText(
        text = text,
        modifier = modifier,
        style = style.copy(color = color, fontFamily = FontFamily.SansSerif)
    )
}

/** Mica 基底：窗口背景只铺这一层，内容再叠卡片。 */
@Composable
fun MicaSurface(modifier: Modifier = Modifier, content: @Composable BoxScope.() -> Unit) {
    val p = LocalFluent.current
    Box(
        modifier = modifier
            .fillMaxSize()
            .background(Brush.verticalGradient(listOf(p.mica, p.micaTint))),
        content = content
    )
}

/** 卡片：8px 圆角 + 1px CardStroke，不用阴影（WinUI 的层次靠边而不是投影）。 */
@Composable
fun FluentCard(modifier: Modifier = Modifier, content: @Composable ColumnScope.() -> Unit) {
    val p = LocalFluent.current
    Column(
        modifier = modifier
            .clip(RoundedCornerShape(8.dp))
            .background(p.cardFill)
            .border(1.dp, p.cardStroke, RoundedCornerShape(8.dp))
            .padding(16.dp),
        content = content
    )
}

/** 控件：32dp 高、4px 圆角，主/次按钮只差填充。 */
@Composable
fun FluentButton(
    text: String,
    primary: Boolean = false,
    enabled: Boolean = true,
    onClick: () -> Unit,
) {
    val p = LocalFluent.current
    val interaction = remember { MutableInteractionSource() }
    val pressed by interaction.collectIsPressedAsState()

    val bg = when {
        !enabled -> p.controlFill.copy(alpha = 0.4f)
        primary && pressed -> p.accentFillPressed
        primary -> p.accentFill
        pressed -> p.controlFillPressed
        else -> p.controlFill
    }
    val fg = if (primary) p.onAccent else p.textPrimary

    Row(
        modifier = Modifier
            .height(32.dp)
            .clip(RoundedCornerShape(4.dp))
            .background(bg)
            .border(1.dp, if (primary) Color.Transparent else p.controlStroke, RoundedCornerShape(4.dp))
            .clickable(interactionSource = interaction, indication = null, enabled = enabled, onClick = onClick)
            .padding(horizontal = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        FluentText(text, FluentType.body, if (enabled) fg else fg.copy(alpha = 0.4f))
    }
}

@Composable
fun FluentProgress(value: Float) {
    val p = LocalFluent.current
    Box(
        Modifier
            .fillMaxWidth()
            .height(3.dp)
            .clip(RoundedCornerShape(1.5.dp))
            .background(p.controlStroke)
    ) {
        Box(
            Modifier
                .fillMaxWidth(value.coerceIn(0f, 1f))
                .fillMaxHeight()
                .background(p.accentFill)
        )
    }
}

/** 状态点：Success / Caution / Critical 三态，不用彩色文字表达状态。 */
@Composable
fun StatusDot(color: Color) {
    Box(
        Modifier
            .size(8.dp)
            .clip(RoundedCornerShape(4.dp))
            .background(color)
    )
}
