# 开发与测试

本文面向需要运行、修改或验证 KGMusic 的开发者。所有命令均在仓库根目录执行。

## 工具链

检查和发布工作流使用 Flutter stable、Rust stable，不要求本地安装特定补丁版。
工作流中 GitHub Action 的提交哈希固定的是安装器，不是编译器版本。

- Dart 的约束是 `^3.12.0`。当前锁文件中的 `sqflite`、`file_selector_android` 等
  要求 Flutter ≥ 3.44.0 和 Dart ≥ 3.12.0。切换 Flutter 后运行 `flutter pub get`；
  SDK 自带包的约束可能不同，不要为了切换工具链删除锁文件、使用 `dependency_overrides`
  或提交与任务无关的解析变化。
- Rust 的[最低版本](../native/kugou_bridge/Cargo.toml)为 1.88；`kugou_sdk` 0.2.9
  使用 [Rust 2024 的 let 链](https://blog.rust-lang.org/2025/06/26/Rust-1.88.0/#let-chains)，
  在 1.85 上无法编译。默认使用 stable 即可。
- 普通依赖使用兼容版本范围，应用的 `pubspec.lock`、`Cargo.lock` 仍需提交。
  升级桌面插件时同步核对许可证；升级 `kugou_sdk`、Freezed 或 Flutter Rust Bridge
  时需单独验证 SDK 映射与生成文件。FRB 的 Dart 包、Rust crate、代码生成器需同版本。

还需要：

- Android：Android SDK、NDK 和 Java 17；使用真机或模拟器时执行 `flutter devices` 确认。
- Linux：GTK 3、libsecret、libmpv、Ayatana AppIndicator，以及 CMake/Ninja 工具链。
- Windows：Visual Studio 的“Desktop development with C++”、Windows SDK、MSVC Rust
  toolchain。MSIX 只能在 Windows 主机创建。

Ubuntu/Debian 上安装 Linux 构建依赖：

```bash
sudo apt-get update
sudo apt-get install -y \
  appstream clang cmake desktop-file-utils libayatana-appindicator3-dev \
  libgtk-3-dev libmpv-dev libsecret-1-dev ninja-build pkg-config
```

运行 Linux 桌面版还需要可用的 Secret Service 凭据服务。详细的运行时依赖和各平台
行为见[平台支持](platforms.md)。

## 首次准备与运行

```bash
flutter pub get
flutter run
```

`flutter run` 会根据已连接设备选择目标；指定平台时使用 Flutter 标准的设备 ID 或
`-d linux`、`-d windows`。首次 Android 构建会下载所需的 Gradle/NDK 组件。

## 日常工作流

1. 在修改前定位职责边界：页面在 `lib/features/`，可复用业务在 `lib/core/`，SDK 调用
   经 `lib/core/native/music_sdk.dart`，Bridge 实现在 `native/kugou_bridge/`。
2. 先为行为写或调整聚焦测试，再修改实现。测试文件与实现职责同名，位于 `test/`。
3. 在 Dart 与 Rust 两侧分别完成静态检查、单元测试和必要的生成代码更新。
4. 通过目标平台完成冒烟验证；涉及登录、播放器、托盘或媒体键时，纯单元测试不能替代。

不要为方便调试将会话、令牌、设备 ID 或真实网络响应写入 fixture、日志或提交信息。

## 验证命令

提交前至少运行与变更范围匹配的检查：

```bash
flutter analyze
flutter test
cargo test --manifest-path native/kugou_bridge/Cargo.toml
```

Flutter 3.47 起将旧 Material 入口标记为弃用，而替代包 `material_ui` 要求
Flutter ≥ 3.47。兼容 3.44 期间，可在 `flutter pub get` 后使用 CI 同款
`bash tool/analyze.sh`：只允许旧 Material 导入的弃用提示，其他诊断仍会失败。
将来提高最低 Flutter 版本时，一并迁移导入并移除该兼容检查。

构建命令：

```bash
flutter build apk --debug
flutter build linux --release
flutter build windows --release
```

Android、Linux 和 Windows 的正式可分发包由 CI 构建；本地发布打包流程见
[发布](releasing.md)。

### 按变更类型选择验证

| 变更 | 最低验证 | 额外关注 |
| --- | --- | --- |
| Widget、路由、状态 | `flutter analyze`、相关 `flutter test` | 小屏/桌面布局与登录重定向 |
| 播放、队列、缓存 | 相关 Dart 测试 | 真实设备播放、媒体通知或桌面媒体键 |
| Drift 表/迁移 | `flutter test` | 新旧 schema 迁移、账号切换和缓存清理 |
| Rust Bridge/SDK 映射 | `cargo fmt --all --check`、`cargo test`、Dart 测试 | 重新生成 FRB 绑定和错误映射 |
| Linux/Windows 集成 | `flutter build linux/windows --release` | 系统依赖、托盘、MPRIS/SMTC |
| Android 签名/发布 | CI release workflow | 不使用 debug 签名、APK/AAB 校验 |

## 生成代码

以下文件由工具生成，禁止直接编辑：

- Drift：`lib/core/database/app_database.g.dart`
- Freezed：对应模型的 `*.freezed.dart`
- Flutter Rust Bridge：`lib/src/rust/` 与 Rust 侧生成绑定

修改 Drift 表、Freezed 注解后运行：

```bash
dart run build_runner build
```

修改 Rust Bridge 的公开 API、DTO 或 `flutter_rust_bridge.yaml` 后运行：

```bash
flutter_rust_bridge_codegen generate
```

生成后检查 diff，只提交由本次源代码变更产生的文件。不要以格式化或代码生成的副作用
混入无关改动。

## 日志与本地数据

应用日志位于应用支持目录的 `logs` 子目录；设置页可查看、导出和清理日志。普通等级不
记录请求/响应头或正文，Debug URL 摘要会遮盖认证查询值。只有设置页显式确认的 Trace 会
输出更详细网络跟踪（正文超过 8 KiB 时截断），凭据、验证码和敏感设备字段在写盘前脱敏，
并在重启后回落到 Debug。开发中需要重置登录状态时，使用应用内退出登录或
系统设置清除应用数据，避免手工复制安全存储内容。

Drift 数据库保存音乐库读模型、推荐画像与非敏感响应缓存。音频缓存位于临时目录，可在
应用设置中清理，不会删除登录状态或音乐库。

## 排障顺序

| 症状 | 优先检查 | 常见根因 |
| --- | --- | --- |
| 启动失败 | 启动失败页与应用日志 | Flutter Rust Bridge 初始化、数据库、音频或安全存储不可用 |
| 登录循环或自动退出 | `AuthController` 流程与安全存储 | 会话 schema/设备身份不匹配、token 失效 |
| 页面数据不刷新 | repository 缓存策略与 provider | TTL 命中、账号未激活、请求合并或网络错误 |
| 歌曲无法播放 | `MusicAudioHandler` 日志和解析结果 | 资源权限、临时 URL、网络、试听限制 |
| Linux/Windows 无媒体控制 | 平台依赖和插件注册时机 | MPRIS/SMTC 后端未在创建播放器前初始化 |

导出日志只用于最小化复现。报告问题时附上应用版本、平台、复现步骤和脱敏错误信息，不附
会话或签名材料；Trace 复现完成后应切回较低等级并清空现有日志。

## 日常 CI

`checks.yml` 在 PR、主分支提交和发布工作流调用时运行。也可在 Actions → Checks 手动运行，
不会创建 Release。同一 PR 的新提交会取消旧检查，不取消发布任务。

- `Flutter and Rust`：格式、分析、单元测试、Clippy 和 Rust 许可证校验。
- 发布脚本的离线 Python fixture 在普通 Checks 也执行，不接触签名凭据、不上传产物、不发布。
- `Android ARM64`：独立构建 Debug APK 并检查 `libflutter.so` 和 `libkugou_bridge.so`。
  Rust 桥使用 Flutter 请求的 ABI，显式指定 ARM64 时不再额外编译模拟器架构。
- 两项并行，均成功后原有的 `verify` 检查才通过。发布版本解析、签名与上传由 `desktop.yml` 负责。

复现 Android 检查：在已配置 Java 17、Android SDK 和 NDK 的环境运行
`flutter pub get`、`flutter build apk --debug --no-pub --target-platform android-arm64`。
Flutter stable 更新后，先核对该 job 的工具链版本与第一条 Gradle 错误；升级时同步检查
Gradle、AGP、Kotlin 兼容性和 Wrapper 发行包校验和，不跳过依赖校验。

数据库当前为 v10，队列已从临时响应缓存迁入独立账号记录。缓存与数据库测试通过 `AppDatabase(now: ...)`
或 `AppDatabase.forTesting(..., now: ...)` 注入同一时钟。性能优化须记录同一 Android 设备上的滚动、
转场、歌词和连续切歌基线；没有设备时明确标记未验证，不以单元测试替代实机性能结论。


显式验证玻璃坐标及胶囊标签（有支持 `ImageFilter.shader` 的渲染器时）：

```sh
flutter test --enable-impeller --dart-define=UI_REQUIRE_REFRACTION=true \
  tool/glass_geometry_test.dart tool/tab_lens_optics_test.dart
```

该命令必须实际拥有受支持的渲染器；没有时会失败，而不是把未执行的像素断言当成验证通过。
普通测试不模拟真实 Android 切网及系统通知点击，也不代替 Windows 原生窗口或性能验收。
