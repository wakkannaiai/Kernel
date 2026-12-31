part of 'svg_icons_data.dart';

// Domains 1–5 (20 icons): Navigation, Actions, Discovery, Files, Communication.
final List<SvgIconSpec> _kCoreAppSvgIcons = [
  // 1. Navigation (4)
  SvgIconSpec(
    id: 'home',
    label: '首页工作台',
    domain: SvgIconDomain.navigation,
    svg: _icon24(
      '<path d="M4 10.5L12 4l8 6.5V19a1.5 1.5 0 0 1-1.5 1.5h-13A1.5 1.5 0 0 1 4 19v-8.5z" fill="#0F62FE" fill-opacity="0.18"/>'
      '<path d="M4 10.5L12 4l8 6.5V19a1.5 1.5 0 0 1-1.5 1.5h-13A1.5 1.5 0 0 1 4 19v-8.5z" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M9.5 20.5v-6h5v6" stroke="#1A1A1A" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'menu',
    label: '导航菜单',
    domain: SvgIconDomain.navigation,
    svg: _icon24(
      '<rect x="3" y="4" width="18" height="16" rx="2.5" fill="#0F62FE" fill-opacity="0.12"/>'
      '<path d="M5 7h14M5 12h14M5 17h9" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<circle cx="18" cy="17" r="1.4" fill="#0F62FE"/>',
    ),
  ),
  SvgIconSpec(
    id: 'compass',
    label: '探索指引',
    domain: SvgIconDomain.navigation,
    svg: _icon24(
      '<circle cx="12" cy="12" r="8.5" fill="#0F62FE" fill-opacity="0.16" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<polygon points="15.8,8.2 13.4,13.4 8.2,15.8 10.6,10.6" fill="#0F62FE" fill-opacity="0.28" stroke="#1A1A1A" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'external_link',
    label: '外部跳转',
    domain: SvgIconDomain.navigation,
    svg: _icon24(
      '<rect x="4" y="6" width="13" height="14" rx="2" fill="#0F62FE" fill-opacity="0.15"/>'
      '<path d="M13 4h7v7M20 4l-8.5 8.5" stroke="#0F62FE" stroke-width="1.5"/>'
      '<path d="M18 14v4.5A1.5 1.5 0 0 1 16.5 20h-11A1.5 1.5 0 0 1 4 18.5v-11A1.5 1.5 0 0 1 5.5 6H10" stroke="#1A1A1A" stroke-width="1.5"/>',
    ),
  ),

  // 2. Actions CRUD (4)
  SvgIconSpec(
    id: 'plus_square',
    label: '新建条目',
    domain: SvgIconDomain.actions,
    svg: _icon24(
      '<rect x="4" y="4" width="16" height="16" rx="3" fill="#0F62FE" fill-opacity="0.16" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M12 8.25v7.5M8.25 12h7.5" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'edit_pen',
    label: '编辑修改',
    domain: SvgIconDomain.actions,
    svg: _icon24(
      '<path d="M14.8 5.2l4 4L9.2 18.8H5.2v-4l9.6-9.6z" fill="#0F62FE" fill-opacity="0.18" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M12.6 7.4l4 4M4.5 20.5h15" stroke="#1A1A1A" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'trash',
    label: '删除清理',
    domain: SvgIconDomain.actions,
    svg: _icon24(
      '<path d="M6.5 7.5h11l-.8 11.2a1.5 1.5 0 0 1-1.5 1.3H8.8a1.5 1.5 0 0 1-1.5-1.3L6.5 7.5z" fill="#0F62FE" fill-opacity="0.16" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M4.5 7.5h15M9.5 4.5h5a1 1 0 0 1 1 1v2h-7v-2a1 1 0 0 1 1-1zM10.2 11.5v4.5M13.8 11.5v4.5" stroke="#1A1A1A" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'download',
    label: '下载导出',
    domain: SvgIconDomain.actions,
    svg: _icon24(
      '<path d="M4 15.5h16v3a1.5 1.5 0 0 1-1.5 1.5h-13A1.5 1.5 0 0 1 4 18.5v-3z" fill="#0F62FE" fill-opacity="0.18"/>'
      '<path d="M12 4v10.5M8 10.8l4 4 4-4" stroke="#0F62FE" stroke-width="1.5"/>'
      '<path d="M4 15.5v3A1.5 1.5 0 0 0 5.5 20h13a1.5 1.5 0 0 0 1.5-1.5v-3" stroke="#1A1A1A" stroke-width="1.5"/>',
    ),
  ),

  // 3. Discovery (4)
  SvgIconSpec(
    id: 'search',
    label: '全局搜索',
    domain: SvgIconDomain.discovery,
    svg: _icon24(
      '<circle cx="10.8" cy="10.8" r="6.3" fill="#0F62FE" fill-opacity="0.16" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M15.4 15.4L20 20" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'filter',
    label: '条件筛选',
    domain: SvgIconDomain.discovery,
    svg: _icon24(
      '<path d="M4 5.5h16l-6.2 7.2v5.3l-3.6 1.5v-6.8L4 5.5z" fill="#0F62FE" fill-opacity="0.18" stroke="#1A1A1A" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'sliders',
    label: '参数微调',
    domain: SvgIconDomain.discovery,
    svg: _icon24(
      '<path d="M4.5 7h15M4.5 12h15M4.5 17h15" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<circle cx="8.5" cy="7" r="2.2" fill="#0F62FE" fill-opacity="0.25" stroke="#0F62FE" stroke-width="1.5"/>'
      '<circle cx="15.5" cy="12" r="2.2" fill="#0F62FE" fill-opacity="0.25" stroke="#0F62FE" stroke-width="1.5"/>'
      '<circle cx="10.5" cy="17" r="2.2" fill="#0F62FE" fill-opacity="0.25" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'refresh',
    label: '同步刷新',
    domain: SvgIconDomain.discovery,
    svg: _icon24(
      '<circle cx="12" cy="12" r="8" fill="#0F62FE" fill-opacity="0.12"/>'
      '<path d="M19 8.5A7.5 7.5 0 0 0 6.2 7.2M5 15.5a7.5 7.5 0 0 0 12.8 1.3" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M19.2 4.5v4h-4M4.8 19.5v-4h4" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),

  // 4. Files & Content (4)
  SvgIconSpec(
    id: 'document',
    label: '合同文档',
    domain: SvgIconDomain.files,
    svg: _icon24(
      '<path d="M6 3.5h8l4.5 4.5v11a1.5 1.5 0 0 1-1.5 1.5H6A1.5 1.5 0 0 1 4.5 19V5A1.5 1.5 0 0 1 6 3.5z" fill="#0F62FE" fill-opacity="0.15" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M14 3.5V8h4.5M8.5 12h7M8.5 15.8h4.5" stroke="#1A1A1A" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'folder',
    label: '资料目录',
    domain: SvgIconDomain.files,
    svg: _icon24(
      '<path d="M3.5 6.5A1.5 1.5 0 0 1 5 5h4.2l2 2.2H19a1.5 1.5 0 0 1 1.5 1.5v8.8A1.5 1.5 0 0 1 19 19H5a1.5 1.5 0 0 1-1.5-1.5v-11z" fill="#0F62FE" fill-opacity="0.18" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M3.5 10h17" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'layers',
    label: '图层结构',
    domain: SvgIconDomain.files,
    svg: _icon24(
      '<polygon points="12,3.8 20.5,8.2 12,12.6 3.5,8.2" fill="#0F62FE" fill-opacity="0.24" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M3.5 12.4L12 16.8l8.5-4.4M3.5 16.2L12 20.6l8.5-4.4" stroke="#1A1A1A" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'archive',
    label: '归档封存',
    domain: SvgIconDomain.files,
    svg: _icon24(
      '<rect x="3.5" y="4.5" width="17" height="3.8" rx="1.2" fill="#0F62FE" fill-opacity="0.22" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M5 8.3v9.7A1.5 1.5 0 0 0 6.5 19.5h11A1.5 1.5 0 0 0 19 18V8.3M9.5 12.5h5" stroke="#1A1A1A" stroke-width="1.5"/>',
    ),
  ),

  // 5. Communication (4)
  SvgIconSpec(
    id: 'bell',
    label: '消息提醒',
    domain: SvgIconDomain.communication,
    svg: _icon24(
      '<path d="M6 16.5v-5a6 6 0 1 1 12 0v5l1.8 1.8H4.2L6 16.5z" fill="#0F62FE" fill-opacity="0.18" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M9.8 18.8a2.3 2.3 0 0 0 4.4 0" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'mail',
    label: '电子邮件',
    domain: SvgIconDomain.communication,
    svg: _icon24(
      '<rect x="3.5" y="5.5" width="17" height="13" rx="2" fill="#0F62FE" fill-opacity="0.15" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M4.2 6.8L12 12.8l7.8-6" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'message',
    label: '对话批注',
    domain: SvgIconDomain.communication,
    svg: _icon24(
      '<path d="M4.5 6.5A2 2 0 0 1 6.5 4.5h11a2 2 0 0 1 2 2v7.5a2 2 0 0 1-2 2H10l-4.5 3.5V16H6.5a2 2 0 0 1-2-2V6.5z" fill="#0F62FE" fill-opacity="0.16" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M8.5 9.2h7M8.5 12.4h4.5" stroke="#1A1A1A" stroke-width="1.5"/>',
    ),
  ),
  SvgIconSpec(
    id: 'users',
    label: '团队协作',
    domain: SvgIconDomain.communication,
    svg: _icon24(
      '<circle cx="9.2" cy="8.5" r="3" fill="#0F62FE" fill-opacity="0.2" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<path d="M4 19c.4-3.2 2.5-5 5.2-5s4.8 1.8 5.2 5" stroke="#1A1A1A" stroke-width="1.5"/>'
      '<circle cx="16.2" cy="9.2" r="2.2" stroke="#0F62FE" stroke-width="1.5"/>'
      '<path d="M16.2 14.2c1.9.3 3.4 1.6 3.8 4.3" stroke="#0F62FE" stroke-width="1.5"/>',
    ),
  ),
];
