# Apple Music iOS 27 参考实现与验收

本分支重做 KGMusic 的界面，不更换 Lite 后端，也不接入 Apple Music 服务或引入 iOS 发布目标。
Apple 的图标、品牌、字体和封面不是应用资源。这里只复现公开可观察的布局与交互，安卓和桌面继续使用 KGMusic 自己的数据、文字和可访问性接口。

## 参考证据

| 参考 | 能验证什么 | 不能验证什么 |
| --- | --- | --- |
| [iOS 27 播放器](https://support.apple.com/guide/iphone/use-the-music-player-controls-iph676daac9b/27/ios/27)、[iOS 27 播放队列](https://support.apple.com/en-euro/guide/iphone/ipha4521ef7d/27/ios/27) | 封面沉浸、播放器控件位置、待播布局、资料库与迷你播放器的关系 | 单张图不能证明三个主题状态或任何动画时序 |
| [Apple Liquid Glass 材质](https://developer.apple.com/videos/play/wwdc2025/219/)、[锚点菜单和播放器底栏收缩](https://developer.apple.com/videos/play/wwdc2025/284/?time=1139) | 随触点高光、形变、同源展开和回收；媒体配件在导航收起后的布局变化 | 这是平台机制演示，不是 Apple Music iOS 27.3 的逐帧实机对照 |
| [Apple 开发者版本记录](https://developer.apple.com/news/releases/) | 比对目标版本：iOS 27.3（24C69） | 此工作环境没有该版本的 iPhone 或对照录屏 |

## 实现

- **全应用结构：** 首页、发现、电台、资料库和搜索；设置、账号、日志、歌单与收藏继承同一排版、颜色与玻璃组件。桌面改用可键盘操作的侧栏；歌词、待播与播放器控件在大屏分栏，小屏在同一播放器路由切换。
- **材质：** `KgGlass` 的 Impeller 图像滤镜从真实背景采样，按玻璃圆角做边缘折射；其余渲染器使用裁剪的模糊底板。减少透明度或高对比度关闭采样，使用不透明材质。玻璃主要给浮动控制件和覆盖层，不装饰整张滚动列表。
- **触摸：** `KgLiquidResponse` 只改变绘制，不挪动实际命中区；高光跟随接触点，弹簧回弹。导航选择胶囊可横拖，只有真实松手才切换，取消回原位。滚动触发底栏收缩时，复用同一个迷你播放器，不丢播放状态。进度和音量的玻璃胶囊由 Slider 自己的交互状态驱动。
- **菜单：** `KgGlassMenuButton` 取得触发控件的实际矩形，长按/右键则从触点展开。同一轨迹反向收起，圆角、边缘形变量和标签可见度独立；支持安全区边界折返、滚动、方向键、Enter、Esc 和禁用项。播放器“更多”、歌曲长按、播放器音质选择均使用这条路径；设置中的默认音质仍是独立选择面板。工程曲线不是 Apple 的私有曲线。
- **播放：** 封面 Hero、可拦截回拉、保留背景淡出和系统返回同步。同一实际队列状态驱动标题、封面、歌词和音量；触摸取消不切歌，歌词手动浏览不被播放进度抢回。音质和歌曲权限仍由原实际服务决定。
- **可访问性：** 公开控件保留 Flutter 语义、键盘焦点和动作；减少动态效果时关闭玻璃形变与长位移。评审覆盖普通文字、2 倍文字、窄屏、横屏和桌面。屏幕阅读器、外部键盘和物理触觉仍需真机验证。

### 第二轮：菜单、光学、浮动底栏

- **菜单**由原有 `PopupRoute` 驱动，不增加业务状态。打开中途退出从当下形状和速度回收；按钮原图标由无语义的过渡前景临时接棒，长按从触点启动。宽度、高度和标签揭示使用不同响应，但共用同一路由时钟。无动画、键盘与后退仍走原路由语义；菜单失去路由焦点后拒绝再次触发选择。
- **材质**按菜单、底栏、工具栏和普通覆盖层配置折射、面层雾度和方向边缘光。Impeller 路径让边缘折射保留更多细节；其他后端保持有界模糊。高对比度／降低透明度绕开背板采样。
- **底栏**沿用同一个浮动播放器与导航密度，展开标签、紧凑入口、快捷切歌在相同物理时钟上连续交接；过渡画面不增加第二份可读屏或可点击的入口。

本轮是跨平台近似，不是从 Apple 后端取图：暂未加入真正共用的融合轮廓或 Apple 原生触觉，也未改变播放队列、登录数据或 SDK 依赖。还需要 iOS 27.3 同机录屏、安卓真实 60/120Hz 和桌面 GPU 验收。

### 第三轮：移除用户能看到的 MD3 残留

核对 [Apple Music iOS 27 播放器和资料库实图](https://support.apple.com/en-sg/guide/iphone/iph676daac9b/27/ios/27)、[歌单创建编辑](https://support.apple.com/en-lamr/guide/iphone/iph21addc265/27/ios/27)、[Apple Alerts](https://developer.apple.com/design/human-interface-guidelines/alerts)、[Sheets](https://developer.apple.com/design/human-interface-guidelines/sheets?changes=_1_1) 与 [iOS 27 SDK 说明](https://developer.apple.com/documentation/ios-ipados-release-notes/ios-ipados-27-release-notes)。

- 资料库手机三列第四项换行，宽屏四列；Apple 官方资料库图仍是五项同一胶囊、选中为蓝色，本轮不凭其他产品样例拆出搜索，也不伪造歌手/专辑/下载分类或宣称这些快捷项已支持手动固定。
- 创建／编辑歌单是键盘安全的任务面板，顶部负责取消与提交，字段区独立可滚动。仅支持既有歌单字段；不模拟仅在美国可用的 Playlist Playground 功能。删除、清理等简短确认用居中消息和同级圆形动作；大字改竖排，键盘先聚焦取消。
- 搜索、登录和歌单表单保留真的文本编辑、验证和输入法，但不再画浮动 MD3 标签和厚描边；搜索用独立胶囊与中性的分段轨道。默认音质的选中状态由末尾勾选表达。安卓及桌面的设置开关使用一致的 iOS 轮廓。
- 保留 Material 底层的语义、键盘和焦点实现，不按类名机械重写。上述跨平台改动并不等于 Apple Music iOS 27.3 真机逐项相同，也未改动账号、存储、SDK、播放或音乐库的数据协议。

## 本地复现

从仓库根目录运行。Flutter/Dart 按 [开发说明](development.md) 配置。

```bash
flutter pub get
bash tool/analyze.sh
dart format --output=none --set-exit-if-changed lib test tool
flutter test --no-pub
flutter test --no-pub --dart-define=UI_REVIEW_DIR=build/ui-review tool/preview_ui_test.dart
# 单独验证深色的玻璃菜单、动效和 Impeller：
flutter test --no-pub --dart-define=UI_REVIEW_LAYOUT=phone --dart-define=UI_REVIEW_DARK=true --dart-define=UI_MOTION=true tool/preview_ui_test.dart
flutter test --enable-impeller --no-pub --dart-define=UI_REVIEW_LAYOUT=phone tool/preview_ui_test.dart
```

评审脚本真实运行 Flutter 路由、组件和绘制，使用本地歌单、歌词和控制器夹具，无需登录。
`UI_GLASS_SOLID=true` 启用不透明材质。`UI_ARTWORK_DIR` 可指定
`forest.jpg`、`sea.jpg`、`mountain.jpg` 的临时目录，见[历史评审图源](ui-design.md)。
按 16ms 测试时钟制作的动效视频不是实机帧率或 Android GPU 基准。

## 真机验收清单（尚未通过）

1. 指定 iPhone 机型、iOS build、地区、Apple Music 账号、深浅主题、降低透明度和动态效果开关。用一致素材录制播放器更多、歌曲长按、音质选项、底栏拖动和取消。逐帧标记触点、边框、形变、文字进入、回收和恢复焦点，再判断视觉差异；不能用普通 Flutter 截图给出“一比一”结论。
2. 在 Android 60/120Hz 实机分别跑 Impeller、模糊降级和不透明路径；录制栅格/界面耗时、掉帧、亮暗封面、前后台切换和内存，结合 TalkBack、系统返回、系统字体和真实媒体键验收。
3. 在 Windows、Linux 真机核对桌面字体、窗口调整、鼠标右击和大字模式；仅构建成功不代表这些行为验收通过。
