import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';

import 'core/kernel.dart';
import 'core/server.dart';
import 'theme/fluent.dart';
import 'theme/tokens.g.dart';
import 'ui/bloom.dart';
import 'ui/tavern.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AerofloraApp());
}

class AerofloraApp extends StatefulWidget {
  const AerofloraApp({super.key});

  @override
  State<AerofloraApp> createState() => _AerofloraAppState();
}

class _AerofloraAppState extends State<AerofloraApp> {
  ServerController? _server;
  String? _bootError;
  bool _inTavern = false;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    try {
      final kernel = await KernelManager.create();
      final server = ServerController(kernel);
      if (!mounted) return;
      setState(() => _server = server);
      await server.start();
    } catch (e) {
      if (!mounted) return;
      setState(() => _bootError = '外壳初始化失败：$e');
    }
  }

  /// Node 的 V8 一个进程只能启动一次，改配置后必须换进程，不做"假装重启"。
  void _restart() {
    setState(() {
      _server = null;
      _bootError = null;
      _inTavern = false;
    });
    _boot();
  }

  @override
  Widget build(BuildContext context) {
    final dark = PlatformDispatcher.instance.platformBrightness == Brightness.dark;
    final palette = FluentPalette(dark ? darkTokens : lightTokens, dark ? Brightness.dark : Brightness.light);
    final tokens = palette.tokens;

    return FluentScope(
      palette: palette,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Aeroflora',
        theme: ThemeData(
          useMaterial3: false,
          scaffoldBackgroundColor: tokens.mica,
          brightness: palette.brightness,
        ),
        home: MicaSurface(
          // Flutter 在 debug 下给"没有 Material/DefaultTextStyle 的 Text"画黄色双下划线。
          // 这层透明 Material 就是给它一个正经的文本上下文，不是视觉装饰。
          child: Material(
            type: MaterialType.transparency,
            child: SafeArea(
            child: AnimatedBuilder(
              animation: _server ?? const AlwaysStoppedAnimation<double>(0),
              builder: (context, _) {
                final server = _server;
                if (_bootError != null) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(FluentDim.spaceXl),
                      child: Text(_bootError!,
                          style: typeStyle(typoBody).copyWith(color: tokens.critical)),
                    ),
                  );
                }
                if (server == null) {
                  return const Center(child: CircularProgressIndicator(strokeWidth: 2));
                }

                final running = server.state is ServerRunning;
                if (_inTavern && running) {
                  return TavernScreen(port: (server.state as ServerRunning).port);
                }
                return BloomScreen(
                  state: server.state,
                  onEnter: () => setState(() => _inTavern = true),
                  onRestart: _restart,
                );
              },
            ),
            ),
          ),
        ),
      ),
    );
  }
}
