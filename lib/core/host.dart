import 'dart:io';

import 'package:flutter/services.dart';

/// 平台宿主：只做三件平台相关的事。
/// 其余逻辑（内核版本、解压流程、端口选择、健康检查）都在 Dart 里，桌面端可复用。
class Host {
  static const _channel = MethodChannel('dev.aeroflora/host');

  static bool get isAndroid => Platform.isAndroid;

  /// 加载 libnode.so 与 JNI 桥。失败必须抛出可读原因，不允许"继续但没加载"。
  static Future<void> loadNode() async {
    if (!isAndroid) return;
    await _channel.invokeMethod<void>('loadNode');
  }

  /// 起 Node。返回 0 表示线程已拉起；非 0 是原生错误码。
  static Future<int> startNode({
    required List<String> argv,
    required String cwd,
    required Map<String, String> env,
  }) async {
    if (isAndroid) {
      final rc = await _channel.invokeMethod<int>('startNode', {
        'argv': argv,
        'cwd': cwd,
        'env': env.entries.map((e) => '${e.key}=${e.value}').toList(),
      });
      return rc ?? -99;
    }
    // 桌面：直接跑随包的 node 二进制，路径由 kernel 决定
    final exe = env['AEROFLORA_NODE'];
    if (exe == null || !File(exe).existsSync()) {
      throw StateError('桌面端缺少 node 可执行文件：$exe');
    }
    final result = await Process.start(exe, argv.skip(1).toList(),
        workingDirectory: cwd, environment: env, mode: ProcessStartMode.detached);
    return result.pid > 0 ? 0 : -1;
  }

  /// 解压 APK 内置的内核包（Android 上必须走原生，因为 asset 在 APK 内部，且 28k 文件不能一次性读进内存）。
  static Future<void> extractBundledKernel({
    required String zipPath,
    required String destDir,
    required bool fromAssets,
  }) async {
    if (isAndroid && fromAssets) {
      await _channel.invokeMethod<void>('extractKernel', {
        'asset': zipPath,
        'dest': destDir,
      });
      return;
    }
    final result = await Process.run('unzip', ['-qo', zipPath, '-d', destDir]);
    if (result.exitCode != 0) {
      throw StateError('解压失败（unzip ${result.exitCode}）：${result.stderr}');
    }
  }

  static Future<void> extractZip({
    required String path,
    required String destDir,
  }) async {
    if (isAndroid) {
      await _channel.invokeMethod<void>('extractZip', {
        'path': path,
        'dest': destDir,
      });
      return;
    }
    final result = await Process.run('unzip', ['-qo', path, '-d', destDir]);
    if (result.exitCode != 0) {
      throw StateError('解压失败（unzip ${result.exitCode}）：${result.stderr}');
    }
  }

  static Future<String> logPath() async {
    if (isAndroid) {
      final p = await _channel.invokeMethod<String>('logPath');
      if (p == null) throw StateError('原生层未返回日志路径');
      return p;
    }
    return '/tmp/aeroflora-node.log';
  }
}
