# Tasks

## 阶段一：核心算法层（无 UI 依赖，可并行开发）

- [x] Task 1: 实现 LaTeX → 表达式转换器 `LatexToExpression`
  - [x] SubTask 1.1: 创建 `lib/core/calculator/latex_to_expression.dart`，定义 `LatexToExpression` 类（私有构造）
  - [x] SubTask 1.2: 实现 `convert(String latex)` 静态方法，递归处理 LaTeX 命令
  - [x] SubTask 1.3: 支持命令：`\frac{a}{b}` → `a/b`、`\sqrt{x}` → `sqrt(x)`、`\pi` → `pi`、`^{n}` → `^n`、`\times` → `*`、`\div` → `/`、`\left(` → `(`、`\right)` → `)`、`\cdot` → `*`
  - [x] SubTask 1.4: 支持普通字符透传（数字、字母、`+ - * / ^ ( )` 等）
  - [x] SubTask 1.5: 不支持的命令（如 `\begin{matrix}`）抛 `FormatException`
  - [x] SubTask 1.6: 编写 `test/latex_to_expression_test.dart`，覆盖分数、根号、幂、常数、括号、运算符、混合表达式、不支持命令

- [x] Task 2: 实现公式识别 `FormulaRecognizer`
  - [x] SubTask 2.1: 创建 `lib/core/ai/formula_recognizer.dart`，定义 `FormulaRecognitionResult` 类（latex、expression、confidence、explanation）
  - [x] SubTask 2.2: 定义抽象类 `FormulaRecognizer`，方法 `Future<FormulaRecognitionResult> recognize(String input)`
  - [x] SubTask 2.3: 实现 `LocalFormulaRecognizer`：trim 输入 → 调用 `LatexToExpression.convert` → 成功返回 confidence=1.0；失败返回 confidence=0 与 explanation
  - [x] SubTask 2.4: 输入为空或仅空格抛 `ArgumentError`
  - [x] SubTask 2.5: 提供 `createDefaultRecognizer()` 工厂返回 `LocalFormulaRecognizer`（预留云端注入点）
  - [x] SubTask 2.6: 提供示例公式列表 `sampleFormulas`（`r'\frac{1}{2}'`、`r'\sqrt{2}'`、`r'\pi'`、`r'2^{10}'`、`r'\frac{\sqrt{2}}{2}'` 等）
  - [x] SubTask 2.7: 编写 `test/formula_recognizer_test.dart`，覆盖正常识别、空输入、不支持 LaTeX

- [x] Task 3: 实现自然语言查询引擎 `NlQueryEngine`
  - [x] SubTask 3.1: 创建 `lib/core/ai/nl_query_engine.dart`，定义 `NlQueryResult` 类（operation、expression、data、result、explanation）
  - [x] SubTask 3.2: 定义 `NlQueryOperation` 枚举：`stats`、`calculate`、`unknown`
  - [x] SubTask 3.3: 实现 `NlQueryEngine.parse(String query)` 静态方法，返回 `NlQueryResult`
  - [x] SubTask 3.4: 数据提取：用正则匹配数字列表（支持空格/逗号/分号/换行分隔），至少 2 个数字才视为数据
  - [x] SubTask 3.5: 统计关键词识别：均值/平均值/mean、标准差/std/标准偏差、方差/variance、中位数/median、A 类不确定度/typeA/不确定度、极差/range
  - [x] SubTask 3.6: 表达式识别：含 `sin/cos/tan/sqrt/log/ln/exp/abs/π/pi/e/+/-/*///^` 等数学符号 → 直接交给 `ExpressionEngine.evaluate`
  - [x] SubTask 3.7: 阶乘识别：`"<n>的阶乘"` 或 `"<n>!"` → `fact(<n>)`
  - [x] SubTask 3.8: 数据 + 统计关键词组合：先提取数据，再根据关键词计算对应统计量，result 字段保存为 `Map<String, double>`
  - [x] SubTask 3.9: 无法识别时 operation=unknown，explanation 提示支持的查询格式
  - [x] SubTask 3.10: 编写 `test/nl_query_engine_test.dart`，覆盖统计查询（标准差+typeA）、表达式查询、阶乘、平均值、无法识别、纯数字无关键词

- [x] Task 4: 实现分享服务 `ShareService`
  - [x] SubTask 4.1: 创建 `lib/core/share/share_service.dart`，定义 `ShareService` 类（私有构造）
  - [x] SubTask 4.2: 实现 `encodeShareCode(List<HistoryEntry> entries)` → base64 JSON 字符串（UTF-8 编码 + base64）
  - [x] SubTask 4.3: 实现 `decodeShareCode(String code)` → `List<HistoryEntry>`，非法码抛 `FormatException`
  - [x] SubTask 4.4: 实现 `formatEntryAsText(HistoryEntry entry)` → 中文可读文本（含时间戳、类型名、表达式、结果、注释）
  - [x] SubTask 4.5: 实现 `formatEntriesAsText(List<HistoryEntry> entries)` → 多条记录拼接文本（含表头与序号）
  - [x] SubTask 4.6: 编写 `test/share_service_test.dart`，覆盖编码解码往返、空列表、单条格式化、多条格式化、非法码

## 阶段二：UI 集成层（依赖阶段一）

- [x] Task 5: 实现公式识别页面 `FormulaRecognitionPage`
  - [x] SubTask 5.1: 创建 `lib/ui/formula/formula_recognition_page.dart`
  - [x] SubTask 5.2: 顶部输入框（TextField，多行）供用户粘贴 LaTeX
  - [x] SubTask 5.3: 横向滚动的示例公式按钮列表（Wrap 或 SingleChildScrollView + Row），点击填充输入框
  - [x] SubTask 5.4: 中部用 `MathRenderer.buildWidget` 渲染 LaTeX 预览
  - [x] SubTask 5.5: 下部显示转换后的表达式（SelectableText，等宽字体）
  - [x] SubTask 5.6: "送入计算器"按钮：通过 `Navigator.pop(context, expression)` 返回表达式给上层
  - [x] SubTask 5.7: 错误状态用 SnackBar 提示，不崩溃

- [x] Task 6: 实现自然语言查询页面 `NlQueryPage`
  - [x] SubTask 6.1: 创建 `lib/ui/ai/nl_query_page.dart`
  - [x] SubTask 6.2: 顶部输入框 + "执行"按钮
  - [x] SubTask 6.3: 示例查询按钮（Wrap 布局）：标准差、平均值、sin(30)、5 的阶乘
  - [x] SubTask 6.4: 中部展示解析结果：operation、data（如果是 stats）、expression（如果是 calculate）
  - [x] SubTask 6.5: 下部展示执行结果（Key-value 形式）
  - [x] SubTask 6.6: "保存到历史"按钮：stats → HistoryEntryType.statistics；calculate → HistoryEntryType.calculation
  - [x] SubTask 6.7: 错误状态用 SnackBar 提示

- [x] Task 7: 实现分享对话框 `ShareDialog`
  - [x] SubTask 7.1: 创建 `lib/ui/share/share_dialog.dart`
  - [x] SubTask 7.2: 静态方法 `static Future<void> show(BuildContext context, List<HistoryEntry> entries)`
  - [x] SubTask 7.3: 使用 `Dialog` + `DefaultTabController(length: 3)` + `TabBar`（文本/分享码/解码）
  - [x] SubTask 7.4: 文本 Tab：SelectableText 展示 `formatEntriesAsText` + "复制全部"按钮（Clipboard.setData + SnackBar）
  - [x] SubTask 7.5: 分享码 Tab：SelectableText 展示 base64 字符串 + "复制分享码"按钮
  - [x] SubTask 7.6: 解码 Tab：TextField 输入分享码 + "解码预览"按钮 → 展示解码记录 + "导入到我的历史"按钮（批量 add）
  - [x] SubTask 7.7: 空列表时文本/分享码 Tab 显示提示文本，解码 Tab 仍可用
  - [x] SubTask 7.8: 所有 await 后使用 context 前加 `if (!mounted) return;`

## 阶段三：导航集成

- [x] Task 8: 修改计算器页面集成 P2 入口
  - [x] SubTask 8.1: 修改 `lib/ui/calculator/calculator_page.dart`，AppBar `PopupMenuButton` 新增 3 项：公式识别、自然语言、协作分享
  - [x] SubTask 8.2: 菜单项使用 Icons（`Icons.camera_alt`/`Icons.record_voice_over`/`Icons.share`）+ 中文标签
  - [x] SubTask 8.3: `_onMenuSelected` 增加 3 个 case：跳转 `FormulaRecognitionPage`、`NlQueryPage`、`ShareDialog.show`
  - [x] SubTask 8.4: 公式识别页面返回表达式时，通过 `setState` 将表达式填入计算器显示区（如同用户输入）
  - [x] SubTask 8.5: 保留现有 P0/P1 功能不变

- [x] Task 9: 修改历史页面集成分享按钮
  - [x] SubTask 9.1: 修改 `lib/ui/history/history_page.dart`
  - [x] SubTask 9.2: AppBar 新增"分享"按钮（`Icons.share`），位置在"生成报告"与"清空"之间
  - [x] SubTask 9.3: 实现 `_shareAll` 方法：读取全部历史 → 调用 `ShareDialog.show`
  - [x] SubTask 9.4: 空历史时提示 SnackBar
  - [x] SubTask 9.5: AppBar 按钮顺序：PDF、图片、CSV、报告、分享、清空

## 阶段四：验收与编译

- [x] Task 10: 静态分析验收
  - [x] SubTask 10.1: 执行 `flutter analyze`，确保 0 issues
  - [x] SubTask 10.2: 修复所有 warning 与 error

- [x] Task 11: 单元测试验收
  - [x] SubTask 11.1: 执行 `flutter test`，确保所有测试通过
  - [x] SubTask 11.2: 验证原有 306 个测试未受影响
  - [x] SubTask 11.3: 验证新增 4 个测试文件全部通过

- [x] Task 12: 编译验收
  - [x] SubTask 12.1: 执行 `flutter build apk --debug`，确保编译成功
  - [x] SubTask 12.2: 验证 APK 文件生成无错误

# Task Dependencies

- 阶段一（Task 1-4）相互独立，可并行开发
  - Task 2 依赖 Task 1（LocalFormulaRecognizer 调用 LatexToExpression）
- 阶段二（Task 5-7）依赖阶段一对应模块：
  - Task 5（FormulaRecognitionPage）依赖 Task 1（LatexToExpression）、Task 2（FormulaRecognizer）
  - Task 6（NlQueryPage）依赖 Task 3（NlQueryEngine）
  - Task 7（ShareDialog）依赖 Task 4（ShareService）
- 阶段三（Task 8-9）依赖阶段二全部完成
- 阶段四（Task 10-12）依赖阶段一、二、三全部完成
