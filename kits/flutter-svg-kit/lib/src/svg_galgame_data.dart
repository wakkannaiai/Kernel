import 'svg_icons_data.dart';
import 'svg_ornaments_data.dart';

String _vnIcon24(String body) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24" fill="none" stroke-linecap="round" stroke-linejoin="round">$body</svg>';

// 10 Bishōjo / Galgame ADV static vector icons & wait-for-click motifs (24x24 grid).
// Semantic tokens: #1A1A1A primary, #0F62FE accent (tintable + GLSL foil compatible).
final List<SvgIconSpec> kGalgameSvgIcons = [
  SvgIconSpec(
    id: 'adv_sakura_petal',
    label: '樱花瓣',
    domain: SvgIconDomain.status,
    svg: _vnIcon24(
      '<path d="M12 20.5C6.5 16.8 4.8 11.8 6.8 6.8C8.2 3.5 10.6 3.5 12 6.2C13.4 3.5 15.8 3.5 17.2 6.8C19.2 11.8 17.5 16.8 12 20.5Z" fill="#0F62FE" fill-opacity="0.28" stroke="#1A1A1A" stroke-width="1.4"/>'
      '<path d="M12 7.5V16.5" stroke="#0F62FE" stroke-width="1.2"/>',
    ),
  ),
  SvgIconSpec(
    id: 'adv_quill_feather',
    label: '羽毛笔翻页符',
    domain: SvgIconDomain.files,
    svg: _vnIcon24(
      '<path d="M19.5 4.5C13.5 4.5 8.5 8.2 6.2 14.5L4.5 19.5L9.5 17.8C15.8 15.5 19.5 10.5 19.5 4.5Z" fill="#0F62FE" fill-opacity="0.22" stroke="#1A1A1A" stroke-width="1.4"/>'
      '<path d="M4.5 19.5L15.8 8.2" stroke="#0F62FE" stroke-width="1.4"/>',
    ),
  ),
  SvgIconSpec(
    id: 'adv_four_leaf_clover',
    label: '四叶草',
    domain: SvgIconDomain.status,
    svg: _vnIcon24(
      '<circle cx="9.2" cy="9.2" r="3.4" fill="#0F62FE" fill-opacity="0.22" stroke="#1A1A1A" stroke-width="1.3"/>'
      '<circle cx="14.8" cy="9.2" r="3.4" fill="#0F62FE" fill-opacity="0.22" stroke="#1A1A1A" stroke-width="1.3"/>'
      '<circle cx="9.2" cy="14.8" r="3.4" fill="#0F62FE" fill-opacity="0.22" stroke="#1A1A1A" stroke-width="1.3"/>'
      '<circle cx="14.8" cy="14.8" r="3.4" fill="#0F62FE" fill-opacity="0.22" stroke="#1A1A1A" stroke-width="1.3"/>'
      '<path d="M12 15.5C12 18.2 13.8 19.8 16.2 20.5" stroke="#0F62FE" stroke-width="1.4"/>',
    ),
  ),
  SvgIconSpec(
    id: 'adv_crescent_moon',
    label: '新月夜章',
    domain: SvgIconDomain.time,
    svg: _vnIcon24(
      '<path d="M17.5 15.8A7.2 7.2 0 1 1 8.2 6.5A5.8 5.8 0 0 0 17.5 15.8Z" fill="#0F62FE" fill-opacity="0.28" stroke="#1A1A1A" stroke-width="1.4"/>'
      '<path d="M16.5 4.8L17.2 6.8L19.2 7.5L17.2 8.2L16.5 10.2L15.8 8.2L13.8 7.5L15.8 6.8Z" fill="#0F62FE"/>',
    ),
  ),
  SvgIconSpec(
    id: 'adv_ribbon_bow',
    label: '缎带蝴蝶结',
    domain: SvgIconDomain.status,
    svg: _vnIcon24(
      '<path d="M12 12C9 8.2 4.2 7.5 4.2 11.2C4.2 14.2 8.8 14.2 12 12Z" fill="#0F62FE" fill-opacity="0.28" stroke="#1A1A1A" stroke-width="1.4"/>'
      '<path d="M12 12C15 8.2 19.8 7.5 19.8 11.2C19.8 14.2 15.2 14.2 12 12Z" fill="#0F62FE" fill-opacity="0.28" stroke="#1A1A1A" stroke-width="1.4"/>'
      '<path d="M10.5 13.5L7.5 19.5M13.5 13.5L16.5 19.5" stroke="#0F62FE" stroke-width="1.4"/>'
      '<circle cx="12" cy="12" r="1.8" fill="#0F62FE" stroke="#1A1A1A" stroke-width="1.2"/>',
    ),
  ),
  SvgIconSpec(
    id: 'adv_auto_play',
    label: 'Auto 自动阅读',
    domain: SvgIconDomain.actions,
    svg: _vnIcon24(
      '<circle cx="12" cy="12" r="8.2" stroke="#1A1A1A" stroke-width="1.4"/>'
      '<polygon points="10,8.2 16.5,12 10,15.8" fill="#0F62FE" fill-opacity="0.35" stroke="#0F62FE" stroke-width="1.3"/>',
    ),
  ),
  SvgIconSpec(
    id: 'adv_fast_skip',
    label: 'Skip 快进',
    domain: SvgIconDomain.actions,
    svg: _vnIcon24(
      '<polygon points="4.5,7 11.5,12 4.5,17" fill="#0F62FE" fill-opacity="0.28" stroke="#1A1A1A" stroke-width="1.4"/>'
      '<polygon points="11.8,7 18.8,12 11.8,17" fill="#0F62FE" fill-opacity="0.28" stroke="#0F62FE" stroke-width="1.4"/>'
      '<path d="M19.8 7V17" stroke="#1A1A1A" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'adv_backlog_scroll',
    label: 'Log 历史回看',
    domain: SvgIconDomain.files,
    svg: _vnIcon24(
      '<path d="M6.5 5.5H17.5V18.5H6.5Z" fill="#0F62FE" fill-opacity="0.16" stroke="#1A1A1A" stroke-width="1.4"/>'
      '<path d="M9.2 9.2H14.8M9.2 12.2H14.8M9.2 15.2H12.5" stroke="#0F62FE" stroke-width="1.4"/>',
    ),
  ),
  SvgIconSpec(
    id: 'adv_voice_replay',
    label: 'Voice 语音重播',
    domain: SvgIconDomain.communication,
    svg: _vnIcon24(
      '<polygon points="5.5,9.5 9.5,9.5 14,5.8 14,18.2 9.5,14.5 5.5,14.5" fill="#0F62FE" fill-opacity="0.24" stroke="#1A1A1A" stroke-width="1.4"/>'
      '<path d="M17 9.2A4 4 0 0 1 17 14.8M19.2 6.8A7.2 7.2 0 0 1 19.2 17.2" stroke="#0F62FE" stroke-width="1.4"/>',
    ),
  ),
  SvgIconSpec(
    id: 'adv_hide_eye',
    label: 'Hide 隐藏界面',
    domain: SvgIconDomain.discovery,
    svg: _vnIcon24(
      '<path d="M3.5 12C6.2 7.6 9 5.8 12 5.8C15 5.8 17.8 7.6 20.5 12C17.8 16.4 15 18.2 12 18.2C9 18.2 6.2 16.4 3.5 12Z" stroke="#1A1A1A" stroke-width="1.4"/>'
      '<circle cx="12" cy="12" r="2.8" fill="#0F62FE" fill-opacity="0.30" stroke="#0F62FE" stroke-width="1.3"/>',
    ),
  ),
];

// 3 Galgame corner ornaments (32x32). Mirrored via Transform.flip onto all 4 corners.
const List<SvgOrnamentSpec> kGalgameCornerOrnaments = [
  SvgOrnamentSpec(
    id: 'lace_scallop_corner',
    label: '蕾丝扇贝角花',
    subtitle: '萌系信笺与柔美镂空边',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32" width="32" height="32" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<path d="M3 22A5 5 0 0 1 8 17A5 5 0 0 1 13 12A5 5 0 0 1 18 7A5 5 0 0 1 23 2" stroke="#1A1A1A" stroke-width="1.4"/>'
        '<circle cx="7.5" cy="7.5" r="2.6" fill="#0F62FE" fill-opacity="0.28" stroke="#0F62FE" stroke-width="1.3"/>'
        '<circle cx="14.5" cy="5.5" r="1.1" fill="#0F62FE"/>'
        '<circle cx="5.5" cy="14.5" r="1.1" fill="#0F62FE"/>'
        '</svg>',
  ),
  SvgOrnamentSpec(
    id: 'rose_vine_corner',
    label: '藤蔓手账角饰',
    subtitle: '治愈水彩花叶卷须',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32" width="32" height="32" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<path d="M3 23C3 11 11 3 23 3" stroke="#1A1A1A" stroke-width="1.4"/>'
        '<path d="M7.5 14.5C5.2 11.2 6.8 6.8 11.2 7.2C14.8 7.5 13.5 12.2 7.5 14.5Z" fill="#0F62FE" fill-opacity="0.32" stroke="#0F62FE" stroke-width="1.2"/>'
        '<circle cx="18.5" cy="4.2" r="1.2" fill="#0F62FE"/>'
        '</svg>',
  ),
  SvgOrnamentSpec(
    id: 'ribbon_frame_corner',
    label: '星夜丝带角',
    subtitle: '魔法使映画极细几何线',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32" width="32" height="32" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<path d="M3 24V3H24" stroke="#1A1A1A" stroke-width="1.3"/>'
        '<path d="M7 18V7H18" stroke="#0F62FE" stroke-width="1.1"/>'
        '<polygon points="7,4.5 9.5,7 7,9.5 4.5,7" fill="#0F62FE" fill-opacity="0.55"/>'
        '</svg>',
  ),
];

// 3 Galgame divider crests (48x16).
const List<SvgOrnamentSpec> kGalgameDividerCrests = [
  SvgOrnamentSpec(
    id: 'sakura_lace_bar',
    label: '樱花蕾丝分隔章',
    subtitle: '三瓣轻花与虚线珠串',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 16" width="48" height="16" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<circle cx="24" cy="8" r="4.2" fill="#0F62FE" fill-opacity="0.28" stroke="#1A1A1A" stroke-width="1.3"/>'
        '<circle cx="24" cy="8" r="1.3" fill="#0F62FE"/>'
        '<path d="M3 8H16M32 8H45" stroke="#0F62FE" stroke-width="1.2" stroke-dasharray="2 3"/>'
        '</svg>',
  ),
  SvgOrnamentSpec(
    id: 'ribbon_knot_bar',
    label: '丝带结饰节',
    subtitle: '柔美手账双翼结',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 16" width="48" height="16" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<path d="M24 8C20 4 15.5 4.2 15.5 8C15.5 11.8 20 12 24 8Z" fill="#0F62FE" fill-opacity="0.28" stroke="#1A1A1A" stroke-width="1.2"/>'
        '<path d="M24 8C28 4 32.5 4.2 32.5 8C32.5 11.8 28 12 24 8Z" fill="#0F62FE" fill-opacity="0.28" stroke="#1A1A1A" stroke-width="1.2"/>'
        '<circle cx="24" cy="8" r="1.6" fill="#0F62FE"/>'
        '</svg>',
  ),
  SvgOrnamentSpec(
    id: 'crescent_clock_bar',
    label: '新月钟表饰节',
    subtitle: '夜间电影叙事切线',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 16" width="48" height="16" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<circle cx="24" cy="8" r="5" stroke="#1A1A1A" stroke-width="1.3"/>'
        '<path d="M24 4.8V8L26.6 9.6" stroke="#0F62FE" stroke-width="1.3"/>'
        '<path d="M3 8H16M32 8H45" stroke="#1A1A1A" stroke-width="1.1"/>'
        '</svg>',
  ),
];
