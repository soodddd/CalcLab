# CalcLab P2 加分功能开发 Spec

## Why
P1 增强功能已全部完成并通过验收（306 测试通过、APK 编译成功）。依据 [CalcLab-创意方案.md](file:///c:/Calclab/CalcLab-创意方案.md) 第 5 节"功能优先级总览"，P2 阶段需要交付 3 个加分模块：AI 公式识别 → 计算链路、自然语言 → 计算、协作共享。创意方案明确将 P2 标注为"加分功能（预留接口）"，因此本 spec 在保证编译通过、测试覆盖、不破坏 P0/P1 已实现功能的前提下，以"接口预留 + 本地兜底 + 闭环可用"为原则落地这三个模块，避免引入云端 API 与新的平台依赖。

## What Changes
- **新增模块一：AI 公式识别 → 计算链路**（独立子页面入口）
  - LaTeX → 计算器表达式反向转换器（`LatexToExpression`）：支持 `\frac{}{}`、`\sqrt{}`、`\pi`、`^{}`、`\times`、`\left(\right)` 等
  - 公式识别抽象接口 `FormulaRecognizer`（预留云端 AI 接入点）
  - 本地兜底实现 `LocalFormulaRecognizer`：基于 LaTeX 直接输入 + 示例公式库，识别后通过 `LatexToExpression` 形成计算闭环
  - UI 页面 `FormulaRecognitionPage`：粘贴 LaTeX 或选择示例 → 渲染预览 → 转换为表达式 → 送入计算器
- **新增模块二：自然语言 → 计算**
  - 自然语言查询引擎 `NlQueryEngine`：识别"数据 + 统计操作"或"表达式"两类查询
    - 数据提取：支持空格/逗号/分号/换行分隔的数字列表
    - 统计关键词：均值/平均值/mean、标准差/std、方差/variance、中位数/median、A 类不确定度/typeA、极差/range
    - 表达式识别：包含 `sin/cos/sqrt/log/π/+/-/*//^` 等数学符号 → 直接交给 `ExpressionEngine`
    - 阶乘/组合："5 的阶乘" → `fact(5)`
  - UI 页面 `NlQueryPage`：输入查询 → 显示解析结果（操作类型/数据/表达式）→ 执行并展示结果 → 可保存到历史
- **新增模块三：协作共享**
  - 分享服务 `ShareService`：
    - `encodeShareCode(List<HistoryEntry>)` → base64 JSON 字符串（"分享码"）
    - `decodeShareCode(String)` → `List<HistoryEntry>`（含校验）
    - `formatEntryAsText(HistoryEntry)` → 可读文本
    - `formatEntriesAsText(List<HistoryEntry>)` → 多条记录文本
  - 分享对话框 `ShareDialog`：三个 Tab（文本分享 / 分享码 / 解码导入）
  - 解码页面 `ShareDecodePage`：输入他人分享码 → 解码预览 → 可"导入到我的历史"
- **导航集成**
  - 计算器页面 AppBar "更多"菜单新增 3 项：公式识别、自然语言、协作分享
  - 历史页面 AppBar 新增"分享"按钮（与现有 5 个按钮并列，共 6 个）
- **测试覆盖**
  - 新增 4 个测试文件：`latex_to_expression_test.dart`、`formula_recognizer_test.dart`、`nl_query_engine_test.dart`、`share_service_test.dart`
  - 不破坏现有 306 个测试

## Impact
- Affected specs:
  - [implement-p1-enhancements/spec.md](file:///c:/Calclab/.trae/specs/implement-p1-enhancements/spec.md)：P1 计算器菜单与历史页面工具栏由本 spec 扩展（新增 P2 入口）
- Affected code:
  - **修改** `lib/ui/calculator/calculator_page.dart`：AppBar 菜单新增 3 项
  - **修改** `lib/ui/history/history_page.dart`：AppBar 新增"分享"按钮
  - **新增** `lib/core/calculator/latex_to_expression.dart`：LaTeX → 表达式转换器
  - **新增** `lib/core/ai/formula_recognizer.dart`：识别接口 + 本地实现
  - **新增** `lib/core/ai/nl_query_engine.dart`：自然语言查询引擎
  - **新增** `lib/core/share/share_service.dart`：分享码编码/解码 + 文本格式化
  - **新增** `lib/ui/formula/formula_recognition_page.dart`：公式识别页面
  - **新增** `lib/ui/ai/nl_query_page.dart`：自然语言查询页面
  - **新增** `lib/ui/share/share_dialog.dart`：分享对话框（含编码与解码 Tab）
  - **新增** 4 个测试文件于 `test/` 目录

## Scope Notes
- 目标平台：Android（与 P0/P1 一致）
- **不引入任何新依赖**：复用已有的 `pdf`/`printing`/`image`/`path_provider`/`shared_preferences`/`flutter_math_fork` 等
- AI 能力采用"接口预留 + 本地兜底"模式，与 P1 AI 报告生成策略一致：
  - `FormulaRecognizer` 为抽象接口，云端实现可后续注入；`LocalFormulaRecognizer` 提供基于 LaTeX 直接输入的本地兜底
  - `NlQueryEngine` 完全本地实现（关键词 + 正则匹配），不依赖云端 NLP
- 协作共享不引入 `share_plus`：通过 Clipboard（剪贴板）+ 分享码（base64 JSON）+ ImageExporter（已有图片导出）实现"链接或图片形式分享"
- LaTeX → 表达式转换覆盖常见符号，不要求支持所有 LaTeX 语法（如矩阵 `\begin{matrix}` 等复杂结构）
- 自然语言查询支持中文关键词为主，英文关键词为辅；不支持复杂多轮对话
- 不破坏 P0/P1 已实现功能，所有现有测试必须保持通过
- 遵循 flutter_lints，零 warning
- 最终交付：`flutter analyze` 0 issues、`flutter test` 全部通过、`flutter build apk --debug` 成功

## ADDED Requirements

### Requirement: LaTeX → 表达式转换
系统 SHALL 提供 `LatexToExpression` 类，将常见 LaTeX 数学表达式转换为计算器可执行的表达式字符串。

#### Scenario: 分数转换
- **WHEN** 输入 `\frac{1}{2}`
- **THEN** 输出 `1/2`

#### Scenario: 根号转换
- **WHEN** 输入 `\sqrt{2}`
- **THEN** 输出 `sqrt(2)`

#### Scenario: 幂运算转换
- **WHEN** 输入 `x^{2}`
- **THEN** 输出 `x^2`

#### Scenario: 常数与运算符转换
- **WHEN** 输入 `\pi \times 2`
- **THEN** 输出 `pi*2`

#### Scenario: 括号转换
- **WHEN** 输入 `\left(1+2\right)`
- **THEN** 输出 `(1+2)`

#### Scenario: 不支持的 LaTeX 抛异常
- **WHEN** 输入 `\begin{matrix}1&2\\3&4\end{matrix}`
- **THEN** 抛 `FormatException`

### Requirement: 公式识别接口
系统 SHALL 提供 `FormulaRecognizer` 抽象接口与 `LocalFormulaRecognizer` 本地实现，将输入（LaTeX 字符串或预留的图像输入）转换为 `FormulaRecognitionResult`（含 latex、expression、confidence）。

#### Scenario: 本地识别 LaTeX
- **WHEN** 调用 `LocalFormulaRecognizer.recognize(r'\frac{1}{2}')`
- **THEN** 返回结果 expression 为 `1/2`，confidence > 0

#### Scenario: 非法输入
- **WHEN** 调用 `recognize('')` 或仅含空格的字符串
- **THEN** 抛 `ArgumentError`

#### Scenario: 不支持的 LaTeX
- **WHEN** 调用 `recognize(r'\begin{matrix}1&2\\3&4\end{matrix}')`
- **THEN** 返回 result，expression 为空字符串，confidence 为 0，且 explanation 说明原因

### Requirement: 自然语言查询
系统 SHALL 提供 `NlQueryEngine`，将中文/英文自然语言查询解析为 `NlQueryResult`（含 operation、expression、data、result、explanation）。

#### Scenario: 统计查询
- **WHEN** 查询为 `"1.2 1.3 1.4 1.5 的标准差与 A 类不确定度"`
- **THEN** operation 为 `stats`，data 为 `[1.2, 1.3, 1.4, 1.5]`，result 包含 sampleStd 与 typeA 两个字段

#### Scenario: 表达式查询
- **WHEN** 查询为 `"sin(30) + cos(60)"`
- **THEN** operation 为 `calculate`，expression 为 `sin(30)+cos(60)`，result 为求值结果

#### Scenario: 阶乘查询
- **WHEN** 查询为 `"5 的阶乘"`
- **THEN** operation 为 `calculate`，expression 为 `fact(5)`，result 为 `120`

#### Scenario: 无法识别
- **WHEN** 查询为 `"今天天气怎么样"`
- **THEN** operation 为 `unknown`，result 为空，explanation 提示无法理解

### Requirement: 分享服务
系统 SHALL 提供 `ShareService`，支持将历史记录编码为分享码（base64 JSON）、解码分享码回历史记录、格式化为可读文本。

#### Scenario: 编码与解码往返
- **WHEN** 对 3 条历史记录调用 `encodeShareCode` 后再调用 `decodeShareCode`
- **THEN** 解码后的列表与原列表字段一致（id/type/expression/result/timestamp/note）

#### Scenario: 非法分享码
- **WHEN** 调用 `decodeShareCode('not-a-valid-code')`
- **THEN** 抛 `FormatException`

#### Scenario: 文本格式化
- **WHEN** 对单条记录调用 `formatEntryAsText`
- **THEN** 输出包含时间戳、类型、表达式、结果的中文文本

### Requirement: 公式识别页面
系统 SHALL 提供 `FormulaRecognitionPage`，用户可粘贴 LaTeX 或选择示例公式，预览渲染效果，转换为计算器表达式后送入计算器。

#### Scenario: 选择示例
- **WHEN** 用户点击示例按钮 `\frac{1}{2}`
- **THEN** 输入框填充 LaTeX，预览区显示分数，表达式区显示 `1/2`

#### Scenario: 送入计算器
- **WHEN** 用户点击"送入计算器"按钮
- **THEN** 跳转回计算器页面，表达式区已填充转换后的表达式

### Requirement: 自然语言查询页面
系统 SHALL 提供 `NlQueryPage`，用户输入查询后展示解析结果与计算结果，可保存到历史。

#### Scenario: 执行查询
- **WHEN** 用户输入 `"1 2 3 4 5 的平均值"` 并点击"执行"
- **THEN** 显示 operation=stats、data=[1,2,3,4,5]、result=3.0

#### Scenario: 保存到历史
- **WHEN** 用户点击"保存到历史"按钮
- **THEN** 调用 HistoryStore.add 保存一条 statistics 类型记录

### Requirement: 分享对话框
系统 SHALL 提供 `ShareDialog`，包含三个 Tab：文本分享、分享码、解码导入。

#### Scenario: 文本分享
- **WHEN** 用户在文本 Tab 点击"复制全部"
- **THEN** 历史记录格式化文本写入剪贴板，SnackBar 提示成功

#### Scenario: 生成分享码
- **WHEN** 用户切到分享码 Tab
- **THEN** 显示 base64 字符串，可复制

#### Scenario: 解码导入
- **WHEN** 用户在解码 Tab 粘贴分享码并点击"解码预览"
- **THEN** 显示解码后的记录列表，可点击"导入到我的历史"批量保存

## MODIFIED Requirements

### Requirement: 计算器页面导航
计算器页面 AppBar "更多"菜单 SHALL 新增 3 项：公式识别、自然语言、协作分享，点击跳转到对应子页面。

#### Scenario: 跳转公式识别
- **WHEN** 用户点击 AppBar 菜单中的"公式识别"
- **THEN** 跳转到 `FormulaRecognitionPage`

#### Scenario: 跳转自然语言
- **WHEN** 用户点击 AppBar 菜单中的"自然语言"
- **THEN** 跳转到 `NlQueryPage`

#### Scenario: 跳转协作分享
- **WHEN** 用户点击 AppBar 菜单中的"协作分享"
- **THEN** 跳转到 `ShareDialog`（以页面或对话框形式呈现）

### Requirement: 历史页面操作
历史页面 AppBar SHALL 新增"分享"按钮（`Icons.share`），点击弹出 `ShareDialog`。

#### Scenario: 工具栏完整
- **WHEN** 进入历史页面
- **THEN** AppBar 显示 6 个按钮：导出 PDF、导出图片、导出 CSV、生成报告、分享、清空
