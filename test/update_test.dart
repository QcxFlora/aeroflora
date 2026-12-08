import 'dart:io';

import 'package:aeroflora/core/update.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('版本比较', () {
    test('按段比较，不是字符串比较', () {
      expect(compareVersions('1.19.1', '1.19.2'), -1);
      expect(compareVersions('1.19.10', '1.19.9'), 1);
      expect(compareVersions('0.1.9', '0.1.10'), -1);
      expect(compareVersions('1.19.2', '1.19.2'), 0);
    });

    test('缺省段按 0 处理', () {
      expect(compareVersions('1.2', '1.2.0'), 0);
      expect(compareVersions('2', '1.9.9'), 1);
    });

    test('非法版本号抛错，不静默当 0', () {
      expect(() => compareVersions('1.x.0', '1.0.0'), throwsFormatException);
    });
  });

  group('花束清单解析', () {
    Map<String, dynamic> valid() => {
          'version': '1.19.2',
          'url': 'https://example.com/bouquet.zip',
          'sha256': 'a' * 64,
          'stTag': '1.19.2',
          'minShell': '0.1.0',
        };

    test('合法清单', () {
      final info = BouquetInfo.fromJson(valid());
      expect(info.version, '1.19.2');
      expect(info.url.host, 'example.com');
      expect(info.minShell, '0.1.0');
    });

    test('缺字段必须报错（不能拿空值继续下）', () {
      for (final key in ['version', 'url', 'sha256', 'stTag']) {
        final json = valid()..remove(key);
        expect(() => BouquetInfo.fromJson(json), throwsFormatException, reason: '缺少 $key');
      }
    });

    test('sha256 必须是 64 位十六进制', () {
      final json = valid()..['sha256'] = 'abc';
      expect(() => BouquetInfo.fromJson(json), throwsFormatException);
    });

    test('url 必须是绝对地址', () {
      final json = valid()..['url'] = 'not-a-url';
      expect(() => BouquetInfo.fromJson(json), throwsFormatException);
    });
  });

  test('sha256OfFile 与标准值一致', () {
    final f = File('${Directory.systemTemp.path}/aeroflora-sha-test.txt')
      ..writeAsStringSync('abc');
    // "abc" 的 SHA-256 是固定值，用来确认我们没有把 hex 拼错
    expect(
      sha256OfFile(f),
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
    );
    f.deleteSync();
  });
}
