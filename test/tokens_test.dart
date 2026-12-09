import 'dart:convert';
import 'dart:io';

import 'package:aeroflora/theme/tokens.g.dart';
import 'package:flutter_test/flutter_test.dart';

/// 令牌一致性：生成物必须与 design/tokens.json 完全一致。
/// 这条测试的目的不是"测个数字"，而是保证「唯一真源」这句话是真的——
/// 谁手改了 tokens.g.dart 或忘了重新生成，这里都会红。
void main() {
  final design = jsonDecode(File('design/tokens.json').readAsStringSync()) as Map<String, dynamic>;

  double num2d(dynamic v) => (v as num).toDouble();

  test('生成的尺寸与 design/tokens.json 一致', () {
    expect(FluentDim.controlHeight, num2d(design['size']['controlHeight']));
    expect(FluentDim.radiusControl, num2d(design['radius']['control']));
    expect(FluentDim.radiusOverlay, num2d(design['radius']['overlay']));
    expect(FluentDim.spaceM, num2d(design['space']['m']));
  });

  test('生成的字阶与 design/tokens.json 一致', () {
    for (final entry in {'body': typoBody, 'title': typoTitle, 'caption': typoCaption}.entries) {
      final spec = design['type'][entry.key] as Map<String, dynamic>;
      expect(entry.value.size, num2d(spec['size']), reason: '${entry.key} 字号');
      expect(entry.value.line, num2d(spec['line']), reason: '${entry.key} 行高');
      expect(entry.value.weight, num2d(spec['weight']), reason: '${entry.key} 字重');
    }
  });

  test('Windows 10 规范值（改这些等于换设计语言，必须有意识）', () {
    expect(FluentDim.radiusControl, 2.0, reason: 'WinUI 2.2 ControlCornerRadius = 2');
    expect(FluentDim.radiusOverlay, 4.0, reason: 'WinUI 2.2 OverlayCornerRadius = 4（浮层与对话框）');
    expect(FluentDim.controlHeight, 32.0, reason: 'ButtonMinHeight = 32');
    expect(FluentDim.layoutTitleBar, 32.0, reason: 'Learn《Title bar design》：标准标题栏 32px');
    expect(typoBody.size, 14.0);
    expect(typoBody.line, 20.0);
  });

  test('明暗两套主题都有真实取值，且正文与底色不同', () {
    expect(lightTokens.mica, isNot(lightTokens.textPrimary));
    expect(darkTokens.mica, isNot(darkTokens.textPrimary));
    expect(lightTokens.accent.value, isNot(0));
    expect(darkTokens.accent.value, isNot(0));
    // Acrylic 三件套必须存在，否则 chrome 会退化成纯色板
    expect(lightTokens.acrylicTint.value, isNot(0));
    expect(darkTokens.acrylicTint.value, isNot(0));
  });
}
