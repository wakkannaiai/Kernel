import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import 'package:flutter_shader_kit/flutter_shader_kit.dart';
import 'package:flutter_svg_kit/flutter_svg_kit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'game_juice_physics.dart';
import 'game_shapes_and_frames.dart';
import 'game_skin_presets.dart';
import 'gacha_models.dart';

export 'gacha_models.dart';

/// Interactive anime-gacha (二游) pull reveal stage combining:
/// 1) `GachaRarityBeamStage` descending pillar / nova / god rays,
/// 2) Card overshoot slam + staggered rarity star burst,
/// 3) Interactive 2.5D `GameTiltCard` with holographic foil & dossier flip.
class GachaRevealShowcase extends StatefulWidget {
  const GachaRevealShowcase({
    super.key,
    required this.config,
    this.onPullEvent,
  });

  final GameThemeConfig config;
  final ValueChanged<GachaRarity>? onPullEvent;

  @override
  State<GachaRevealShowcase> createState() => _GachaRevealShowcaseState();
}

class _GachaRevealShowcaseState extends State<GachaRevealShowcase>
    with SingleTickerProviderStateMixin {
  final math.Random _rng = math.Random(42);
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
    value: 1.0,
  );
  GachaUnitData _active = kDemoGachaRoster.first;
  List<GachaRarity> _tenPullResults = const [];
  bool _showDossier = false;

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  void _triggerSingle(GachaRarity targetRarity) {
    final matches = kDemoGachaRoster.where((u) => u.rarity == targetRarity).toList();
    final pick = matches[_rng.nextInt(matches.length)];
    setState(() {
      _active = pick;
      _tenPullResults = const [];
      _showDossier = false;
    });
    _reveal.forward(from: 0.0);
    widget.onPullEvent?.call(targetRarity);
    GameJuiceScope.maybeOf(context)?.onRareReveal?.call(targetRarity.code);
  }

  void _triggerTenPull() {
    final List<GachaRarity> pulls = List.generate(10, (i) {
      if (i == 9) return GachaRarity.ssr;
      final roll = _rng.nextDouble();
      if (roll > 0.85) return GachaRarity.ssr;
      if (roll > 0.45) return GachaRarity.sr;
      return GachaRarity.r;
    });
    setState(() {
      _tenPullResults = pulls;
      _active = kDemoGachaRoster.firstWhere((u) => u.rarity == GachaRarity.ssr);
      _showDossier = false;
    });
    _reveal.forward(from: 0.0);
    widget.onPullEvent?.call(GachaRarity.ssr);
    GameJuiceScope.maybeOf(context)?.onRareReveal?.call('10x SSR');
  }

  Color _rarityColor(GachaRarity r) => widget.config.rarityColors[r.shaderIndex];

  @override
  Widget build(BuildContext context) {
    final cfg = widget.config;
    final p = cfg.palette;
    final Color rCol = _rarityColor(_active.rarity);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 292,
          child: ClipPath(
            clipper: GameContourClipper(shape: cfg.shape, chamfer: 12.0, skewRatio: 0.03),
            child: AnimatedBuilder(
              animation: _reveal,
              builder: (_, _) {
                final double t = _reveal.value;
                final double cardIn = ((t - 0.36) / 0.44).clamp(0.0, 1.0);
                final double slamScale = cardIn <= 0 ? 0.0 : Curves.easeOutBack.transform(cardIn);
                return GachaRarityBeamStage(
                  progress: t,
                  rarity: _active.rarity.shaderIndex,
                  primaryColor: rCol,
                  time: t * 6.0,
                  child: Stack(
                    children: [
                      Center(
                        child: Opacity(
                          opacity: cardIn.clamp(0.0, 1.0),
                          child: Transform.scale(
                            scale: slamScale.clamp(0.0, 1.2),
                            child: SizedBox(
                              width: 248,
                              height: 232,
                              child: GameTiltCard(
                                foilEnabled: _active.rarity == GachaRarity.ssr,
                                rarityGlowColor: _active.rarity == GachaRarity.r ? null : rCol,
                                onTap: () => setState(() => _showDossier = !_showDossier),
                                child: _showDossier
                                    ? _buildDossierBack(cfg, rCol)
                                    : _buildCardFront(cfg, rCol, t),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xB80A0D16),
                            border: Border.all(
                              color: Color.lerp(rCol, const Color(0xFFFFFFFF), 0.25)!.withValues(alpha: 0.72),
                              width: 0.9,
                            ),
                          ),
                          child: Text(
                            '${_active.rarity.code} · ${cfg.serialTag}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                              color: Color.lerp(rCol, const Color(0xFFFFFFFF), 0.35)!,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 10,
                        right: 12,
                        child: Text(
                          _showDossier ? '点击翻回立绘面' : '悬停 2.5D 倾角 · 点击看养成档案',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Color(0xE6FFFFFF)),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _actionPill(cfg, '单抽 SSR', _rarityColor(GachaRarity.ssr), () => _triggerSingle(GachaRarity.ssr)),
            _actionPill(cfg, '单抽 SR', _rarityColor(GachaRarity.sr), () => _triggerSingle(GachaRarity.sr)),
            _actionPill(cfg, '单抽 R', _rarityColor(GachaRarity.r), () => _triggerSingle(GachaRarity.r)),
            _actionPill(cfg, '十连模拟', p.accent, _triggerTenPull, filled: true),
            _actionPill(
              cfg,
              _showDossier ? '显示卡面' : '养成档案',
              p.muted,
              () => setState(() => _showDossier = !_showDossier),
            ),
          ],
        ),
        if (_tenPullResults.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(
            key: const Key('gacha-ten-pull-strip'),
            children: _tenPullResults.map((r) {
              final c = _rarityColor(r);
              return Expanded(
                child: Container(
                  height: 22,
                  margin: const EdgeInsets.only(right: 3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.withValues(alpha: 0.2),
                    border: Border.all(color: c, width: r == GachaRarity.ssr ? 1.4 : 0.9),
                  ),
                  child: Text(
                    r.code,
                    style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: c),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _actionPill(
    GameThemeConfig cfg,
    String label,
    Color accent,
    VoidCallback onTap, {
    bool filled = false,
  }) {
    final p = cfg.palette;
    final onFill = accent.computeLuminance() < 0.42
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF0E1117);
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => GameJuiceScope.maybeOf(context)?.onHoverTick?.call(),
        child: NineSliceGameFrame(
          style: cfg.frameStyle,
          fillColor: filled ? accent : p.wellSurface,
          borderColor: accent,
          accentColor: accent,
          secondaryAccent: cfg.secondaryAccent,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          compact: true,
          highlighted: filled,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: filled ? onFill : p.ink,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCardFront(GameThemeConfig cfg, Color rCol, double timeline) {
    final p = cfg.palette;
    return NineSliceGameFrame(
      style: cfg.frameStyle,
      fillColor: p.surface,
      borderColor: rCol,
      accentColor: rCol,
      secondaryAccent: cfg.secondaryAccent,
      padding: const EdgeInsets.all(14),
      highlighted: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                _active.faction,
                style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 1.0, color: p.muted),
              ),
              const Spacer(),
              if (_active.isNew)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  color: const Color(0xFFFF3D7F),
                  child: const Text(
                    'NEW',
                    style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Color(0xFFFFFFFF)),
                  ),
                ),
            ],
          ),
          const Spacer(),
          Center(
            child: KernelSvgIcon(
              spec: kGameSvgIcons[_active.elementIconIndex % kGameSvgIcons.length],
              size: 56,
              primaryColor: p.ink,
              accentColor: rCol,
              finish: _active.rarity == GachaRarity.ssr ? SvgMaterialFinish.goldFoil : cfg.svgFinish,
              isDarkOverride: p.isDark,
            ),
          ),
          const Spacer(),
          Text(
            _active.name,
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: p.ink),
          ),
          Text(
            _active.title,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: p.muted),
          ),
          const SizedBox(height: 6),
          Row(
            children: List.generate(_active.rarity.stars, (idx) {
              final double appear = ((timeline - 0.52 - idx * 0.06) / 0.16).clamp(0.0, 1.0);
              return Transform.scale(
                scale: Curves.easeOutBack.transform(appear),
                child: Padding(
                  padding: const EdgeInsets.only(right: 3),
                  child: Icon(LucideIcons.star, size: 14, color: rCol),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildDossierBack(GameThemeConfig cfg, Color rCol) {
    final p = cfg.palette;
    return NineSliceGameFrame(
      style: cfg.frameStyle,
      fillColor: p.wellSurface,
      borderColor: rCol,
      accentColor: rCol,
      secondaryAccent: cfg.secondaryAccent,
      padding: const EdgeInsets.all(14),
      highlighted: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '养成档案 · ${_active.name}',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: rCol),
          ),
          const SizedBox(height: 8),
          _statRow('ATK 攻击', _active.atk, rCol, p.ink, p.muted),
          _statRow('DEF 防御', _active.def, cfg.secondaryAccent, p.ink, p.muted),
          _statRow('SPD 速度', _active.spd, p.positive, p.ink, p.muted),
          _statRow('CRIT 暴击', _active.crit, p.warning, p.ink, p.muted),
          const Spacer(),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: _active.traits.map((tr) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(border: Border.all(color: rCol.withValues(alpha: 0.65))),
                child: Text(tr, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: p.ink)),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _statRow(String label, int val, Color color, Color ink, Color muted) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(width: 60, child: Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: muted))),
          Expanded(
            child: Container(
              height: 7,
              color: color.withValues(alpha: 0.16),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(widthFactor: val / 100.0, child: ColoredBox(color: color)),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 24,
            child: Text(
              '$val',
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: ink),
            ),
          ),
        ],
      ),
    );
  }
}
