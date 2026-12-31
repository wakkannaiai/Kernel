part 'svg_icons_core_data.dart';
part 'svg_icons_domain_data.dart';

enum SvgIconDomain {
  navigation('导航与结构'),
  actions('核心操作'),
  discovery('搜索与筛选'),
  files('文档与内容'),
  communication('协作与通讯'),
  finance('商业与财务'),
  status('状态与反馈'),
  security('安全与系统'),
  time('时间与排期'),
  aiDev('AI 与数据');

  const SvgIconDomain(this.label);
  final String label;
}

class SvgIconSpec {
  const SvgIconSpec({
    required this.id,
    required this.label,
    required this.domain,
    required this.svg,
  });

  final String id;
  final String label;
  final SvgIconDomain domain;
  final String svg;
}

String _icon24(String body) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24" fill="none" stroke-linecap="round" stroke-linejoin="round">$body</svg>';

// Unified 24x24 grid, 2px safe padding (20x20 live area), 1.5px stroke.
// Semantic color tokens remapped live via SemanticSvgColorMapper:
//   #1A1A1A = primary stroke/structure
//   #0F62FE = secondary accent / duotone fill (hidden when Outline mode is active)
final List<SvgIconSpec> kAppSvgIcons = [
  ..._kCoreAppSvgIcons,
  ..._kDomainAppSvgIcons,
];
