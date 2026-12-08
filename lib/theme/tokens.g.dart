// 由 design/tokens.json 生成，勿手改。生成器：scripts/gen-tokens.py
import 'dart:ui';

const lightTokens = FluentTokens(
    mica: Color(0xFFF3F3F3),
    micaAlt: Color(0xFFEDEDED),
    layer: Color(0x80FFFFFF),
    cardFill: Color(0xB2FFFFFF),
    cardStroke: Color(0x0F000000),
    flyoutFill: Color(0xB8FCFCFC),
    flyoutStroke: Color(0x0F000000),
    smoke: Color(0x4C000000),
    textPrimary: Color(0xE4000000),
    textSecondary: Color(0x9E000000),
    textTertiary: Color(0x73000000),
    textDisabled: Color(0x5C000000),
    textOnAccent: Color(0xFFFFFFFF),
    controlFill: Color(0xB2FFFFFF),
    controlFillHover: Color(0x80F9F9F9),
    controlFillPressed: Color(0x4CF9F9F9),
    controlStroke: Color(0x0F000000),
    controlStrokeStrong: Color(0x29000000),
    controlFillDisabled: Color(0x4CF9F9F9),
    accent: Color(0xFF0078D4),
    accentHover: Color(0xFF0067B8),
    accentPressed: Color(0xFF005A9E),
    accentText: Color(0xFF003E92),
    success: Color(0xFF0F7B0F),
    caution: Color(0xFF9D5D00),
    critical: Color(0xFFC42B1C),
    divider: Color(0x14000000),
    focusOuter: Color(0xE6000000),
    focusInner: Color(0xFFFFFFFF),
    selection: Color(0x470078D4)
);

const darkTokens = FluentTokens(
    mica: Color(0xFF202020),
    micaAlt: Color(0xFF272727),
    layer: Color(0x4C3A3A3A),
    cardFill: Color(0x4C3A3A3A),
    cardStroke: Color(0x17FFFFFF),
    flyoutFill: Color(0xB82C2C2C),
    flyoutStroke: Color(0x17FFFFFF),
    smoke: Color(0x4C000000),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xC4FFFFFF),
    textTertiary: Color(0x87FFFFFF),
    textDisabled: Color(0x5CFFFFFF),
    textOnAccent: Color(0xFF000000),
    controlFill: Color(0x0FFFFFFF),
    controlFillHover: Color(0x14FFFFFF),
    controlFillPressed: Color(0x0AFFFFFF),
    controlStroke: Color(0x17FFFFFF),
    controlStrokeStrong: Color(0x8AFFFFFF),
    controlFillDisabled: Color(0x0AFFFFFF),
    accent: Color(0xFF60CDFF),
    accentHover: Color(0xFF4CC2FF),
    accentPressed: Color(0xFF3AB0F0),
    accentText: Color(0xFF99EBFF),
    success: Color(0xFF6CCB5F),
    caution: Color(0xFFFCE100),
    critical: Color(0xFFFF99A4),
    divider: Color(0x14FFFFFF),
    focusOuter: Color(0xE6FFFFFF),
    focusInner: Color(0xFF000000),
    selection: Color(0x4C60CDFF)
);

class FluentTokens {
  const FluentTokens({
    required this.mica,
    required this.micaAlt,
    required this.layer,
    required this.cardFill,
    required this.cardStroke,
    required this.flyoutFill,
    required this.flyoutStroke,
    required this.smoke,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textDisabled,
    required this.textOnAccent,
    required this.controlFill,
    required this.controlFillHover,
    required this.controlFillPressed,
    required this.controlStroke,
    required this.controlStrokeStrong,
    required this.controlFillDisabled,
    required this.accent,
    required this.accentHover,
    required this.accentPressed,
    required this.accentText,
    required this.success,
    required this.caution,
    required this.critical,
    required this.divider,
    required this.focusOuter,
    required this.focusInner,
    required this.selection,
  });

  final Color mica;
  final Color micaAlt;
  final Color layer;
  final Color cardFill;
  final Color cardStroke;
  final Color flyoutFill;
  final Color flyoutStroke;
  final Color smoke;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textDisabled;
  final Color textOnAccent;
  final Color controlFill;
  final Color controlFillHover;
  final Color controlFillPressed;
  final Color controlStroke;
  final Color controlStrokeStrong;
  final Color controlFillDisabled;
  final Color accent;
  final Color accentHover;
  final Color accentPressed;
  final Color accentText;
  final Color success;
  final Color caution;
  final Color critical;
  final Color divider;
  final Color focusOuter;
  final Color focusInner;
  final Color selection;
}

class FluentTypo {
  const FluentTypo(this.size, this.line, this.weight);
  final double size; final double line; final double weight;
}

const typoCaption = FluentTypo(12.0, 16.0, 400.0);
const typoBody = FluentTypo(14.0, 20.0, 400.0);
const typoBodyStrong = FluentTypo(14.0, 20.0, 600.0);
const typoSubtitle = FluentTypo(20.0, 28.0, 600.0);
const typoTitle = FluentTypo(28.0, 36.0, 600.0);
const typoTitleLarge = FluentTypo(40.0, 52.0, 600.0);
const typoDisplay = FluentTypo(68.0, 92.0, 600.0);

class FluentDim {
  static const double radiusSmall = 2.0;
  static const double radiusControl = 4.0;
  static const double radiusOverlay = 8.0;
  static const double radiusPill = 999.0;
  static const double spaceXs = 4.0;
  static const double spaceS = 8.0;
  static const double spaceM = 12.0;
  static const double spaceL = 16.0;
  static const double spaceXl = 20.0;
  static const double spaceXxl = 24.0;
  static const double spaceXxxl = 32.0;
  static const double controlHeight = 32.0;
  static const double titleBar = 48.0;
  static const double navWidth = 280.0;
  static const double listRow = 40.0;
}
