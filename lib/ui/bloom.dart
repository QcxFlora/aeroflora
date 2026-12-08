import 'package:flutter/material.dart';

import '../core/server.dart';
import '../theme/fluent.dart';
import '../theme/tokens.g.dart';

/// Bloom：外壳控制台。
/// 只呈现 ServerController 的真实状态；失败时把日志末尾原样给出来，
/// 不做“看起来正常”的假象。
class BloomScreen extends StatelessWidget {
  const BloomScreen({
    super.key,
    required this.state,
    required this.onEnter,
    required this.onRestart,
  });

  final ServerState state;
  final VoidCallback onEnter;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final t = FluentScope.of(context).tokens;

    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: FluentDim.spaceXl,
        vertical: FluentDim.spaceXxl,
      ),
      children: [
        Text('Aeroflora', style: typeStyle(typoTitleLarge).copyWith(color: t.textPrimary)),
        const SizedBox(height: FluentDim.spaceXs),
        Text(
          '酒馆外壳 · 换一束花，就是换一个内核',
          style: typeStyle(typoCaption).copyWith(color: t.textTertiary),
        ),
        const SizedBox(height: FluentDim.spaceXxl),

        FluentCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StatusDot(color: _statusColor(state, t)),
                  const SizedBox(width: FluentDim.spaceM),
                  Text(_statusTitle(state),
                      style: typeStyle(typoSubtitle).copyWith(color: t.textPrimary)),
                ],
              ),
              const SizedBox(height: FluentDim.spaceS),
              Text(_statusDetail(state),
                  style: typeStyle(typoBody).copyWith(color: t.textSecondary)),
              if (state is ServerPreparing) ...[
                const SizedBox(height: FluentDim.spaceM),
                FluentProgress(value: (state as ServerPreparing).progress / 100.0),
                const SizedBox(height: FluentDim.spaceXs),
                Text('${(state as ServerPreparing).progress}%',
                    style: typeStyle(typoCaption).copyWith(color: t.textTertiary)),
              ],
              if (state is ServerRunning) ...[
                const SizedBox(height: FluentDim.spaceM),
                Text(
                  '内核 ${(state as ServerRunning).version} · 端口 ${(state as ServerRunning).port}',
                  style: typeStyle(typoCaption).copyWith(color: t.textTertiary),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: FluentDim.spaceL),

        Row(
          children: [
            FluentButton(
              label: '进入酒馆',
              primary: true,
              onPressed: state is ServerRunning ? onEnter : null,
            ),
            const SizedBox(width: FluentDim.spaceS),
            FluentButton(label: '重启外壳', onPressed: onRestart),
          ],
        ),

        if (state is ServerFailed) ...[
          const SizedBox(height: FluentDim.spaceL),
          FluentCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('失败原因', style: typeStyle(typoBodyStrong).copyWith(color: t.critical)),
                const SizedBox(height: FluentDim.spaceXs),
                Text((state as ServerFailed).message,
                    style: typeStyle(typoBody).copyWith(color: t.textSecondary)),
                const SizedBox(height: FluentDim.spaceM),
                Text('node.log（末尾）',
                    style: typeStyle(typoBodyStrong).copyWith(color: t.textPrimary)),
                const SizedBox(height: FluentDim.spaceXs),
                SelectableText(
                  (state as ServerFailed).logTail,
                  style: typeStyle(typoCaption).copyWith(
                    color: t.textTertiary,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Color _statusColor(ServerState s, FluentTokens t) => switch (s) {
        ServerFailed() => t.critical,
        ServerRunning() => t.success,
        ServerBooting() || ServerPreparing() => t.caution,
        ServerIdle() => t.textTertiary,
      };

  String _statusTitle(ServerState s) => switch (s) {
        ServerIdle() => '待启动',
        ServerPreparing() => '准备内核',
        ServerBooting() => '正在启动酒馆',
        ServerRunning() => '已就绪',
        ServerFailed() => '启动失败',
      };

  String _statusDetail(ServerState s) => switch (s) {
        ServerIdle() => '尚未开始',
        ServerPreparing(:final message) => message,
        ServerBooting(:final message) => message,
        ServerRunning() => '酒馆已在本机运行，进入后即正常使用。',
        ServerFailed() => '外壳没有假装成功：下面是真实错误，修好再启动。',
      };
}
