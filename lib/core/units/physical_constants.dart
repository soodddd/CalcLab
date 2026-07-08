/// 物理常数条目。
class PhysicalConstant {
  /// 符号（如 `c`、`h`、`ℏ`）
  final String symbol;

  /// 中文名称
  final String name;

  /// 数值（SI 单位）
  final double value;

  /// 单位
  final String unit;

  /// 简介
  final String description;

  const PhysicalConstant({
    required this.symbol,
    required this.name,
    required this.value,
    required this.unit,
    required this.description,
  });

  @override
  String toString() => '$symbol = $value $unit';
}

/// 物理常数库（CODATA 2018 推荐值）。
class PhysicalConstants {
  PhysicalConstants._();

  /// 内置 8 个常用物理常数。
  static const _all = <PhysicalConstant>[
    PhysicalConstant(
      symbol: 'c',
      name: '光速',
      value: 299792458,
      unit: 'm/s',
      description: '真空中的光速，精确值',
    ),
    PhysicalConstant(
      symbol: 'h',
      name: '普朗克常数',
      value: 6.62607015e-34,
      unit: 'J·s',
      description: '量子力学基本常数，精确值',
    ),
    PhysicalConstant(
      symbol: 'ℏ',
      name: '约化普朗克常数',
      value: 1.054571817e-34,
      unit: 'J·s',
      description: 'ℏ = h / (2π)',
    ),
    PhysicalConstant(
      symbol: 'G',
      name: '引力常数',
      value: 6.67430e-11,
      unit: 'm³/(kg·s²)',
      description: '牛顿万有引力常数',
    ),
    PhysicalConstant(
      symbol: 'mₑ',
      name: '电子静止质量',
      value: 9.1093837015e-31,
      unit: 'kg',
      description: '电子的静止质量',
    ),
    PhysicalConstant(
      symbol: 'Nₐ',
      name: '阿伏伽德罗常数',
      value: 6.02214076e23,
      unit: '/mol',
      description: '1 摩尔物质中的粒子数，精确值',
    ),
    PhysicalConstant(
      symbol: 'k_B',
      name: '玻尔兹曼常数',
      value: 1.380649e-23,
      unit: 'J/K',
      description: '热力学温度与能量的桥梁，精确值',
    ),
    PhysicalConstant(
      symbol: 'e',
      name: '基本电荷',
      value: 1.602176634e-19,
      unit: 'C',
      description: '电子电荷的绝对值，精确值',
    ),
  ];

  /// 返回全部常数。
  static List<PhysicalConstant> all() => List.unmodifiable(_all);

  /// 按符号精确匹配查找。未找到返回 null。
  static PhysicalConstant? findBySymbol(String symbol) {
    for (final c in _all) {
      if (c.symbol == symbol) return c;
    }
    return null;
  }

  /// 按名称部分匹配查找（不区分大小写）。返回所有匹配项。
  static List<PhysicalConstant> findByName(String keyword) {
    final lower = keyword.toLowerCase();
    return _all
        .where((c) => c.name.toLowerCase().contains(lower))
        .toList(growable: false);
  }
}
