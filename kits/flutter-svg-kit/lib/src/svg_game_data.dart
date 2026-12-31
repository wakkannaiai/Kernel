import 'svg_icons_data.dart';
import 'svg_ornaments_data.dart';

String _gIcon24(String body) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24" fill="none" stroke-linecap="round" stroke-linejoin="round">$body</svg>';

// 10 game & anime gacha HUD static vector icons (24x24 grid, #1A1A1A primary / #0F62FE accent).
// Kept separate from kAppSvgIcons so enterprise catalog counts remain stable.
final List<SvgIconSpec> kGameSvgIcons = [
  SvgIconSpec(
    id: 'game_sword_blade',
    label: '战术刃',
    domain: SvgIconDomain.actions,
    svg: _gIcon24(
      '<path d="M14.5 4.5L19.5 4.5L19.5 9.5L9.5 19.5L4.5 14.5Z" fill="#0F62FE" fill-opacity="0.22" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M5 19L8.5 15.5M4.5 14.5L9.5 19.5" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M11 13L17 7" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'game_aegis_shield',
    label: '穹顶护盾',
    domain: SvgIconDomain.security,
    svg: _gIcon24(
      '<path d="M12 2.8L19.5 5.8V11.8C19.5 16.5 16.2 19.8 12 21.3C7.8 19.8 4.5 16.5 4.5 11.8V5.8Z" fill="#0F62FE" fill-opacity="0.20" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M12 6.8V16.8M8.4 11.2H15.6" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'game_arcane_staff',
    label: '奥术权杖',
    domain: SvgIconDomain.aiDev,
    svg: _gIcon24(
      '<path d="M5.5 19.5L14 11" stroke="#1A1A1A" stroke-width="1.6"/>'
      '<polygon points="16,3.2 18.2,7.2 21,8.2 17.8,10.8 16,13.5 13.8,10 11,8.2 14,6.8" fill="#0F62FE" fill-opacity="0.28" stroke="#0F62FE" stroke-width="1.4"/>'
      '<circle cx="16" cy="8.2" r="1.4" fill="#1A1A1A"/>',
    ),
  ),
  SvgIconSpec(
    id: 'game_mana_potion',
    label: '源质药剂',
    domain: SvgIconDomain.status,
    svg: _gIcon24(
      '<path d="M9.5 3.5H14.5M10.5 3.5V8L6 15.8A3 3 0 0 0 8.6 20.3H15.4A3 3 0 0 0 18 15.8L13.5 8V3.5" fill="#0F62FE" fill-opacity="0.16" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M7.6 14.5H16.4L17.4 16.5A2 2 0 0 1 15.6 19.3H8.4A2 2 0 0 1 6.6 16.5Z" fill="#0F62FE" fill-opacity="0.45"/>'
      '<circle cx="11" cy="16.4" r="1" fill="#1A1A1A"/>',
    ),
  ),
  SvgIconSpec(
    id: 'game_tactical_reticle',
    label: '战术准星',
    domain: SvgIconDomain.discovery,
    svg: _gIcon24(
      '<circle cx="12" cy="12" r="7" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<circle cx="12" cy="12" r="2.2" fill="#0F62FE" fill-opacity="0.35" stroke="#0F62FE" stroke-width="1.4"/>'
      '<path d="M12 2.5V6M12 18V21.5M2.5 12H6M18 12H21.5" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'game_gacha_star',
    label: '星芒稀有星',
    domain: SvgIconDomain.aiDev,
    svg: _gIcon24(
      '<path d="M12 2.2L14.5 9.5L21.8 12L14.5 14.5L12 21.8L9.5 14.5L2.2 12L9.5 9.5Z" fill="#0F62FE" fill-opacity="0.32" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<circle cx="12" cy="12" r="1.8" fill="#0F62FE"/>',
    ),
  ),
  SvgIconSpec(
    id: 'game_element_flame',
    label: '炽焰属性',
    domain: SvgIconDomain.status,
    svg: _gIcon24(
      '<path d="M12.2 2.8C13.5 6.8 18.2 8.8 18.2 13.8A6.2 6.2 0 1 1 5.8 13.8C5.8 10.6 7.8 8.4 9.5 6.6C9.5 8.5 10.6 9.5 10.6 9.5C11.4 7.3 12.2 5.4 12.2 2.8Z" fill="#0F62FE" fill-opacity="0.28" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M12 12.2C13.2 14.2 14.5 15 14.5 16.6A2.5 2.5 0 1 1 9.5 16.6C9.5 15 10.8 13.8 12 12.2Z" stroke="#0F62FE" stroke-width="1.3"/>',
    ),
  ),
  SvgIconSpec(
    id: 'game_element_quantum',
    label: '量子轨道',
    domain: SvgIconDomain.aiDev,
    svg: _gIcon24(
      '<ellipse cx="12" cy="12" rx="8.8" ry="3.8" transform="rotate(-35 12 12)" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<ellipse cx="12" cy="12" rx="8.8" ry="3.8" transform="rotate(35 12 12)" stroke="#0F62FE" stroke-width="1.5"/>'
      '<circle cx="12" cy="12" r="2.2" fill="#0F62FE" stroke="#1A1A1A" stroke-width="1.2"/>',
    ),
  ),
  SvgIconSpec(
    id: 'game_skull_boss',
    label: '首领危标',
    domain: SvgIconDomain.status,
    svg: _gIcon24(
      '<path d="M6.2 12A5.8 5.8 0 0 1 17.8 12V14.8L15.6 16.5V19.6H8.4V16.5L6.2 14.8Z" fill="#0F62FE" fill-opacity="0.2" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<circle cx="9.8" cy="12.2" r="1.4" fill="#0F62FE"/>'
      '<circle cx="14.2" cy="12.2" r="1.4" fill="#0F62FE"/>'
      '<path d="M10.5 19.6V17.2M13.5 19.6V17.2" stroke="#1A1A1A" stroke-width="1.4"/>',
    ),
  ),
  SvgIconSpec(
    id: 'game_crown_rank',
    label: '巅峰王冠',
    domain: SvgIconDomain.finance,
    svg: _gIcon24(
      '<path d="M3.5 17.5L5.2 7.5L9.8 12L12 5.5L14.2 12L18.8 7.5L20.5 17.5Z" fill="#0F62FE" fill-opacity="0.28" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M4 20H20" stroke="#0F62FE" stroke-width="1.7"/>',
    ),
  ),
];

// 3 game-grade top-left corner masters (32x32). Mirrored via Transform.flip onto all 4 corners.
const List<SvgOrnamentSpec> kGameCornerOrnaments = [
  SvgOrnamentSpec(
    id: 'tactical_lug',
    label: '战术锁扣角',
    subtitle: '明日方舟终端铆钉切角',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32" width="32" height="32" fill="none" stroke-linecap="square" stroke-linejoin="miter">'
        '<path d="M2 24V7L7 2H24" stroke="#1A1A1A" stroke-width="2"/>'
        '<polygon points="2,2 10,2 2,10" fill="#0F62FE" fill-opacity="0.78"/>'
        '<rect x="7" y="7" width="3.5" height="3.5" fill="#0F62FE"/>'
        '<path d="M14 5.5H20M5.5 14V20" stroke="#0F62FE" stroke-width="1.2"/>'
        '</svg>',
  ),
  SvgOrnamentSpec(
    id: 'art_deco_filigree',
    label: '神秘学装饰角',
    subtitle: '重返未来 1999 阶梯花纹',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32" width="32" height="32" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<path d="M2.5 23V6.5H6.5V2.5H23" stroke="#1A1A1A" stroke-width="1.6"/>'
        '<path d="M6.5 18.5V10.5H10.5V6.5H18.5" stroke="#0F62FE" stroke-width="1.3"/>'
        '<polygon points="10.5,10.5 13.5,10.5 10.5,13.5" fill="#0F62FE" fill-opacity="0.4"/>'
        '<circle cx="6.5" cy="6.5" r="1.4" fill="#0F62FE"/>'
        '</svg>',
  ),
  SvgOrnamentSpec(
    id: 'celestial_star_corner',
    label: '星轨星芒角',
    subtitle: '星穹铁道宇宙奢华流线',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32" width="32" height="32" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<path d="M2.5 22C2.5 11.2 11.2 2.5 22 2.5" stroke="#1A1A1A" stroke-width="1.5"/>'
        '<path d="M8.5 3.8L9.6 6.8L12.6 7.9L9.6 9L8.5 12L7.4 9L4.4 7.9L7.4 6.8Z" fill="#0F62FE" fill-opacity="0.82"/>'
        '<circle cx="17.5" cy="4" r="1.2" fill="#0F62FE"/>'
        '</svg>',
  ),
];

// 3 fixed-size game-grade central divider crests (48x16).
const List<SvgOrnamentSpec> kGameDividerCrests = [
  SvgOrnamentSpec(
    id: 'gacha_celestial_bar',
    label: '抽卡星轨饰节',
    subtitle: '星芒双翼对称中枢',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 16" width="48" height="16" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<path d="M24 1.2L26.1 6L30.8 8L26.1 10L24 14.8L21.9 10L17.2 8L21.9 6Z" fill="#0F62FE" fill-opacity="0.45" stroke="#1A1A1A" stroke-width="1.4"/>'
        '<path d="M2 8H14M34 8H46" stroke="#0F62FE" stroke-width="1.4"/>'
        '<circle cx="14" cy="8" r="1.4" fill="#1A1A1A"/>'
        '<circle cx="34" cy="8" r="1.4" fill="#1A1A1A"/>'
        '</svg>',
  ),
  SvgOrnamentSpec(
    id: 'tactical_serial_bar',
    label: '终端警戒斜纹节',
    subtitle: '工业编码与三斜杠',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 16" width="48" height="16" fill="none" stroke-linecap="square">'
        '<path d="M9 12L14 4H20L15 12Z" fill="#0F62FE" fill-opacity="0.72"/>'
        '<path d="M19 12L24 4H29L24 12Z" fill="#1A1A1A"/>'
        '<path d="M29 12L34 4H39L34 12Z" fill="#0F62FE" fill-opacity="0.42"/>'
        '<path d="M2 8H7M41 8H46" stroke="#1A1A1A" stroke-width="1.6"/>'
        '</svg>',
  ),
  SvgOrnamentSpec(
    id: 'occult_tarot_bar',
    label: '塔罗神秘菱章',
    subtitle: '维多利亚复古书页饰',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 16" width="48" height="16" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<polygon points="24,1.8 31,8 24,14.2 17,8" fill="#0F62FE" fill-opacity="0.22" stroke="#1A1A1A" stroke-width="1.4"/>'
        '<circle cx="24" cy="8" r="2.2" fill="#0F62FE"/>'
        '<path d="M11 8L7 5.5M11 8L7 10.5M37 8L41 5.5M37 8L41 10.5" stroke="#0F62FE" stroke-width="1.4"/>'
        '</svg>',
  ),
];
