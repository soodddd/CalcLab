/// 单位类别枚举。
enum UnitCategory {
  /// 长度
  length,
  /// 质量
  mass,
  /// 温度（非线性换算）
  temperature,
  /// 压力
  pressure,
  /// 能量
  energy,
  /// 时间
  time,
}

/// 单位换算器。
///
/// 除温度外，所有类别使用线性换算（value · factor_to_base / factor_to_base）。
/// 温度因涉及摄氏/华氏/开尔文的非线性关系，单独处理。
class UnitConverter {
  UnitConverter._();

  /// 各类别的单位符号与到基准单位的换算因子。
  static const _factors = <UnitCategory, Map<String, double>>{
    UnitCategory.length: {
      'm': 1,
      'cm': 0.01,
      'mm': 0.001,
      'km': 1000,
      'inch': 0.0254,
      'ft': 0.3048,
      'yd': 0.9144,
      'mile': 1609.344,
    },
    UnitCategory.mass: {
      'kg': 1,
      'g': 0.001,
      'mg': 1e-6,
      't': 1000,
      'lb': 0.45359237,
      'oz': 0.028349523125,
    },
    UnitCategory.pressure: {
      'Pa': 1,
      'kPa': 1000,
      'MPa': 1e6,
      'bar': 1e5,
      'atm': 101325,
      'mmHg': 133.322387415,
    },
    UnitCategory.energy: {
      'J': 1,
      'kJ': 1000,
      'cal': 4.184,
      'kcal': 4184,
      'eV': 1.602176634e-19,
      'kWh': 3.6e6,
    },
    UnitCategory.time: {
      's': 1,
      'ms': 0.001,
      'min': 60,
      'h': 3600,
      'day': 86400,
    },
  };

  /// 温度单位符号集合（特殊处理非线性换算）。
  static const _temperatureUnits = {'°C', '°F', 'K'};

  /// 列出指定类别的所有单位符号。
  static List<String> listUnits(UnitCategory category) {
    if (category == UnitCategory.temperature) {
      return _temperatureUnits.toList();
    }
    return _factors[category]!.keys.toList();
  }

  /// 将 [value] 从 [fromUnit] 转换为 [toUnit]（在指定 [category] 下）。
  ///
  /// 未知单位抛 [ArgumentError]。温度类别使用非线性换算。
  static double convert(
    double value,
    String fromUnit,
    String toUnit,
    UnitCategory category,
  ) {
    if (category == UnitCategory.temperature) {
      return _convertTemperature(value, fromUnit, toUnit);
    }
    final factors = _factors[category]!;
    final fromFactor = factors[fromUnit];
    final toFactor = factors[toUnit];
    if (fromFactor == null) {
      throw ArgumentError('未知的源单位: "$fromUnit"（类别 $category）');
    }
    if (toFactor == null) {
      throw ArgumentError('未知的目标单位: "$toUnit"（类别 $category）');
    }
    // value · fromFactor → 基准单位；再 / toFactor → 目标单位
    return value * fromFactor / toFactor;
  }

  /// 温度换算：先转开尔文，再转目标单位。
  static double _convertTemperature(double value, String from, String to) {
    if (!_temperatureUnits.contains(from)) {
      throw ArgumentError('未知的温度单位: "$from"');
    }
    if (!_temperatureUnits.contains(to)) {
      throw ArgumentError('未知的温度单位: "$to"');
    }
    // 先统一转开尔文
    final kelvin = switch (from) {
      'K' => value,
      '°C' => value + 273.15,
      '°F' => (value - 32) * 5 / 9 + 273.15,
      _ => throw StateError('unreachable'),
    };
    return switch (to) {
      'K' => kelvin,
      '°C' => kelvin - 273.15,
      '°F' => (kelvin - 273.15) * 9 / 5 + 32,
      _ => throw StateError('unreachable'),
    };
  }
}
