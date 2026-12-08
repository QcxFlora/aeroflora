import 'package:aeroflora/theme/tokens.g.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('令牌两套主题都齐全，且不是全零', () {
    expect(lightTokens.mica, isNot(lightTokens.textPrimary));
    expect(darkTokens.mica, isNot(darkTokens.textPrimary));
    expect(lightTokens.accent.value, isNot(0));
    expect(darkTokens.accent.value, isNot(0));
  });

  test('WinUI 几何：控件高 32、控件圆角 4、浮层圆角 8', () {
    expect(FluentDim.controlHeight, 32.0);
    expect(FluentDim.radiusControl, 4.0);
    expect(FluentDim.radiusOverlay, 8.0);
  });

  test('字阶符合 WinUI：Body 14/20、Title 28/36', () {
    expect(typoBody.size, 14.0);
    expect(typoBody.line, 20.0);
    expect(typoTitle.size, 28.0);
    expect(typoTitle.line, 36.0);
  });
}
