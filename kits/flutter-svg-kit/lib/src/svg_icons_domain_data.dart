part of 'svg_icons_data.dart';

// Domains 6–10 (20 icons): Finance, Status, Security, Time, AI & Data.
final List<SvgIconSpec> _kDomainAppSvgIcons = [
  // 6. Commerce & Finance (4)
  SvgIconSpec(
    id: 'receipt',
    label: '发票凭证',
    domain: SvgIconDomain.finance,
    svg: _icon24(
      '<path d="M5.5 3.8h13v16.4l-2.2-1.4-2.1 1.4-2.2-1.4-2.2 1.4-2.1-1.4-2.2 1.4V3.8z" fill="#0F62FE" fill-opacity="0.16" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M8.8 8.2h6.4M8.8 11.6h6.4M8.8 15h3.6" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'wallet',
    label: '资金账户',
    domain: SvgIconDomain.finance,
    svg: _icon24(
      '<rect x="3.5" y="6" width="17" height="13" rx="2.2" fill="#0F62FE" fill-opacity="0.15" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M6.2 6l9.6-2.4a1.2 1.2 0 0 1 1.5 1.1V6" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<rect x="14.5" y="10.8" width="6" height="3.6" rx="1.2" fill="#0F62FE" fill-opacity="0.28" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'credit_card',
    label: '企业支付',
    domain: SvgIconDomain.finance,
    svg: _icon24(
      '<rect x="3.2" y="5.5" width="17.6" height="13" rx="2.2" fill="#0F62FE" fill-opacity="0.15" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M3.2 9.8h17.6" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M6.8 14.5h4.2" stroke="#0F62FE" stroke-width="1.5"/>'
      '<circle cx="16.4" cy="14.5" r="1.4" fill="#0F62FE"/>',
    ),
  ),
  SvgIconSpec(
    id: 'trend_chart',
    label: '经营趋势',
    domain: SvgIconDomain.finance,
    svg: _icon24(
      '<path d="M4 17.5l5-5 3.6 3 6.8-7.5V19H4v-1.5z" fill="#0F62FE" fill-opacity="0.18"/>'
      '<path d="M4 19h16M4 17.5l5-5 3.6 3 6.8-7.5" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M15.8 8h3.6v3.6" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),

  // 7. Status & Feedback (4)
  SvgIconSpec(
    id: 'check_circle',
    label: '核验通过',
    domain: SvgIconDomain.status,
    svg: _icon24(
      '<circle cx="12" cy="12" r="8.5" fill="#0F62FE" fill-opacity="0.18" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M8.4 12.2l2.4 2.4 4.8-5" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'alert_triangle',
    label: '风险预警',
    domain: SvgIconDomain.status,
    svg: _icon24(
      '<path d="M12 4.2L20.2 19H3.8L12 4.2z" fill="#0F62FE" fill-opacity="0.18" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M12 9.5v4.2" stroke="#0F62FE" stroke-width="1.5"/>'
      '<circle cx="12" cy="16.4" r="0.9" fill="#0F62FE"/>',
    ),
  ),
  SvgIconSpec(
    id: 'info_circle',
    label: '说明提示',
    domain: SvgIconDomain.status,
    svg: _icon24(
      '<circle cx="12" cy="12" r="8.5" fill="#0F62FE" fill-opacity="0.16" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M12 11v4.8" stroke="#0F62FE" stroke-width="1.5"/>'
      '<circle cx="12" cy="8.1" r="0.9" fill="#0F62FE"/>',
    ),
  ),
  SvgIconSpec(
    id: 'help_circle',
    label: '困惑求助',
    domain: SvgIconDomain.status,
    svg: _icon24(
      '<circle cx="12" cy="12" r="8.5" fill="#0F62FE" fill-opacity="0.16" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M9.6 9.6a2.5 2.5 0 1 1 3.7 2.2c-.8.4-1.3.9-1.3 1.9" stroke="#0F62FE" stroke-width="1.5"/>'
      '<circle cx="12" cy="16.6" r="0.9" fill="#0F62FE"/>',
    ),
  ),

  // 8. Security & System (4)
  SvgIconSpec(
    id: 'shield_check',
    label: '安全护盾',
    domain: SvgIconDomain.security,
    svg: _icon24(
      '<path d="M12 3.5l7.2 2.8v5.5c0 4.6-3 7.5-7.2 8.7-4.2-1.2-7.2-4.1-7.2-8.7V6.3L12 3.5z" fill="#0F62FE" fill-opacity="0.18" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M8.8 12.1l2.1 2.1 4.4-4.4" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'lock',
    label: '权限锁定',
    domain: SvgIconDomain.security,
    svg: _icon24(
      '<rect x="5" y="10.5" width="14" height="9.5" rx="2" fill="#0F62FE" fill-opacity="0.18" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M8.2 10.5V7.8a3.8 3.8 0 1 1 7.6 0v2.7" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<circle cx="12" cy="15.2" r="1.2" fill="#0F62FE"/>',
    ),
  ),
  SvgIconSpec(
    id: 'settings',
    label: '系统偏好',
    domain: SvgIconDomain.security,
    svg: _icon24(
      '<circle cx="12" cy="12" r="7.2" fill="#0F62FE" fill-opacity="0.14" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<circle cx="12" cy="12" r="2.8" fill="#0F62FE" fill-opacity="0.24" stroke="#0F62FE" stroke-width="1.5"/>'
      '<path d="M12 2.8v2M12 19.2v2M2.8 12h2M19.2 12h2M5.5 5.5l1.4 1.4M17.1 17.1l1.4 1.4M18.5 5.5l-1.4 1.4M6.9 17.1l-1.4 1.4" stroke="#1A1A1A" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'key',
    label: '密钥凭证',
    domain: SvgIconDomain.security,
    svg: _icon24(
      '<circle cx="8.2" cy="12" r="4" fill="#0F62FE" fill-opacity="0.2" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M12.2 12h8M17.2 12v3M20 12v2.2" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),

  // 9. Time & Location (4)
  SvgIconSpec(
    id: 'calendar',
    label: '排期日历',
    domain: SvgIconDomain.time,
    svg: _icon24(
      '<rect x="3.8" y="5.5" width="16.4" height="14.5" rx="2" fill="#0F62FE" fill-opacity="0.14" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M3.8 10h16.4M8 3.6v3.2M16 3.6v3.2" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<rect x="7.8" y="13" width="3" height="2.8" rx="0.6" fill="#0F62FE"/>',
    ),
  ),
  SvgIconSpec(
    id: 'clock',
    label: '工时记录',
    domain: SvgIconDomain.time,
    svg: _icon24(
      '<circle cx="12" cy="12" r="8.5" fill="#0F62FE" fill-opacity="0.16" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M12 7.2V12l3.4 2.1" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'alarm',
    label: '定时任务',
    domain: SvgIconDomain.time,
    svg: _icon24(
      '<circle cx="12" cy="13" r="7" fill="#0F62FE" fill-opacity="0.16" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M12 9.2v3.8l2.5 1.5" stroke="#0F62FE" stroke-width="1.5"/>'
      '<path d="M4.8 6.5L7.6 4.2M19.2 6.5l-2.8-2.3" stroke="#1A1A1A" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'globe',
    label: '多语言域',
    domain: SvgIconDomain.time,
    svg: _icon24(
      '<circle cx="12" cy="12" r="8.5" fill="#0F62FE" fill-opacity="0.14" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<ellipse cx="12" cy="12" rx="3.8" ry="8.5" stroke="#0F62FE" stroke-width="1.5"/>'
      '<path d="M3.8 12h16.4M5 8h14M5 16h14" stroke="#1A1A1A" stroke-width="1.5"/>',
    ),
  ),

  // 10. AI & Dev Data (4)
  SvgIconSpec(
    id: 'sparkles_ai',
    label: 'AI 智能体',
    domain: SvgIconDomain.aiDev,
    svg: _icon24(
      '<path d="M11 3.8l1.9 5.3 5.3 1.9-5.3 1.9-1.9 5.3-1.9-5.3-5.3-1.9 5.3-1.9L11 3.8z" fill="#0F62FE" fill-opacity="0.24" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M18.2 14.5l.8 2.2 2.2.8-2.2.8-.8 2.2-.8-2.2-2.2-.8 2.2-.8.8-2.2z" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'database',
    label: '数据仓库',
    domain: SvgIconDomain.aiDev,
    svg: _icon24(
      '<ellipse cx="12" cy="6.2" rx="7.2" ry="2.6" fill="#0F62FE" fill-opacity="0.24" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M4.8 6.2v11.6c0 1.4 3.2 2.6 7.2 2.6s7.2-1.2 7.2-2.6V6.2" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M4.8 12c0 1.4 3.2 2.6 7.2 2.6s7.2-1.2 7.2-2.6" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'terminal',
    label: '命令行',
    domain: SvgIconDomain.aiDev,
    svg: _icon24(
      '<rect x="3.5" y="5" width="17" height="14" rx="2.2" fill="#0F62FE" fill-opacity="0.16" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M7.5 9.8l3 2.5-3 2.5" stroke="#0F62FE" stroke-width="1.5"/>'
      '<path d="M12.5 14.8h4" stroke="#1A1A1A" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'workflow',
    label: '自动编排',
    domain: SvgIconDomain.aiDev,
    svg: _icon24(
      '<rect x="3.8" y="4.5" width="5.8" height="5.2" rx="1.2" fill="#0F62FE" fill-opacity="0.22" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<rect x="14.4" y="4.5" width="5.8" height="5.2" rx="1.2" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<rect x="14.4" y="14.3" width="5.8" height="5.2" rx="1.2" fill="#0F62FE" fill-opacity="0.22" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M9.6 7.1h4.8M11.6 7.1v9.8h2.8" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),
];
