/// 矩阵类，支持加减乘、转置、行列式（1×1/2×2/3×3）、求逆（仅 2×2）。
class Matrix {
  /// 矩阵元素，按行存储。`_data[i][j]` 表示第 i 行第 j 列。
  final List<List<double>> _data;

  /// 行数
  final int rows;

  /// 列数
  final int cols;

  Matrix._(this._data)
      : rows = _data.length,
        cols = _data.isEmpty ? 0 : _data[0].length;

  /// 从行列表构造矩阵。
  ///
  /// 校验：行数 ≥ 1，每行列数一致，否则抛 [ArgumentError]。
  factory Matrix.fromRows(List<List<double>> rows) {
    if (rows.isEmpty) {
      throw ArgumentError('矩阵行数必须 ≥ 1');
    }
    final cols = rows[0].length;
    if (cols == 0) {
      throw ArgumentError('矩阵列数必须 ≥ 1');
    }
    for (var i = 0; i < rows.length; i++) {
      if (rows[i].length != cols) {
        throw ArgumentError(
            '第 $i 行列数为 ${rows[i].length}，与首行 $cols 不一致');
      }
    }
    // 深拷贝避免外部修改
    final data = rows
        .map((r) => List<double>.from(r, growable: false))
        .toList(growable: false);
    return Matrix._(data);
  }

  /// 单位矩阵（n×n）
  factory Matrix.identity(int n) {
    final data = List.generate(n, (_) => List<double>.filled(n, 0));
    for (var i = 0; i < n; i++) {
      data[i][i] = 1;
    }
    return Matrix._(data);
  }

  /// 获取第 (i, j) 个元素
  double at(int i, int j) {
    if (i < 0 || i >= rows) {
      throw RangeError('行索引 $i 越界（0..${rows - 1}）');
    }
    if (j < 0 || j >= cols) {
      throw RangeError('列索引 $j 越界（0..${cols - 1}）');
    }
    return _data[i][j];
  }

  /// 加法：维度必须一致
  Matrix operator +(Matrix other) {
    if (rows != other.rows || cols != other.cols) {
      throw ArgumentError(
          '矩阵加法维度不匹配: ${rows}x$cols vs ${other.rows}x${other.cols}');
    }
    final result = List.generate(
        rows, (i) => List<double>.generate(cols, (j) => _data[i][j] + other._data[i][j]));
    return Matrix._(result);
  }

  /// 减法：维度必须一致
  Matrix operator -(Matrix other) {
    if (rows != other.rows || cols != other.cols) {
      throw ArgumentError(
          '矩阵减法维度不匹配: ${rows}x$cols vs ${other.rows}x${other.cols}');
    }
    final result = List.generate(
        rows, (i) => List<double>.generate(cols, (j) => _data[i][j] - other._data[i][j]));
    return Matrix._(result);
  }

  /// 乘法：this.cols 必须等于 other.rows
  Matrix operator *(Matrix other) {
    if (cols != other.rows) {
      throw ArgumentError(
          '矩阵乘法维度不匹配: ${rows}x$cols × ${other.rows}x${other.cols}');
    }
    final result = List.generate(
        rows, (i) => List<double>.filled(other.cols, 0));
    for (var i = 0; i < rows; i++) {
      for (var j = 0; j < other.cols; j++) {
        var sum = 0.0;
        for (var k = 0; k < cols; k++) {
          sum += _data[i][k] * other._data[k][j];
        }
        result[i][j] = sum;
      }
    }
    return Matrix._(result);
  }

  @override
  bool operator ==(Object other) {
    if (other is! Matrix) return false;
    if (rows != other.rows || cols != other.cols) return false;
    for (var i = 0; i < rows; i++) {
      for (var j = 0; j < cols; j++) {
        if ((at(i, j) - other.at(i, j)).abs() > 1e-10) return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_data.expand((r) => r));

  /// 转置
  Matrix transpose() {
    final result = List.generate(
        cols, (j) => List<double>.generate(rows, (i) => _data[i][j]));
    return Matrix._(result);
  }

  /// 行列式：仅支持 1×1、2×2、3×3
  double determinant() {
    if (rows != cols) {
      throw ArgumentError('行列式要求方阵，当前为 ${rows}x$cols');
    }
    if (rows == 1) return _data[0][0];
    if (rows == 2) {
      return _data[0][0] * _data[1][1] - _data[0][1] * _data[1][0];
    }
    if (rows == 3) {
      final a = _data[0][0], b = _data[0][1], c = _data[0][2];
      final d = _data[1][0], e = _data[1][1], f = _data[1][2];
      final g = _data[2][0], h = _data[2][1], k = _data[2][2];
      return a * (e * k - f * h) -
          b * (d * k - f * g) +
          c * (d * h - e * g);
    }
    throw ArgumentError('行列式仅支持 1×1/2×2/3×3，当前为 ${rows}x$cols');
  }

  /// 求逆：仅支持 2×2
  Matrix inverse() {
    if (rows != cols) {
      throw ArgumentError('求逆要求方阵，当前为 ${rows}x$cols');
    }
    if (rows != 2) {
      throw ArgumentError('求逆仅支持 2×2，当前为 ${rows}x$cols');
    }
    final det = determinant();
    if (det.abs() < 1e-12) {
      throw const _MatrixException('矩阵不可逆（行列式为零）');
    }
    final a = _data[0][0], b = _data[0][1];
    final c = _data[1][0], d = _data[1][1];
    return Matrix.fromRows([
      [d / det, -b / det],
      [-c / det, a / det],
    ]);
  }

  @override
  String toString() {
    final rows = <String>[];
    for (var i = 0; i < this.rows; i++) {
      final cells = <String>[];
      for (var j = 0; j < cols; j++) {
        cells.add(_fmt(_data[i][j]));
      }
      rows.add('[${cells.join(',')}]');
    }
    return '[${rows.join(',')}]';
  }

  static String _fmt(double v) {
    if (v.isNaN) return 'NaN';
    if (v.isInfinite) return v > 0 ? '∞' : '-∞';
    if (v == v.truncateToDouble()) {
      return v.toInt().toString();
    }
    var s = v.toStringAsFixed(6);
    s = s.replaceAll(RegExp(r'0+$'), '');
    s = s.replaceAll(RegExp(r'\.$'), '');
    return s;
  }
}

class _MatrixException implements Exception {
  final String message;
  const _MatrixException(this.message);
  @override
  String toString() => message;
}
