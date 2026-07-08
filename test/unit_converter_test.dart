import 'package:calclab/core/units/unit_converter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('长度换算', () {
    test('1 m = 100 cm', () {
      expect(UnitConverter.convert(1, 'm', 'cm', UnitCategory.length), closeTo(100, 1e-10));
    });

    test('1 km = 1000 m', () {
      expect(UnitConverter.convert(1, 'km', 'm', UnitCategory.length), closeTo(1000, 1e-10));
    });

    test('1 inch = 2.54 cm', () {
      expect(UnitConverter.convert(1, 'inch', 'cm', UnitCategory.length), closeTo(2.54, 1e-10));
    });

    test('1 mile = 1.609344 km', () {
      expect(UnitConverter.convert(1, 'mile', 'km', UnitCategory.length), closeTo(1.609344, 1e-10));
    });

    test('1 ft = 12 inch', () {
      expect(UnitConverter.convert(1, 'ft', 'inch', UnitCategory.length), closeTo(12, 1e-10));
    });

    test('listUnits 包含所有单位', () {
      final units = UnitConverter.listUnits(UnitCategory.length);
      expect(units, containsAll(['m', 'cm', 'mm', 'km', 'inch', 'ft', 'yd', 'mile']));
    });

    test('未知单位抛异常', () {
      expect(
        () => UnitConverter.convert(1, 'm', 'xyz', UnitCategory.length),
        throwsArgumentError,
      );
    });
  });

  group('质量换算', () {
    test('1 kg = 1000 g', () {
      expect(UnitConverter.convert(1, 'kg', 'g', UnitCategory.mass), closeTo(1000, 1e-10));
    });

    test('1 t = 1000 kg', () {
      expect(UnitConverter.convert(1, 't', 'kg', UnitCategory.mass), closeTo(1000, 1e-10));
    });

    test('1 lb = 0.45359237 kg', () {
      expect(UnitConverter.convert(1, 'lb', 'kg', UnitCategory.mass), closeTo(0.45359237, 1e-10));
    });

    test('1 oz = 28.349523125 g', () {
      expect(UnitConverter.convert(1, 'oz', 'g', UnitCategory.mass), closeTo(28.349523125, 1e-9));
    });
  });

  group('温度换算（非线性）', () {
    test('100 °C = 212 °F', () {
      expect(UnitConverter.convert(100, '°C', '°F', UnitCategory.temperature), closeTo(212, 1e-10));
    });

    test('0 °C = 273.15 K', () {
      expect(UnitConverter.convert(0, '°C', 'K', UnitCategory.temperature), closeTo(273.15, 1e-10));
    });

    test('0 K = -273.15 °C', () {
      expect(UnitConverter.convert(0, 'K', '°C', UnitCategory.temperature), closeTo(-273.15, 1e-10));
    });

    test('32 °F = 0 °C', () {
      expect(UnitConverter.convert(32, '°F', '°C', UnitCategory.temperature), closeTo(0, 1e-10));
    });

    test('K → K 恒等', () {
      expect(UnitConverter.convert(300, 'K', 'K', UnitCategory.temperature), closeTo(300, 1e-10));
    });

    test('listUnits 包含温度单位', () {
      final units = UnitConverter.listUnits(UnitCategory.temperature);
      expect(units, containsAll(['°C', '°F', 'K']));
    });

    test('未知温度单位抛异常', () {
      expect(
        () => UnitConverter.convert(100, '°C', 'R', UnitCategory.temperature),
        throwsArgumentError,
      );
    });
  });

  group('压力换算', () {
    test('1 atm = 101325 Pa', () {
      expect(UnitConverter.convert(1, 'atm', 'Pa', UnitCategory.pressure), closeTo(101325, 1e-6));
    });

    test('1 bar = 100 kPa', () {
      expect(UnitConverter.convert(1, 'bar', 'kPa', UnitCategory.pressure), closeTo(100, 1e-10));
    });

    test('1 MPa = 10 bar', () {
      expect(UnitConverter.convert(1, 'MPa', 'bar', UnitCategory.pressure), closeTo(10, 1e-10));
    });
  });

  group('能量换算', () {
    test('1 kcal = 4184 J', () {
      expect(UnitConverter.convert(1, 'kcal', 'J', UnitCategory.energy), closeTo(4184, 1e-6));
    });

    test('1 kWh = 3.6 MJ', () {
      expect(UnitConverter.convert(1, 'kWh', 'J', UnitCategory.energy), closeTo(3.6e6, 1e-3));
    });

    test('1 cal = 4.184 J', () {
      expect(UnitConverter.convert(1, 'cal', 'J', UnitCategory.energy), closeTo(4.184, 1e-10));
    });

    test('1 eV = 1.602176634e-19 J', () {
      expect(UnitConverter.convert(1, 'eV', 'J', UnitCategory.energy), closeTo(1.602176634e-19, 1e-30));
    });
  });

  group('时间换算', () {
    test('1 h = 3600 s', () {
      expect(UnitConverter.convert(1, 'h', 's', UnitCategory.time), closeTo(3600, 1e-10));
    });

    test('1 day = 24 h', () {
      expect(UnitConverter.convert(1, 'day', 'h', UnitCategory.time), closeTo(24, 1e-10));
    });

    test('1 min = 60 s', () {
      expect(UnitConverter.convert(1, 'min', 's', UnitCategory.time), closeTo(60, 1e-10));
    });

    test('1 s = 1000 ms', () {
      expect(UnitConverter.convert(1, 's', 'ms', UnitCategory.time), closeTo(1000, 1e-10));
    });
  });
}
