# CalcLab 开发环境搭建 Spec

## Why
CalcLab 方案（[CalcLab-创意方案.md](file:///c:/Calclab/CalcLab-创意方案.md)）选型为 Flutter 跨平台移动端 App。环境扫描结论：

| 组件 | 状态 |
| :--- | :--- |
| Android Studio | ✅ 已安装 `C:\Program Files\Android\Android Studio` |
| JDK | ✅ 已就绪（Android Studio 自带 JBR OpenJDK 21.0.9，`JAVA_HOME` 已配置） |
| VS Code | ✅ 已安装 `C:\Users\forek\AppData\Local\Programs\Microsoft VS Code` |
| Git | ✅ 已就绪 2.53.0 |
| 环境变量 | ✅ `JAVA_HOME` / `ANDROID_HOME` / `ANDROID_SDK_ROOT` 已配置 |
| Flutter SDK | ❌ 未安装 |
| Android SDK 组件 | ❌ 未下载（`%LOCALAPPDATA%\Android\Sdk` 目录不存在） |
| VS Code Flutter 扩展 | ❌ 未安装 |

需要补齐缺失项，并初始化项目脚手架与依赖，让后续 P0 功能开发可以直接进入业务代码，避免反复"手搓"配置。

## What Changes
- 下载并解压 Flutter SDK（stable channel）到 `c:\src\flutter`，加入 PATH
- 安装 Android SDK Command-line Tools 到 `%ANDROID_HOME%\cmdline-tools\latest\`
- 通过 `sdkmanager` 安装：
  - `platform-tools`
  - `platforms;android-34`
  - `build-tools;34.0.0`
- 接受 Android 许可协议（`flutter doctor --android-licenses` 全部接受）
- 安装 VS Code Flutter 扩展（含 Dart 依赖）
- 通过 `flutter doctor -v` 验证 Flutter 与 Android toolchain 无 error
- 在 `c:\Calclab\` 下使用 `flutter create` 初始化项目脚手架（applicationId `com.calclab.app`）
- 在 `pubspec.yaml` 中预装方案第 7 章列出的核心依赖：
  - `flutter_math_fork`（数学公式渲染）
  - `math_expressions`（表达式解析基线）
  - `fl_chart`（2D 图表）
  - `path_provider` / `shared_preferences`（本地存储）
  - `pdf` + `printing`（导出 PDF）
  - `image`（导出图片）
  - `file_picker`（数据导入）
  - `url_launcher`（外链）
  - `intl`（国际化/数字格式）
- 添加 `analysis_options.yaml`（启用 `flutter_lints`）
- 初始化 git 仓库并完成首次提交（如尚未初始化）

## Impact
- Affected specs: 无（首个 spec）
- Affected code:
  - `c:\Calclab\pubspec.yaml`
  - `c:\Calclab\analysis_options.yaml`
  - `c:\Calclab\lib\` 脚手架
  - `c:\Calclab\android\` 配置
  - 系统环境变量（PATH 追加 `c:\src\flutter\bin` 与 Android cmdline-tools）

## Scope Notes
- 目标平台：**仅 Android**（Windows 主机无法构建 iOS；iOS 在后续 Mac 环境补充）
- 不重复安装 Android Studio / JDK / VS Code（已就绪）
- 直接使用 Android Studio 自带 JBR（JDK 21）作为构建 JDK——Android Gradle Plugin 8.x 支持 JDK 17+
- 不在当前阶段写业务代码（仅脚手架默认模板）

## ADDED Requirements

### Requirement: Flutter SDK 安装
系统 SHALL 安装 Flutter 最新稳定版（stable channel）到 `c:\src\flutter`，并将 `c:\src\flutter\bin` 追加到用户 PATH。

#### Scenario: 验证 Flutter 安装
- **WHEN** 在新开的 PowerShell 执行 `flutter --version`
- **THEN** 输出 Flutter 与 Dart 版本号，channel 为 stable

### Requirement: Android Command-line Tools 安装
系统 SHALL 安装 Android SDK Command-line Tools 到 `%ANDROID_HOME%\cmdline-tools\latest\`，并将 `%ANDROID_HOME%\cmdline-tools\latest\bin` 加入用户 PATH。

#### Scenario: 验证 sdkmanager
- **WHEN** 执行 `sdkmanager --version`
- **THEN** 输出版本号，无报错

### Requirement: Android SDK 组件安装
系统 SHALL 通过 `sdkmanager` 安装 `platform-tools`、`platforms;android-34`、`build-tools;34.0.0`。

#### Scenario: 组件验证
- **WHEN** 执行 `sdkmanager --list_installed`
- **THEN** 列表包含上述三项

### Requirement: Android 许可协议
所有 Android SDK 许可协议 SHALL 被接受。

#### Scenario: 许可验证
- **WHEN** 执行 `flutter doctor --android-licenses`
- **THEN** 所有许可证显示已接受

### Requirement: VS Code Flutter 扩展
VS Code SHALL 安装 `Dart-Code.flutter` 扩展（含 Dart 依赖）。

#### Scenario: 扩展验证
- **WHEN** 执行 `code --list-extensions`
- **THEN** 列表包含 `Dart-Code.flutter`

### Requirement: Flutter 项目脚手架
在 `c:\Calclab\` 下 SHALL 存在 Flutter 项目结构，applicationId 为 `com.calclab.app`。

#### Scenario: 项目可分析
- **WHEN** 在项目根执行 `flutter analyze`
- **THEN** 无 error（warnings 可接受）

### Requirement: 核心依赖预装
`pubspec.yaml` SHALL 包含方案第 7 章列出的全部依赖，且 `flutter pub get` 成功。

#### Scenario: 依赖获取成功
- **WHEN** 执行 `flutter pub get`
- **THEN** 退出码为 0，无版本冲突

### Requirement: Lint 配置
项目根 SHALL 存在 `analysis_options.yaml`，启用 `flutter_lints`。

#### Scenario: Lint 生效
- **WHEN** 执行 `flutter analyze`
- **THEN** 按 lint 规则输出诊断结果

### Requirement: Git 仓库初始化
项目 SHALL 纳入 git 版本控制，包含合理的 `.gitignore`（Flutter 默认模板），首次提交记录环境搭建成果。

#### Scenario: 提交验证
- **WHEN** 执行 `git log --oneline`
- **THEN** 至少存在一条提交，message 描述环境初始化

### Requirement: Doctor 最终验证
`flutter doctor -v` 中 Flutter 与 Android toolchain 项 SHALL 无 error。

#### Scenario: Doctor 验证
- **WHEN** 执行 `flutter doctor -v`
- **THEN** Flutter 项 √，Android toolchain 项 √（无 error）
