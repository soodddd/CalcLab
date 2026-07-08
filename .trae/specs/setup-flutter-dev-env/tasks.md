# Tasks

## 阶段 0：环境前置确认（已完成）

- [x] Task 0: 环境扫描
  - [x] SubTask 0.1: 确认 Android Studio 已安装于 `C:\Program Files\Android\Android Studio`
  - [x] SubTask 0.2: 确认 JBR JDK 21 已就绪，`JAVA_HOME` 已配置
  - [x] SubTask 0.3: 确认 VS Code、Git 已安装
  - [x] SubTask 0.4: 确认 `ANDROID_HOME` env var 已指向 `C:\Users\forek\AppData\Local\Android\Sdk`（目录尚未创建）
  - [x] SubTask 0.5: 确认 Flutter / Dart / sdkmanager / adb 均未在 PATH 中

## 阶段 1：安装 Flutter SDK

- [x] Task 1: 下载并解压 Flutter SDK
  - [x] SubTask 1.1: 创建目录 `c:\src`
  - [x] SubTask 1.2: 通过 `git clone -b stable` 获取 Flutter（替代 ZIP，便于后续 upgrade）
  - [x] SubTask 1.3: 解压到 `c:\src\flutter`
  - [x] SubTask 1.4: 将 `c:\src\flutter\bin` 追加到用户 PATH，并设置 `PUB_HOSTED_URL` / `FLUTTER_STORAGE_BASE_URL` 国内镜像
  - [x] SubTask 1.5: 验证 `flutter --version` = 3.44.4 stable / Dart 3.12.2

## 阶段 2：Android SDK 组件

- [x] Task 2: 安装 Android Command-line Tools
  - [x] SubTask 2.1: 创建目录 `c:\Calclab\.android-sdk\cmdline-tools`（沙箱限制，改用项目内路径）
  - [x] SubTask 2.2: 下载 `commandlinetools-win-11076708_latest.zip`（146.47 MB）
  - [x] SubTask 2.3: 解压到 `c:\Calclab\.android-sdk\cmdline-tools\latest\`（务必包含 latest 子目录）
  - [x] SubTask 2.4: 将 `c:\Calclab\.android-sdk\cmdline-tools\latest\bin` 与 `platform-tools` 加入用户 PATH，并设置 `ANDROID_HOME`/`ANDROID_SDK_ROOT` 指向 `c:\Calclab\.android-sdk`（移除 AppData\Local\Android 旧条目）
  - [x] SubTask 2.5: 验证 `sdkmanager --version` = 12.0

- [x] Task 3: 安装 SDK 组件并接受许可
  - [x] SubTask 3.1: 执行 `sdkmanager "platform-tools" "platforms;android-34" "build-tools;34.0.0"`
  - [x] SubTask 3.2: 通过 `type yfile.txt | sdkmanager --licenses` 接受全部许可（cmd.exe 管道）
  - [x] SubTask 3.3: 验证 `sdkmanager --list_installed` 包含上述三项（build-tools;34.0.0=34.0.0, platform-tools=37.0.0, platforms;android-34=3）
  - [x] SubTask 3.4: 验证 `adb --version` = 1.0.41 / 37.0.0-14910828

## 阶段 3：VS Code 扩展

- [x] Task 4: 安装 Flutter 扩展
  - [x] SubTask 4.1: 执行 `code --install-extension Dart-Code.flutter`（v3.138.0，附带 dart-code.dart-code）
  - [x] SubTask 4.2: 验证 `code --list-extensions` 包含 `dart-code.flutter`

## 阶段 4：项目脚手架与依赖

- [x] Task 5: 初始化 Flutter 项目
  - [x] SubTask 5.1: 备份现有 `CalcLab-创意方案.md` 与 `.trae\` 目录到 `c:\Calclab\.tmp-backup-calclab`（沙箱限制 c:\src\backup-calclab 不可写，改用项目内临时目录）
  - [x] SubTask 5.2: 在 `c:\Calclab\` 执行 `flutter create --org com.calclab --project-name calclab --platforms=android .`（脚手架创建成功；首次 pub get 因镜像/env 未在会话内生效而失败，已修复）
  - [x] SubTask 5.3: 修改 `android\app\build.gradle.kts`（Kotlin DSL）的 `applicationId` 为 `com.calclab.app`（Flutter 3.44 默认 .kts 而非 .gradle）
  - [x] SubTask 5.4: 恢复 `CalcLab-创意方案.md` 与 `.trae\` 目录
  - [x] SubTask 5.5: 验证 `flutter analyze` 无 error（No issues found!，需重定向 `LOCALAPPDATA` 到 `c:\Calclab\.localappdata` 与 `PUB_CACHE` 到 `c:\Calclab\.pub-cache` 绕过沙箱）

- [x] Task 6: 预装核心依赖
  - [x] SubTask 6.1: 编辑 `pubspec.yaml` 添加 dependencies（已添加全部 11 项，无版本约束让 pub 解析最新兼容版）
  - [x] SubTask 6.2: 在 dev_dependencies 确认 `flutter_lints`（flutter create 已自动生成 ^6.0.0）
  - [x] SubTask 6.3: 执行 `flutter pub get`（72 个依赖变更，退出码 0）
  - [x] SubTask 6.4: 已安装版本：flutter_math_fork 0.7.4 / math_expressions 3.1.0 / fl_chart 1.2.0 / path_provider 2.1.6 / shared_preferences 2.5.5 / pdf 3.13.0 / printing 5.15.0 / image 4.9.1 / file_picker 11.0.2 / url_launcher 6.3.2 / intl 0.20.3

- [x] Task 7: 配置 Lint
  - [x] SubTask 7.1: `analysis_options.yaml` 已存在且 include `package:flutter_lints/flutter.yaml`（flutter create 自动生成，保留注释）
  - [x] SubTask 7.2: 执行 `flutter analyze` 验证 lint 生效（No issues found!，9.5s）

## 阶段 5：版本控制

- [x] Task 8: 初始化 Git 仓库
  - [x] SubTask 8.1: 执行 `git init`（无 .git，已初始化）
  - [x] SubTask 8.2: `.gitignore` 已包含 `build/`、`.dart_tool/`、`.flutter-plugins`、`.flutter-plugins-dependencies`（flutter create 自动生成）
  - [x] SubTask 8.3: 额外把 `.android-sdk/` 与 `.localappdata/` 加入 `.gitignore`（沙箱 SDK/缓存不提交）
  - [x] SubTask 8.4: `git add .` 后提交 `chore: init flutter dev env and scaffold`（31 文件，1896 行，commit 6cd30d0，用 GIT_AUTHOR/COMMITTER 环境变量设身份，未改 git config）
  - [x] SubTask 8.5: 验证 `git log --oneline` = 1 条提交

## 阶段 6：最终验证

- [x] Task 9: 完整 doctor 验证
  - [x] SubTask 9.1: 执行 `flutter doctor -v`（"No issues found!"）
  - [x] SubTask 9.2: 确认 Flutter [√]、Android toolchain [√]（Platform android-36, build-tools 34.0.0, All licenses accepted）、VS Code 无 error（doctor 因沙箱无法运行 code 子进程检测，但独立验证：code 1.126.0 + dart-code.flutter v3.138.0 已装）；为满足 Flutter 3.44.4 要求额外安装了 platforms;android-36
  - [x] SubTask 9.3: doctor 输出已保存至 `.trae\specs\setup-flutter-dev-env\doctor-output.txt`（含 VS Code 独立验证附注）

# Task Dependencies
- Task 2 依赖 Task 1（`flutter doctor --android-licenses` 需要 Flutter）
- Task 3 依赖 Task 2（licenses 需要 cmdline-tools）
- Task 4 与 Task 5 可并行（互不依赖）
- Task 5 依赖 Task 1（`flutter create` 需要 Flutter SDK）
- Task 6 依赖 Task 5
- Task 7 依赖 Task 6
- Task 8 依赖 Task 7
- Task 9 依赖 Task 8
