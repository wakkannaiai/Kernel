enum PatternCategory {
  gridArch('点阵与建筑网格'),
  tacticalHud('战术与工业 HUD'),
  paperNatural('纸张与自然肌理'),
  opticalDiffusion('光学噪点与弥散'),
  heritageDamask('传统暗纹与压纹'),
  halftonePrint('半调与潮流印刷'),
  doodleSymbols('涂鸦与符号平铺'),
  scanlineGlitch('扫描与像素故障'),
  industrialMetal('精工金属材质'),
  gameAtmosphere('游戏与二游质感'),
  painterlyAdv('绘本与美少女肌理'),
  craftArtisan('手作与东方材质');

  const PatternCategory(this.label);
  final String label;
}

enum PatternEngineKind {
  nanoBanana('Nano Banana'),
  glslProcedural('GLSL 程序化'),
  svgVector('SVG 矢量平铺');

  const PatternEngineKind(this.label);
  final String label;
}

enum AmbientWashMode {
  pure('纯色画布', 0.0),
  mica('Mica 柔光', 1.0),
  aurora('极光弥散', 2.0),
  vignette('画廊暗角', 3.0);

  const AmbientWashMode(this.label, this.shaderValue);
  final String label;
  final double shaderValue;
}

enum TactileRenderMode {
  glslRelief('GLSL 微观受光', 0.0),
  softLight('50%灰 SoftLight', 1.0),
  overlay('50%灰 Overlay', 2.0),
  flat('纯色对照', -1.0);

  const TactileRenderMode(this.label, this.shaderMode);
  final String label;
  final double shaderMode;

  bool get usesTexture => shaderMode >= 0.0;
}

class TactileTextureSpec {
  const TactileTextureSpec({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.category,
    required this.engine,
    required this.bestFor,
    required this.craftNote,
    required this.recommendedStrength,
    this.assetPath,
    this.proceduralId,
    this.animated = false,
  });

  final String id;
  final String label;
  final String subtitle;
  final PatternCategory category;
  final PatternEngineKind engine;
  final String bestFor;
  final String craftNote;
  final double recommendedStrength;
  final String? assetPath;
  final int? proceduralId;
  final bool animated;
}
