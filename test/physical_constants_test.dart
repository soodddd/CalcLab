import 'package:calclab/core/units/physical_constants.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('物理常数库', () {
    test('包含 8 个常数', () {
      expect(PhysicalConstants.all().length, 8);
    });

    test('光速 c = 299792458 m/s', () {
      final c = PhysicalConstants.findBySymbol('c');
      expect(c, isNotNull);
      expect(c!.value, 299792458);
      expect(c.unit, 'm/s');
      expect(c.name, '光速');
    });

    test('普朗克常数 h = 6.62607015e-34 J·s', () {
      final h = PhysicalConstants.findBySymbol('h');
      expect(h, isNotNull);
      expect(h!.value, 6.62607015e-34);
      expect(h.unit, 'J·s');
    });

    test('约化普朗克常数 ℏ = 1.054571817e-34 J·s', () {
      final hbar = PhysicalConstants.findBySymbol('ℏ');
      expect(hbar, isNotNull);
      expect(hbar!.value, 1.054571817e-34);
      expect(hbar.unit, 'J·s');
    });

    test('引力常数 G = 6.67430e-11', () {
      final g = PhysicalConstants.findBySymbol('G');
      expect(g, isNotNull);
      expect(g!.value, 6.67430e-11);
      expect(g.unit, 'm³/(kg·s²)');
    });

    test('电子质量 mₑ = 9.1093837015e-31 kg', () {
      final me = PhysicalConstants.findBySymbol('mₑ');
      expect(me, isNotNull);
      expect(me!.value, 9.1093837015e-31);
      expect(me.unit, 'kg');
    });

    test('阿伏伽德罗常数 Nₐ = 6.02214076e23 /mol', () {
      final na = PhysicalConstants.findBySymbol('Nₐ');
      expect(na, isNotNull);
      expect(na!.value, 6.02214076e23);
      expect(na.unit, '/mol');
    });

    test('玻尔兹曼常数 k_B = 1.380649e-23 J/K', () {
      final kb = PhysicalConstants.findBySymbol('k_B');
      expect(kb, isNotNull);
      expect(kb!.value, 1.380649e-23);
      expect(kb.unit, 'J/K');
    });

    test('基本电荷 e = 1.602176634e-19 C', () {
      final e = PhysicalConstants.findBySymbol('e');
      expect(e, isNotNull);
      expect(e!.value, 1.602176634e-19);
      expect(e.unit, 'C');
    });

    test('findBySymbol 未找到返回 null', () {
      expect(PhysicalConstants.findBySymbol('xyz'), isNull);
    });

    test('findByName 部分匹配', () {
      final results = PhysicalConstants.findByName('常数');
      expect(results.length, greaterThanOrEqualTo(2));
      // 至少包含普朗克常数与约化普朗克常数
      expect(results.any((c) => c.symbol == 'h'), isTrue);
      expect(results.any((c) => c.symbol == 'ℏ'), isTrue);
    });

    test('findByName 大小写不敏感', () {
      final results = PhysicalConstants.findByName('光');
      expect(results.length, 1);
      expect(results.first.symbol, 'c');
    });

    test('toString 格式', () {
      final c = PhysicalConstants.findBySymbol('c');
      expect(c.toString(), contains('c ='));
      expect(c.toString(), contains('m/s'));
    });
  });
}
