import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// 图片导出器。
///
/// 将 [RepaintBoundary] 渲染的 Widget 截图为 PNG，并包装为单页 PDF
/// 通过 [Printing] 共享/打印。
class ImageExporter {
  ImageExporter._();

  /// 将 [boundaryKey] 对应的 [RepaintBoundary] 渲染结果导出为 PNG 并以 PDF 共享。
  ///
  /// 流程：
  /// 1. 校验组件已渲染
  /// 2. 获取 [RenderRepaintBoundary]
  /// 3. 类型转换校验
  /// 4. 以 3x 像素比截图得到 [ui.Image]
  /// 5. 编码为 PNG 字节
  /// 6. 包装为单页 PDF（页面尺寸按 72 DPI 换算为 mm）并通过 [Printing.layoutPdf] 共享
  ///
  /// 任意环节失败时通过 SnackBar 在调用方 [context] 上提示。
  static Future<void> shareWidget(
    BuildContext context,
    GlobalKey boundaryKey,
  ) async {
    // 在异步操作前捕获 messenger，避免在 await 之后使用 BuildContext。
    final messenger = ScaffoldMessenger.of(context);
    try {
      // 1. 校验组件已渲染
      if (boundaryKey.currentContext == null) {
        messenger.showSnackBar(
          const SnackBar(content: Text('无法捕获：组件未渲染')),
        );
        return;
      }
      // 2. 获取 RenderRepaintBoundary
      final renderObject = boundaryKey.currentContext!.findRenderObject();
      // 3. 类型转换校验
      if (renderObject is! RenderRepaintBoundary) {
        messenger.showSnackBar(
          const SnackBar(content: Text('无法捕获：组件类型不匹配')),
        );
        return;
      }
      final boundary = renderObject;
      // 4. 截图为 ui.Image
      final image = await boundary.toImage(pixelRatio: 3.0);
      // 5. 编码 PNG
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        messenger.showSnackBar(
          const SnackBar(content: Text('PNG 编码失败')),
        );
        return;
      }
      final bytes = byteData.buffer.asUint8List();
      // 6. 包装为单页 PDF 并共享
      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(
            image.width * 25.4 / 72,
            image.height * 25.4 / 72,
            marginAll: 0,
          ),
          build: (ctx) => pw.Image(pw.MemoryImage(bytes)),
        ),
      );
      await Printing.layoutPdf(onLayout: (format) => doc.save());
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('导出图片失败：$e')),
      );
    }
  }
}
