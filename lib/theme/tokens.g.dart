// 由 design/tokens.json 生成，勿手改。生成器：scripts/gen-tokens.py
import 'dart:ui';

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
    required this.acrylicTint,
    required this.acrylicTintThin,
    required this.acrylicStroke,
    required this.wallpaperA,
    required this.wallpaperB,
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
  final Color acrylicTint;
  final Color acrylicTintThin;
  final Color acrylicStroke;
  final Color wallpaperA;
  final Color wallpaperB;
}

const lightTokens = FluentTokens(
  mica: Color(0xFFFFFFFF),
  micaAlt: Color(0xFFF2F2F2),
  layer: Color(0x08000000),
  cardFill: Color(0xFFFFFFFF),
  cardStroke: Color(0xFFE1E1E1),
  flyoutFill: Color(0xE6FFFFFF),
  flyoutStroke: Color(0x1F000000),
  smoke: Color(0x66000000),
  textPrimary: Color(0xFF000000),
  textSecondary: Color(0xFF6E6E6E),
  textTertiary: Color(0xFF767676),
  textDisabled: Color(0x5C000000),
  textOnAccent: Color(0xFFFFFFFF),
  controlFill: Color(0xFFE1E1E1),
  controlFillHover: Color(0xFFE5F1FB),
  controlFillPressed: Color(0xFFCCE4F7),
  controlStroke: Color(0xFFADADAD),
  controlStrokeStrong: Color(0xFF7A7A7A),
  controlFillDisabled: Color(0xFFF2F2F2),
  accent: Color(0xFF0078D4),
  accentHover: Color(0xFF106EBE),
  accentPressed: Color(0xFF005A9E),
  accentText: Color(0xFF005A9E),
  success: Color(0xFF107C10),
  caution: Color(0xFF767676),
  critical: Color(0xFFE81123),
  divider: Color(0xFFE1E1E1),
  focusOuter: Color(0xFF000000),
  focusInner: Color(0xFFFFFFFF),
  selection: Color(0x4C0078D4),
  acrylicTint: Color(0xCCFCFCFC),
  acrylicTintThin: Color(0x99FCFCFC),
  acrylicStroke: Color(0x1A000000),
  wallpaperA: Color(0xFF0A5FA8),
  wallpaperB: Color(0xFF16324F),
);

const darkTokens = FluentTokens(
  mica: Color(0xFF000000),
  micaAlt: Color(0xFF1F1F1F),
  layer: Color(0x0AFFFFFF),
  cardFill: Color(0xFF1F1F1F),
  cardStroke: Color(0x17FFFFFF),
  flyoutFill: Color(0xE61F1F1F),
  flyoutStroke: Color(0x24FFFFFF),
  smoke: Color(0x99000000),
  textPrimary: Color(0xFFFFFFFF),
  textSecondary: Color(0xFFC5C5C5),
  textTertiary: Color(0xFFA0A0A0),
  textDisabled: Color(0x5CFFFFFF),
  textOnAccent: Color(0xFFFFFFFF),
  controlFill: Color(0xFF333333),
  controlFillHover: Color(0xFF3F3F3F),
  controlFillPressed: Color(0xFF2A2A2A),
  controlStroke: Color(0xFF5A5A5A),
  controlStrokeStrong: Color(0xFF8A8A8A),
  controlFillDisabled: Color(0xFF1F1F1F),
  accent: Color(0xFF0078D4),
  accentHover: Color(0xFF1E88E5),
  accentPressed: Color(0xFF005A9E),
  accentText: Color(0xFF4CC2FF),
  success: Color(0xFF6CCB5F),
  caution: Color(0xFFC8C8C8),
  critical: Color(0xFFFF6B6B),
  divider: Color(0xFF3A3A3A),
  focusOuter: Color(0xFFFFFFFF),
  focusInner: Color(0xFF000000),
  selection: Color(0x660078D4),
  acrylicTint: Color(0xCC1F1F1F),
  acrylicTintThin: Color(0x991F1F1F),
  acrylicStroke: Color(0x1FFFFFFF),
  wallpaperA: Color(0xFF0B2A45),
  wallpaperB: Color(0xFF101820),
);

class FluentTypo {
  const FluentTypo(this.size, this.line, this.weight);
  final double size;
  final double line;
  final double weight;
}

const typoCaption = FluentTypo(12.0, 16.0, 400.0);
const typoBody = FluentTypo(14.0, 20.0, 400.0);
const typoBodyStrong = FluentTypo(14.0, 20.0, 600.0);
const typoSubtitle = FluentTypo(20.0, 28.0, 600.0);
const typoTitle = FluentTypo(28.0, 36.0, 600.0);
const typoTitleLarge = FluentTypo(40.0, 52.0, 600.0);
const typoDisplay = FluentTypo(68.0, 92.0, 300.0);

class FluentDim {
  static const double radiusSmall = 0.0;
  static const double radiusControl = 2.0;
  static const double radiusOverlay = 4.0;
  static const double radiusPill = 999.0;
  static const double spaceXs = 4.0;
  static const double spaceS = 8.0;
  static const double spaceM = 12.0;
  static const double spaceL = 16.0;
  static const double spaceXl = 20.0;
  static const double spaceXxl = 24.0;
  static const double spaceXxxl = 32.0;
  static const double controlHeight = 32.0;
  static const double iconButton = 24.0;
  static const double toggleWidth = 40.0;
  static const double toggleHeight = 20.0;
  static const double toggleKnob = 10.0;
  static const double badgeHeight = 18.0;
  static const double sliderThumbW = 12.0;
  static const double sliderThumbH = 20.0;
  static const double layoutTitleBar = 32.0;
  static const double layoutCommandBar = 40.0;
  static const double layoutNavRow = 48.0;
  static const double layoutNavIndent = 48.0;
  static const double layoutNavWidth = 320.0;
  static const double layoutPagePadding = 24.0;
  static const double layoutContentMax = 760.0;
  static const double layoutMessageGap = 12.0;
  static const double layoutMessagePad = 12.0;
  static const double layoutAvatar = 32.0;
  static const double layoutTabStrip = 48.0;
}
