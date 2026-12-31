import 'package:flutter/widgets.dart';
import 'package:flutter_fluent_studio_kit/flutter_fluent_studio_kit.dart';
import 'package:flutter_svg_kit/flutter_svg_kit.dart';
import 'package:flutter_texture_kit/flutter_texture_kit.dart';

/// Four orthogonal NPR / illustration painting idioms.
enum PaintingIdiom {
  flat('平涂插画', 'Flat Graphic · 清爽色块 + 细卡纸齿纹 + 彩色线稿'),
  cel('赛璐璐动画', 'Cel Shading · 硬边三分光影 + 交界线色相偏移'),
  semiImpasto('半厚涂 / 伪厚涂', 'Semi-Impasto · 外色线保留 + 刷毛虚实过渡'),
  impasto('厚涂油画', 'Impasto Oil · 去硬描边 + 刮刀颜料脊湿润高光');

  const PaintingIdiom(this.label, this.subtitle);
  final String label;
  final String subtitle;
}

/// Three flagship Bishōjo / Galgame ADV visual archetypes.
enum GalgameVisualStyle {
  yuzusoftPastel('果冻萌系', '柚子社风 · 马卡龙蕾丝玻璃'),
  keyWatercolor('水彩治愈', 'Key 社风 · 棉纸湿边与暖光'),
  mahoyoCinema('电影胶片', '魔法使风 · 彩绘玻璃与夜幕');

  const GalgameVisualStyle(this.label, this.subtitle);
  final String label;
  final String subtitle;
}

class GalgameThemeConfig {
  const GalgameThemeConfig({
    required this.style,
    required this.palette,
    required this.secondaryAccent,
    required this.textureId,
    required this.textureStrength,
    required this.ambientMode,
    required this.cornerIndex,
    required this.dividerIndex,
    required this.waitGlyphIndex,
    required this.komorebiWarmth,
    required this.svgFinish,
    required this.speakerName,
    required this.speakerRole,
    required this.lines,
    required this.sceneIndex,
  });

  final GalgameVisualStyle style;
  final StudioSkinPalette palette;
  final Color secondaryAccent;
  final String textureId;
  final double textureStrength;
  final AmbientWashMode ambientMode;
  final int cornerIndex;
  final int dividerIndex;
  final int waitGlyphIndex;
  final double komorebiWarmth;
  final SvgMaterialFinish svgFinish;
  final String speakerName;
  final String speakerRole;
  final List<String> lines;
  final int sceneIndex;

  TactileTextureSpec get textureSpec => kAllPatterns.firstWhere(
        (p) => p.id == textureId,
        orElse: () => kAllPatterns.first,
      );

  SvgOrnamentSpec get cornerOrnament =>
      kGalgameCornerOrnaments[cornerIndex % kGalgameCornerOrnaments.length];

  SvgOrnamentSpec get dividerCrest =>
      kGalgameDividerCrests[dividerIndex % kGalgameDividerCrests.length];

  SvgIconSpec get waitGlyph =>
      kGalgameSvgIcons[waitGlyphIndex % kGalgameSvgIcons.length];

  static const GalgameThemeConfig yuzusoftPastel = GalgameThemeConfig(
    style: GalgameVisualStyle.yuzusoftPastel,
    palette: StudioSkinPalette(
      isDark: false,
      canvas: Color(0xFFFFF4F8),
      surface: Color(0xFFFFFBFE),
      wellSurface: Color(0xFFFDE8F0),
      border: Color(0xFFECBDD0),
      ink: Color(0xFF472536),
      muted: Color(0xFF8C6275),
      accent: Color(0xFFE04884),
      positive: Color(0xFF2FA87C),
      warning: Color(0xFFD98A1F),
      danger: Color(0xFFD93654),
    ),
    secondaryAccent: Color(0xFF7C8CEB),
    textureId: 'lace_eyelet_fabric',
    textureStrength: 0.085,
    ambientMode: AmbientWashMode.mica,
    cornerIndex: 0,
    dividerIndex: 0,
    waitGlyphIndex: 0,
    komorebiWarmth: 0.92,
    svgFinish: SvgMaterialFinish.flat,
    speakerName: '樱庭 小春',
    speakerRole: '学生会书记 · 午后庭院',
    lines: [
      '「放学后的樱花坡道风好暖啊。对话框用了高通透果冻玻璃与镂空蕾丝底纹，背景立绘隐约透出来也不影响长篇阅读。」',
      '「试试点击右下角的转场按钮，百叶窗、水波纹、心形绽放都是纯 GLSL 规则图过渡，完全不用预渲染视频哦！」',
      '「还有哦，上面的桑原油画滤镜只包住了 CG 背景层，文字依然锐利清晰，不会糊成一团。」',
    ],
    sceneIndex: 0,
  );

  static const GalgameThemeConfig keyWatercolor = GalgameThemeConfig(
    style: GalgameVisualStyle.keyWatercolor,
    palette: StudioSkinPalette(
      isDark: false,
      canvas: Color(0xFFF2F6F9),
      surface: Color(0xFFFDFEFE),
      wellSurface: Color(0xFFE2EDF4),
      border: Color(0xFFBAD0E0),
      ink: Color(0xFF1F3647),
      muted: Color(0xFF5D788C),
      accent: Color(0xFF2C7DA0),
      positive: Color(0xFF2A9D8F),
      warning: Color(0xFFC9861F),
      danger: Color(0xFFC44558),
    ),
    secondaryAccent: Color(0xFFF4A261),
    textureId: 'watercolor_wet_edge',
    textureStrength: 0.125,
    ambientMode: AmbientWashMode.mica,
    cornerIndex: 1,
    dividerIndex: 1,
    waitGlyphIndex: 1,
    komorebiWarmth: 0.84,
    svgFinish: SvgMaterialFinish.flat,
    speakerName: '白鸟 汐',
    speakerRole: '天文部 · 夏日海角',
    lines: [
      '「听得到海风翻动棉纸的声音吗？这一套用的是水彩湿边晕染底纹，颜料边缘沉淀出温柔的水痕。」',
      '「切换成羽毛笔翻页符后，长文本阅读就像在翻阅一本晒过太阳的夏季手账。」',
      '「你可以点开 Log 历史回看，或者点 Hide 把对话框藏起来，安静欣赏整张海边夕阳 CG。」',
    ],
    sceneIndex: 1,
  );

  static const GalgameThemeConfig mahoyoCinema = GalgameThemeConfig(
    style: GalgameVisualStyle.mahoyoCinema,
    palette: StudioSkinPalette(
      isDark: true,
      canvas: Color(0xFF0E1220),
      surface: Color(0xFF161C31),
      wellSurface: Color(0xFF0B0E1A),
      border: Color(0xFF3E4A75),
      ink: Color(0xFFF1F4FF),
      muted: Color(0xFF9EAAD0),
      accent: Color(0xFFE8B86D),
      positive: Color(0xFF4ADE80),
      warning: Color(0xFFFBBF24),
      danger: Color(0xFFFB7185),
    ),
    secondaryAccent: Color(0xFF818CF8),
    textureId: 'stained_glass_lead',
    textureStrength: 0.135,
    ambientMode: AmbientWashMode.vignette,
    cornerIndex: 2,
    dividerIndex: 2,
    waitGlyphIndex: 3,
    komorebiWarmth: 0.18,
    svgFinish: SvgMaterialFinish.goldFoil,
    speakerName: '苍崎 澄',
    speakerRole: '洋馆之夜 · 映画模式',
    lines: [
      '「夜幕与彩绘玻璃铅条在微光里折射出冷冽层次。现在试着开启右侧的 NVL 全屏排版开关吧。」',
      '「打破传统底栏对话框后，文本像剧场版字幕一样铺陈在整幅画面之上，配合桑原笔触与月光散景更具电影感。」',
      '「而且右侧那组企业 Fluent 控件依然零改动，只需注入 GalgameSkin 就能同步化身洋馆玻璃面板。」',
    ],
    sceneIndex: 2,
  );

  static GalgameThemeConfig of(GalgameVisualStyle style) {
    switch (style) {
      case GalgameVisualStyle.yuzusoftPastel:
        return yuzusoftPastel;
      case GalgameVisualStyle.keyWatercolor:
        return keyWatercolor;
      case GalgameVisualStyle.mahoyoCinema:
        return mahoyoCinema;
    }
  }
}
