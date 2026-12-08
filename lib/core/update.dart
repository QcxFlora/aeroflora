import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'host.dart';
import 'kernel.dart';

/// 花束清单：一份 bouquet.zip + 校验信息。
/// 由 CI 为每个上游 tag 生成并作为 Release 资产发布，不自造版本号。
class BouquetInfo {
  const BouquetInfo({
    required this.version,
    required this.url,
    required this.sha256,
    required this.stTag,
    this.minShell,
    this.notes,
  });

  final String version;
  final Uri url;
  final String sha256;
  final String stTag;
  final String? minShell;
  final String? notes;

  factory BouquetInfo.fromJson(Map<String, dynamic> json) {
    String need(String key) {
      final v = json[key];
      if (v is! String || v.trim().isEmpty) {
        throw FormatException('花束清单缺少字段：$key');
      }
      return v.trim();
    }

    final sha = need('sha256').toLowerCase();
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(sha)) {
      throw FormatException('sha256 不是 64 位十六进制：${json['sha256']}');
    }
    final rawUrl = need('url');
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || !uri.hasScheme) {
      throw FormatException('url 非法：$rawUrl');
    }
    return BouquetInfo(
      version: need('version'),
      url: uri,
      sha256: sha,
      stTag: need('stTag'),
      minShell: json['minShell'] as String?,
      notes: json['notes'] as String?,
    );
  }
}

/// 语义化版本比较：只比较前三段数字，其余忽略。
/// 返回 -1 / 0 / 1。非法版本号直接抛错——静默当作 0 会让"升级"变成"降级"。
int compareVersions(String a, String b) {
  List<int> parse(String v) {
    final core = v.split('+').first.split('-').first;
    final parts = core.split('.');
    final out = <int>[];
    for (var i = 0; i < 3; i++) {
      if (i >= parts.length) {
        out.add(0);
        continue;
      }
      final n = int.tryParse(parts[i]);
      if (n == null) throw FormatException('版本号非法：$v');
      out.add(n);
    }
    return out;
  }

  final x = parse(a);
  final y = parse(b);
  for (var i = 0; i < 3; i++) {
    if (x[i] != y[i]) return x[i] < y[i] ? -1 : 1;
  }
  return 0;
}

String sha256OfFile(File file) {
  final digest = sha256.convert(file.readAsBytesSync());
  return digest.toString();
}

class KernelUpdater {
  KernelUpdater(this.kernel);

  final KernelManager kernel;

  Future<BouquetInfo> fetchLatest(Uri feed) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final req = await client.getUrl(feed);
      req.headers.set('Accept', 'application/json');
      final res = await req.close();
      if (res.statusCode != 200) {
        throw HttpException('取花束清单失败：HTTP ${res.statusCode}', uri: feed);
      }
      final body = await res.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('花束清单不是 JSON 对象');
      }
      return BouquetInfo.fromJson(decoded);
    } finally {
      client.close(force: true);
    }
  }

  /// 下载 → 校验 → 解压到 staging → 原子切换。
  /// 任何一步失败都抛错并保留旧内核，绝不留下"半个内核"。
  Future<Directory> install(
    BouquetInfo info, {
    required String shellVersion,
    void Function(String message, int progress)? onProgress,
  }) async {
    if (info.minShell != null && compareVersions(shellVersion, info.minShell!) < 0) {
      throw StateError(
        '这个内核要求外壳 ${info.minShell}，当前是 $shellVersion：'
        '必须更新外壳 APK，只换内核不行。',
      );
    }

    final current = kernel.installedVersion();
    if (current != null) {
      final cmp = compareVersions(info.version, current);
      if (cmp == 0) return kernel.coreDir(info.version);
      if (cmp < 0) {
        throw StateError('拒绝降级：已安装 $current，清单给的是 ${info.version}');
      }
    }

    final tmpDir = Directory('${kernel.appRoot.path}/tmp')..createSync(recursive: true);
    final zip = File('${tmpDir.path}/bouquet-${info.version}.zip');
    if (zip.existsSync()) zip.deleteSync();

    onProgress?.call('下载内核 ${info.version}', 5);
    await _download(info.url, zip, onProgress);

    onProgress?.call('校验完整性', 60);
    final actual = sha256OfFile(zip);
    if (actual != info.sha256) {
      zip.deleteSync();
      throw StateError('内核包校验失败：期望 ${info.sha256}，实际 $actual。已删除，未做任何切换。');
    }

    final staging = Directory('${kernel.coreRoot.path}/${info.version}.staging');
    if (staging.existsSync()) staging.deleteSync(recursive: true);
    staging.createSync(recursive: true);

    onProgress?.call('解压内核 ${info.version}', 70);
    await Host.extractZip(path: zip.path, destDir: staging.path);

    if (!File('${staging.path}/server.js').existsSync()) {
      staging.deleteSync(recursive: true);
      throw StateError('内核包不完整：缺少 server.js');
    }
    if (!Directory('${staging.path}/node_modules/express').existsSync()) {
      staging.deleteSync(recursive: true);
      throw StateError('内核包缺少依赖（node_modules/express）：这不是可运行的花束');
    }

    onProgress?.call('切换内核', 95);
    final target = kernel.coreDir(info.version);
    if (target.existsSync()) target.deleteSync(recursive: true);
    staging.renameSync(target.path);

    // 记录上一版，供回滚
    if (current != null) {
      File('${kernel.appRoot.path}/kernel.prev').writeAsStringSync(current);
    }
    kernel.marker.writeAsStringSync(info.version);
    zip.deleteSync();

    onProgress?.call('内核 ${info.version} 已就绪', 100);
    return target;
  }

  Future<void> _download(Uri url, File dest, void Function(String, int)? onProgress) async {
    final client = HttpClient()..connectionDelay = const Duration(milliseconds: 200);
    try {
      final req = await client.getUrl(url);
      final res = await req.close();
      if (res.statusCode != 200) {
        throw HttpException('下载失败：HTTP ${res.statusCode}', uri: url);
      }
      final total = res.contentLength;
      final sink = dest.openWrite();
      var received = 0;
      await for (final chunk in res) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          onProgress?.call('下载内核', 5 + (received * 55 ~/ total));
        }
      }
      await sink.flush();
      await sink.close();
      if (total > 0 && received != total) {
        throw StateError('下载不完整：应为 $total 字节，实际 $received');
      }
    } finally {
      client.close(force: true);
    }
  }

  /// 回滚到上一版；没有上一版就返回 false（不伪装成功）。
  bool rollback() {
    final prev = File('${kernel.appRoot.path}/kernel.prev');
    if (!prev.existsSync()) return false;
    final version = prev.readAsStringSync().trim();
    if (version.isEmpty || !kernel.coreDir(version).existsSync()) return false;
    kernel.marker.writeAsStringSync(version);
    return true;
  }

  /// 只保留最近 [keep] 个内核目录，其余删掉（用户数据在 data/，不受影响）。
  void prune({int keep = 2}) {
    if (!kernel.coreRoot.existsSync()) return;
    final dirs = kernel.coreRoot
        .listSync()
        .whereType<Directory>()
        .where((d) => !d.path.endsWith('.staging'))
        .toList()
      ..sort((a, b) => compareVersions(
            a.path.split('/').last,
            b.path.split('/').last,
          ));

    final current = kernel.installedVersion();
    while (dirs.length > keep) {
      final victim = dirs.first;
      if (current != null && victim.path.endsWith('/$current')) break;
      victim.deleteSync(recursive: true);
      dirs.removeAt(0);
    }
  }
}
