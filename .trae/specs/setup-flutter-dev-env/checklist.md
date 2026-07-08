# 环境搭建验收清单

## 前置确认（已扫描）
- [x] Android Studio 已安装（`C:\Program Files\Android\Android Studio`）
- [x] JDK 已就绪（JBR OpenJDK 21.0.9，`JAVA_HOME` 已配置）
- [x] VS Code 已安装
- [x] Git 已就绪（2.53.0）
- [x] `JAVA_HOME` / `ANDROID_HOME` / `ANDROID_SDK_ROOT` 环境变量已存在

## Flutter SDK
- [x] Flutter 解压到 `c:\src\flutter`
- [x] `c:\src\flutter\bin` 已追加到用户 PATH
- [x] `flutter --version` = 3.44.4 stable
- [x] `dart --version` = 3.12.2
- [x] 已设置 PUB_HOSTED_URL / FLUTTER_STORAGE_BASE_URL 国内镜像

## Android SDK
- [x] cmdline-tools 已解压到 `c:\Calclab\.android-sdk\cmdline-tools\latest\`
- [x] `c:\Calclab\.android-sdk\cmdline-tools\latest\bin` 已加入用户 PATH
- [x] `ANDROID_HOME`/`ANDROID_SDK_ROOT` 已指向 `c:\Calclab\.android-sdk`（沙箱内）
- [x] `sdkmanager --version` 可执行（= 12.0）
- [x] `platform-tools` 已安装（37.0.0）
- [x] `platforms;android-34` 已安装
- [x] `build-tools;34.0.0` 已安装
- [x] `adb --version` 可执行（1.0.41）
- [x] `sdkmanager --licenses` 全部已接受

## VS Code 扩展
- [x] `code --list-extensions` 包含 `dart-code.flutter`（v3.138.0）

## 项目脚手架
- [x] `c:\Calclab\pubspec.yaml` 存在且 project name 为 `calclab`
- [x] `c:\Calclab\android\app\build.gradle.kts` 的 `applicationId` 为 `com.calclab.app`（Flutter 3.44 用 Kotlin DSL）
- [x] `c:\Calclab\lib\main.dart` 存在
- [x] `c:\Calclab\android\` 目录存在
- [x] `c:\Calclab\CalcLab-创意方案.md` 与 `.trae\` 仍存在（未被脚手架覆盖）
- [x] `flutter analyze` 退出码为 0（No issues found!）

## 依赖预装
- [x] `pubspec.yaml` dependencies 中包含全部以下条目：
  - flutter_math_fork (0.7.4)
  - math_expressions (3.1.0)
  - fl_chart (1.2.0)
  - path_provider (2.1.6)
  - shared_preferences (2.5.5)
  - pdf (3.13.0)
  - printing (5.15.0)
  - image (4.9.1)
  - file_picker (11.0.2)
  - url_launcher (6.3.2)
  - intl (0.20.3)
- [x] `flutter_lints` 在 dev_dependencies 中（^6.0.0）
- [x] `flutter pub get` 退出码为 0（72 个依赖变更）
- [x] `pubspec.lock` 已生成

## Lint
- [x] `analysis_options.yaml` 存在
- [x] `analysis_options.yaml` include `package:flutter_lints/flutter.yaml`
- [x] `flutter analyze` 按 lint 规则输出（No issues found!）

## Git
- [x] `.gitignore` 存在且包含 `build/`、`.dart_tool/`、`.flutter-plugins*`（含 `.android-sdk/`、`.localappdata/`）
- [x] 至少存在 1 条提交（6cd30d0）
- [x] 提交 message 描述环境初始化（chore: init flutter dev env and scaffold）

## 最终验证
- [x] `flutter doctor -v` 中 Flutter、Android toolchain 无 error（[√]）
- [x] VS Code 无 error（doctor 因沙箱无法检测，独立验证：code 1.126.0 + dart-code.flutter v3.138.0 已装）
- [x] doctor 输出已保存至 `.trae\specs\setup-flutter-dev-env\doctor-output.txt`（含 VS Code 独立验证附注）
- [x] 新开 PowerShell 会话后 PATH 变量仍生效（持久化配置：ANDROID_HOME/ANDROID_SDK_ROOT/PUB_CACHE 已设为用户级环境变量）
