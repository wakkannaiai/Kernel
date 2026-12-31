class SvgOrnamentSpec {
  const SvgOrnamentSpec({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.svg,
  });

  final String id;
  final String label;
  final String subtitle;
  final String svg;
}

// 4 single top-left corner masters (32x32). Mirrored via Transform.flip onto all 4 corners.
const List<SvgOrnamentSpec> kCornerOrnaments = [
  SvgOrnamentSpec(
    id: 'hud_bracket',
    label: 'HUD 取景角',
    subtitle: '精密工业折线 + 基准点',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32" width="32" height="32" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<path d="M2.5 18V5.5L5.5 2.5H18" stroke="#1A1A1A" stroke-width="1.5"/>'
        '<path d="M6.5 12V7.8L7.8 6.5H12" stroke="#0F62FE" stroke-width="1.5"/>'
        '<circle cx="21.5" cy="2.5" r="1.1" fill="#0F62FE"/>'
        '</svg>',
  ),
  SvgOrnamentSpec(
    id: 'chamfer_foil',
    label: '金融双层切角',
    subtitle: '年报烫金质感双斜边',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32" width="32" height="32" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<polygon points="2.5,2.5 14,2.5 2.5,14" fill="#0F62FE" fill-opacity="0.18"/>'
        '<path d="M2.5 21V2.5H21" stroke="#1A1A1A" stroke-width="1.5"/>'
        '<path d="M2.5 12.5L12.5 2.5" stroke="#0F62FE" stroke-width="1.5"/>'
        '<path d="M7.5 16V7.5H16" stroke="#1A1A1A" stroke-width="1.1"/>'
        '</svg>',
  ),
  SvgOrnamentSpec(
    id: 'arch_hairline',
    label: '建筑十字准星',
    subtitle: '蓝图工程十字刻度线',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32" width="32" height="32" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<path d="M6.5 2.5v16M2.5 6.5h16" stroke="#1A1A1A" stroke-width="1.5"/>'
        '<circle cx="6.5" cy="6.5" r="2.2" fill="#0F62FE" fill-opacity="0.22" stroke="#0F62FE" stroke-width="1.5"/>'
        '<path d="M13 4.8v3.4M4.8 13h3.4" stroke="#0F62FE" stroke-width="1.5"/>'
        '</svg>',
  ),
  SvgOrnamentSpec(
    id: 'editorial_filigree',
    label: '精装双弧角花',
    subtitle: '几何对称弧线 + 菱钉',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32" width="32" height="32" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<path d="M2.5 22V10.5A8 8 0 0 1 10.5 2.5H22" stroke="#1A1A1A" stroke-width="1.5"/>'
        '<path d="M6.5 16.5A10 10 0 0 1 16.5 6.5" stroke="#0F62FE" stroke-width="1.5"/>'
        '<polygon points="7.5,5 9.5,7.5 7.5,10 5.5,7.5" fill="#0F62FE" fill-opacity="0.28" stroke="#0F62FE" stroke-width="1.1"/>'
        '</svg>',
  ),
];

// 4 fixed-size central crests (48x16) used inside three-part OrnamentalDivider
const List<SvgOrnamentSpec> kDividerCrests = [
  SvgOrnamentSpec(
    id: 'diamond_crest',
    label: '双菱形章节点',
    subtitle: '商务报告 / 章节过渡',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 16" width="48" height="16" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<polygon points="24,2 30,8 24,14 18,8" fill="#0F62FE" fill-opacity="0.22" stroke="#1A1A1A" stroke-width="1.5"/>'
        '<polygon points="10.5,4.8 13.7,8 10.5,11.2 7.3,8" stroke="#0F62FE" stroke-width="1.5"/>'
        '<polygon points="37.5,4.8 40.7,8 37.5,11.2 34.3,8" stroke="#0F62FE" stroke-width="1.5"/>'
        '<circle cx="24" cy="8" r="1.4" fill="#0F62FE"/>'
        '</svg>',
  ),
  SvgOrnamentSpec(
    id: 'star_compass',
    label: 'AI 星芒罗盘',
    subtitle: '智能体洞察 / 亮点分隔',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 16" width="48" height="16" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<path d="M24 1.5l1.9 4.6 4.6 1.9-4.6 1.9L24 14.5l-1.9-4.6L17.5 8l4.6-1.9L24 1.5z" fill="#0F62FE" fill-opacity="0.25" stroke="#1A1A1A" stroke-width="1.5"/>'
        '<path d="M4 8h9M35 8h9" stroke="#0F62FE" stroke-width="1.5"/>'
        '<circle cx="13.5" cy="8" r="1.1" fill="#0F62FE"/>'
        '<circle cx="34.5" cy="8" r="1.1" fill="#0F62FE"/>'
        '</svg>',
  ),
  SvgOrnamentSpec(
    id: 'chevron_bracket',
    label: '工程折角桥接',
    subtitle: '技术白皮书 / 数据段',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 16" width="48" height="16" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<path d="M10 3L5 8l5 5M38 3l5 5-5 5" stroke="#1A1A1A" stroke-width="1.5"/>'
        '<path d="M16 12L21 4h6l5 8h-16z" fill="#0F62FE" fill-opacity="0.18" stroke="#0F62FE" stroke-width="1.5"/>'
        '<path d="M24 6.5v3" stroke="#1A1A1A" stroke-width="1.5"/>'
        '</svg>',
  ),
  SvgOrnamentSpec(
    id: 'seal_medallion',
    label: '审计圆徽印鉴',
    subtitle: '财务签核 / 结论收口',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 16" width="48" height="16" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<circle cx="24" cy="8" r="5.8" fill="#0F62FE" fill-opacity="0.18" stroke="#1A1A1A" stroke-width="1.5"/>'
        '<path d="M21.4 8.1l1.8 1.8 3.6-3.6" stroke="#0F62FE" stroke-width="1.5"/>'
        '<path d="M3 8h11M34 8h11" stroke="#1A1A1A" stroke-width="1.5"/>'
        '</svg>',
  ),
];

// 4 enterprise duotone symbols / seals (48x48)
const List<SvgOrnamentSpec> kEnterpriseSeals = [
  SvgOrnamentSpec(
    id: 'audit_verified_seal',
    label: '三单核验印章',
    subtitle: '发票 / PO / GRN 闭环审计',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48" width="48" height="48" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<circle cx="24" cy="24" r="19" fill="#0F62FE" fill-opacity="0.12" stroke="#1A1A1A" stroke-width="1.6"/>'
        '<circle cx="24" cy="24" r="14" stroke="#0F62FE" stroke-width="1.4" stroke-dasharray="3 3"/>'
        '<path d="M16.5 24.4l5.2 5.2 10.2-10.6" stroke="#0F62FE" stroke-width="2.2"/>'
        '<circle cx="24" cy="5" r="1.5" fill="#0F62FE"/>'
        '<circle cx="24" cy="43" r="1.5" fill="#0F62FE"/>'
        '</svg>',
  ),
  SvgOrnamentSpec(
    id: 'ai_agent_emblem',
    label: 'AI 智能体图腾',
    subtitle: '双轨推理核 + 星芒脉冲',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48" width="48" height="48" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<polygon points="24,4 41,14 41,34 24,44 7,34 7,14" fill="#0F62FE" fill-opacity="0.14" stroke="#1A1A1A" stroke-width="1.6"/>'
        '<ellipse cx="24" cy="24" rx="13" ry="6" transform="rotate(-30 24 24)" stroke="#0F62FE" stroke-width="1.4"/>'
        '<ellipse cx="24" cy="24" rx="13" ry="6" transform="rotate(30 24 24)" stroke="#1A1A1A" stroke-width="1.4"/>'
        '<path d="M24 16l2.1 5.9 5.9 2.1-5.9 2.1L24 32l-2.1-5.9L16 24l5.9-2.1L24 16z" fill="#0F62FE" fill-opacity="0.28" stroke="#0F62FE" stroke-width="1.5"/>'
        '</svg>',
  ),
  SvgOrnamentSpec(
    id: 'zero_trust_vault',
    label: '零信任金库盾徽',
    subtitle: '国密校验 + 权限锁控',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48" width="48" height="48" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<path d="M24 5l16 6.2v12.2c0 9.6-6.7 16.3-16 19.6C14.7 39.7 8 33 8 23.4V11.2L24 5z" fill="#0F62FE" fill-opacity="0.15" stroke="#1A1A1A" stroke-width="1.6"/>'
        '<path d="M24 10.5l11 4.2v8.2c0 6.5-4.5 11.1-11 13.5-6.5-2.4-11-7-11-13.5v-8.2L24 10.5z" stroke="#0F62FE" stroke-width="1.3"/>'
        '<rect x="18" y="22.5" width="12" height="9" rx="2" fill="#0F62FE" fill-opacity="0.22" stroke="#1A1A1A" stroke-width="1.5"/>'
        '<path d="M20.5 22.5v-2.8a3.5 3.5 0 1 1 7 0v2.8" stroke="#1A1A1A" stroke-width="1.5"/>'
        '<circle cx="24" cy="27" r="1.4" fill="#0F62FE"/>'
        '</svg>',
  ),
  SvgOrnamentSpec(
    id: 'roi_growth_crest',
    label: 'ROI 跃升徽标',
    subtitle: '成本曲线 + 盈利拐点',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48" width="48" height="48" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<rect x="5" y="5" width="38" height="38" rx="9" fill="#0F62FE" fill-opacity="0.12" stroke="#1A1A1A" stroke-width="1.6"/>'
        '<path d="M12 34h24M12 34V14" stroke="#1A1A1A" stroke-width="1.5"/>'
        '<path d="M13 30l7-7 6 4 9.5-11V34H13v-4z" fill="#0F62FE" fill-opacity="0.22"/>'
        '<path d="M13 30l7-7 6 4 9.5-11" stroke="#0F62FE" stroke-width="1.8"/>'
        '<path d="M29.5 16h6v6" stroke="#0F62FE" stroke-width="1.8"/>'
        '<circle cx="26" cy="27" r="2.2" fill="#0F62FE"/>'
        '</svg>',
  ),
];
