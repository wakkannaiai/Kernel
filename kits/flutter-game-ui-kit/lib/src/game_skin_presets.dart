import 'package:flutter/widgets.dart';
import 'package:flutter_fluent_studio_kit/flutter_fluent_studio_kit.dart';
import 'package:flutter_svg_kit/flutter_svg_kit.dart';
import 'package:flutter_texture_kit/flutter_texture_kit.dart';

/// Four flagship anime-gacha (二游) & stylized game UI archetypes.
enum GameVisualTheme {
  tacticalTerminal('战术终端', '明日方舟风 · 切角装甲'),
  cosmicGacha('宇宙奢华', '星穹铁道风 · 星轨鎏金'),
  y2kCrtPop('CRT 潮酷', '绝区零 / Balatro · 倾斜波普'),
  occultGrimoire('神秘手札', '重返未来 1999 · 做旧羊皮');

  const GameVisualTheme(this.label, this.subtitle);
  final String label;
  final String subtitle;
}

/// Parametric 9-slice frame geometries locked at 1:1 corner proportions.
enum GameFrameStyle {
  tacticalChamfer,
  cosmicLuxury,
  y2kStreetSkew,
  occultArtDeco,
  retroPixelBevel,
}

/// Complete visual token bundle consumed by [GameStudioSkin] and game HUD widgets.
class GameThemeConfig {
  const GameThemeConfig({
    required this.theme,
    required this.palette,
    required this.secondaryAccent,
    required this.shape,
    required this.frameStyle,
    required this.textureId,
    required this.textureStrength,
    required this.ambientMode,
    required this.svgFinish,
    required this.cornerIndex,
    required this.dividerIndex,
    required this.crtEnabledByDefault,
    required this.barSkew,
    required this.barWaveAmp,
    required this.serialTag,
    required this.speakerName,
    required this.speakerRole,
    required this.dialogueText,
    required this.rarityColors,
  });

  final GameVisualTheme theme;
  final StudioSkinPalette palette;
  final Color secondaryAccent;
  final StudioSurfaceShape shape;
  final GameFrameStyle frameStyle;
  final String textureId;
  final double textureStrength;
  final AmbientWashMode ambientMode;
  final SvgMaterialFinish svgFinish;
  final int cornerIndex;
  final int dividerIndex;
  final bool crtEnabledByDefault;
  final double barSkew;
  final double barWaveAmp;
  final String serialTag;
  final String speakerName;
  final String speakerRole;
  final String dialogueText;
  final List<Color> rarityColors;

  TactileTextureSpec get textureSpec => kAllPatterns.firstWhere(
        (p) => p.id == textureId,
        orElse: () => kAllPatterns.first,
      );

  SvgOrnamentSpec get cornerOrnament =>
      kGameCornerOrnaments[cornerIndex % kGameCornerOrnaments.length];

  SvgOrnamentSpec get dividerCrest =>
      kGameDividerCrests[dividerIndex % kGameDividerCrests.length];

  static const GameThemeConfig tacticalTerminal = GameThemeConfig(
    theme: GameVisualTheme.tacticalTerminal,
    palette: StudioSkinPalette(
      isDark: true,
      canvas: Color(0xFF0E1117),
      surface: Color(0xFF151C26),
      wellSurface: Color(0xFF0A0E14),
      border: Color(0xFF2B3648),
      ink: Color(0xFFEBF2FA),
      muted: Color(0xFF8C9BB2),
      accent: Color(0xFFFF8C24),
      positive: Color(0xFF22C55E),
      warning: Color(0xFFFACC15),
      danger: Color(0xFFF43F5E),
    ),
    secondaryAccent: Color(0xFF38BDF8),
    shape: StudioSurfaceShape.chamfered,
    frameStyle: GameFrameStyle.tacticalChamfer,
    textureId: 'hex_armor_mesh',
    textureStrength: 0.115,
    ambientMode: AmbientWashMode.vignette,
    svgFinish: SvgMaterialFinish.flat,
    cornerIndex: 0,
    dividerIndex: 1,
    crtEnabledByDefault: false,
    barSkew: 0.25,
    barWaveAmp: 0.25,
    serialTag: 'PRTS // SECTOR-07',
    speakerName: '林羽 · 战术参谋',
    speakerRole: '狙击指挥 / 终端直连',
    dialogueText: '「已切入目标频段。左侧切角终端与右侧寻访面板共用同一套 DIP 皮肤契约，切换风格无需改动一行控件逻辑。」',
    rarityColors: [Color(0xFF38BDF8), Color(0xFFA855F7), Color(0xFFFFB020)],
  );

  static const GameThemeConfig cosmicGacha = GameThemeConfig(
    theme: GameVisualTheme.cosmicGacha,
    palette: StudioSkinPalette(
      isDark: true,
      canvas: Color(0xFF0D1120),
      surface: Color(0xFF161E36),
      wellSurface: Color(0xFF090D1A),
      border: Color(0xFF34416B),
      ink: Color(0xFFF4F6FF),
      muted: Color(0xFF9AA8CE),
      accent: Color(0xFFF5C451),
      positive: Color(0xFF34D399),
      warning: Color(0xFFFBBF24),
      danger: Color(0xFFFB7185),
    ),
    secondaryAccent: Color(0xFF67E8F9),
    shape: StudioSurfaceShape.ornate,
    frameStyle: GameFrameStyle.cosmicLuxury,
    textureId: 'aurora_diffusion',
    textureStrength: 0.11,
    ambientMode: AmbientWashMode.aurora,
    svgFinish: SvgMaterialFinish.goldFoil,
    cornerIndex: 2,
    dividerIndex: 0,
    crtEnabledByDefault: false,
    barSkew: 0.18,
    barWaveAmp: 0.9,
    serialTag: 'ASTRAL // EXPRESS-04',
    speakerName: '星澜 · 领航员',
    speakerRole: '量子智识 / 星轨共鸣',
    dialogueText: '「轨道跃迁能量已充盈。点击单抽寻访，观察 GLSL 光柱、冲击波与 2.5D 虹彩箔卡的协同演出吧。」',
    rarityColors: [Color(0xFF60CDFF), Color(0xFFC084FC), Color(0xFFF7C948)],
  );

  static const GameThemeConfig y2kCrtPop = GameThemeConfig(
    theme: GameVisualTheme.y2kCrtPop,
    palette: StudioSkinPalette(
      isDark: true,
      canvas: Color(0xFF0F1014),
      surface: Color(0xFF191B22),
      wellSurface: Color(0xFF090A0D),
      border: Color(0xFF3B404F),
      ink: Color(0xFFF8FAFC),
      muted: Color(0xFF9CA3AF),
      accent: Color(0xFFD8F73B),
      positive: Color(0xFF4ADE80),
      warning: Color(0xFFFACC15),
      danger: Color(0xFFFF3D7F),
    ),
    secondaryAccent: Color(0xFFFF3D7F),
    shape: StudioSurfaceShape.skewed,
    frameStyle: GameFrameStyle.y2kStreetSkew,
    textureId: 'bayer_pixel_dither',
    textureStrength: 0.105,
    ambientMode: AmbientWashMode.pure,
    svgFinish: SvgMaterialFinish.iridescence,
    cornerIndex: 0,
    dividerIndex: 1,
    crtEnabledByDefault: true,
    barSkew: 0.42,
    barWaveAmp: 0.55,
    serialTag: 'INTER-KNOT // CH-09',
    speakerName: 'Riko · 调频代理',
    speakerRole: '街头黑客 / CRT 频道',
    dialogueText: '「哔哔！显像管滤镜和倾斜波普硬阴影上线！试试承受重击，感受径向色差震屏和延迟扣血槽！」',
    rarityColors: [Color(0xFF22D3EE), Color(0xFFF472B6), Color(0xFFE8FF3B)],
  );

  static const GameThemeConfig occultGrimoire = GameThemeConfig(
    theme: GameVisualTheme.occultGrimoire,
    palette: StudioSkinPalette(
      isDark: false,
      canvas: Color(0xFFEDE2CC),
      surface: Color(0xFFF6EFE0),
      wellSurface: Color(0xFFEDE3CE),
      border: Color(0xFFB39B76),
      ink: Color(0xFF2A2018),
      muted: Color(0xFF6B5743),
      accent: Color(0xFF9E2B25),
      positive: Color(0xFF2F6F4E),
      warning: Color(0xFFA66B14),
      danger: Color(0xFFB91C1C),
    ),
    secondaryAccent: Color(0xFFB4842E),
    shape: StudioSurfaceShape.ornate,
    frameStyle: GameFrameStyle.occultArtDeco,
    textureId: 'occult_aged_parchment',
    textureStrength: 0.135,
    ambientMode: AmbientWashMode.vignette,
    svgFinish: SvgMaterialFinish.goldFoil,
    cornerIndex: 1,
    dividerIndex: 2,
    crtEnabledByDefault: false,
    barSkew: 0.0,
    barWaveAmp: 1.05,
    serialTag: 'STORM // ARCHIVE-1999',
    speakerName: '维拉 · 神秘学家',
    speakerRole: '档案记录 / 塔罗司铎',
    dialogueText: '「旧纸纤维与茶渍焦边是叙事的底色。即便是最朴素的输入框，也能在神秘学九宫格画框内焕发复古印刷质感。」',
    rarityColors: [Color(0xFF3E6F8E), Color(0xFF7D4B8C), Color(0xFFB8860B)],
  );

  static GameThemeConfig of(GameVisualTheme theme) {
    switch (theme) {
      case GameVisualTheme.tacticalTerminal:
        return tacticalTerminal;
      case GameVisualTheme.cosmicGacha:
        return cosmicGacha;
      case GameVisualTheme.y2kCrtPop:
        return y2kCrtPop;
      case GameVisualTheme.occultGrimoire:
        return occultGrimoire;
    }
  }
}
