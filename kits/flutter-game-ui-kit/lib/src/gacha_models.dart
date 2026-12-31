enum GachaRarity {
  r('R', 3, 0),
  sr('SR', 4, 1),
  ssr('SSR', 5, 2);

  const GachaRarity(this.code, this.stars, this.shaderIndex);
  final String code;
  final int stars;
  final int shaderIndex;
}

class GachaUnitData {
  const GachaUnitData({
    required this.id,
    required this.name,
    required this.title,
    required this.rarity,
    required this.elementIconIndex,
    required this.faction,
    required this.atk,
    required this.def,
    required this.spd,
    required this.crit,
    required this.traits,
    required this.isNew,
  });

  final String id;
  final String name;
  final String title;
  final GachaRarity rarity;
  final int elementIconIndex;
  final String faction;
  final int atk;
  final int def;
  final int spd;
  final int crit;
  final List<String> traits;
  final bool isNew;
}

const List<GachaUnitData> kDemoGachaRoster = [
  GachaUnitData(
    id: 'unit_ssr_astral',
    name: '星澜 · ASTRAEA',
    title: '量子星轨领航者',
    rarity: GachaRarity.ssr,
    elementIconIndex: 7,
    faction: 'ASTRAL EXPRESS',
    atk: 96,
    def: 68,
    spd: 92,
    crit: 88,
    traits: ['无视 20% 防御', '全队拉条 25%', '虹彩 Foil'],
    isNew: true,
  ),
  GachaUnitData(
    id: 'unit_sr_tactical',
    name: '林羽 · ZERO',
    title: '破晓战术狙击手',
    rarity: GachaRarity.sr,
    elementIconIndex: 4,
    faction: 'RHODES NODE',
    atk: 84,
    def: 54,
    spd: 78,
    crit: 82,
    traits: ['远程弱点标记', '部署费用 -2'],
    isNew: false,
  ),
  GachaUnitData(
    id: 'unit_r_arcane',
    name: '维拉 · ARCANA',
    title: '暴雨手札见习生',
    rarity: GachaRarity.r,
    elementIconIndex: 2,
    faction: 'FOUNDATION',
    atk: 62,
    def: 64,
    spd: 66,
    crit: 52,
    traits: ['护盾回复 +15%', '复古羊皮印记'],
    isNew: false,
  ),
  GachaUnitData(
    id: 'unit_ssr_flame',
    name: '绯烬 · IGNIS',
    title: '终端零号调频者',
    rarity: GachaRarity.ssr,
    elementIconIndex: 6,
    faction: 'INTER-KNOT',
    atk: 99,
    def: 60,
    spd: 95,
    crit: 91,
    traits: ['暴击触发色差震屏', '连携追击'],
    isNew: true,
  ),
];
