import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

import 'host.dart';

/// flora 层：酒馆内核。
/// 布局：<app>/core/<version>/ 放内核，<app>/data/ 放用户数据，两者永不重叠。
class KernelManager {
  KernelManager._(this.appRoot);

  final Directory appRoot;

  static Future<KernelManager> create() async {
    final base = await getApplicationSupportDirectory();
    final root = Directory('${base.path}/aeroflora');
    if (!root.existsSync()) root.createSync(recursive: true);
    return KernelManager._(root);
  }

  Directory get coreRoot => Directory('${appRoot.path}/core');
  Directory get dataDir => Directory('${appRoot.path}/data')..createSync(recursive: true);
  Directory get logDir => Directory('${appRoot.path}/logs')..createSync(recursive: true);
  File get marker => File('${appRoot.path}/kernel.version');

  Future<String> bundledVersion() async {
    final v = (await rootBundle.loadString('assets/kernel/VERSION')).trim();
    if (v.isEmpty) {
      throw StateError('assets/kernel/VERSION 为空：构建时没有注入内核版本');
    }
    return v;
  }

  String? installedVersion() {
    if (!marker.existsSync()) return null;
    final v = marker.readAsStringSync().trim();
    return v.isEmpty ? null : v;
  }

  Directory coreDir(String version) => Directory('${coreRoot.path}/$version');

  /// 解压内置内核到 core/<version>/，用 staging → rename 保证不会留下半个内核。
  Future<Directory> ensure({void Function(String, int)? onProgress}) async {
    final version = await bundledVersion();
    final target = coreDir(version);
    if (installedVersion() == version && File('${target.path}/server.js').existsSync()) {
      onProgress?.call('内核已就绪', 100);
      return target;
    }

    coreRoot.createSync(recursive: true);
    final staging = Directory('${coreRoot.path}/$version.staging');
    if (staging.existsSync()) staging.deleteSync(recursive: true);
    staging.createSync(recursive: true);

    onProgress?.call('解压内核 $version', 5);
    await Host.extractBundledKernel(
      zipPath: 'assets/kernel/bouquet.zip',
      destDir: staging.path,
      fromAssets: true,
    );

    if (!File('${staging.path}/server.js').existsSync()) {
      throw StateError(
        '内核包不完整：缺少 server.js。'
        '构建前须执行 scripts/make-bouquet.sh（CI 会自动做）。',
      );
    }

    onProgress?.call('切换到内核 $version', 95);
    if (target.existsSync()) target.deleteSync(recursive: true);
    staging.renameSync(target.path);
    marker.writeAsStringSync(version);
    onProgress?.call('内核 $version 就绪', 100);
    return target;
  }
}
