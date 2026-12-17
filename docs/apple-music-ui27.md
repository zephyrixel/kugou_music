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

## 组件几何校对

只测图中手机显示区，不包含设备外框、箭头引线或背景。以下是截图渲染值，非 Apple 公布的 points：以约 445 px 的有效显示宽度为分母，投影到同一 390 dp 比较画布（系数约 0.876）；边缘抗锯齿、玻璃晕染和取点使结果存在约 ±2 dp 误差。官方指南发布于 iOS 27 路径，但这些图没有给出确切 iPhone 型号、显示缩放或 27.x 内部版本。分别保留各来源自己的区域/语言。

| 参考与部件 | 图中尺寸（约）→ 390 dp 投影 | KG 的选择 |
| --- | --- | --- |
| [SG 播放器指南・浅色资料库/双胶囊](https://support.apple.com/en-sg/guide/iphone/iph676daac9b/27/ios/27)，[原图](https://ipcdn-web.apple.com/assets/v2/web/5eccc0d1-53d4-464d-ba63-1a84e4f4f0a6) | 底栏 400×70 px → 351×61；迷你条 400×55 px → 351×48；层间约 10 px → 9；迷你封面约 34 px → 30 | 390 dp 上两条对齐 20 dp 边距：350×61/48；9 dp 层间距；30 dp 封面。播放/下一首仍各 48 dp，双倍文字时可增高。 |
| 同一资料库截图：封面、列间距、轻量导航行 | 封面约 125 px → 110、圆角约 9–10 px → 8；间距约 13 px → 11；导航行节奏约 59 px → 52 | 保留现有 3 列和 12 dp 间距；封面 8 dp 圆角、普通文字单行省略，大字至多两行；轻量行最低 52 dp，不伪造图中不存在于 KG 的分类。 |
| [IE 搜索指南・浏览态/无键盘](https://support.apple.com/en-ie/guide/iphone/iph4b506b24d/27/ios/27)，[原图](https://ipcdn-web.apple.com/assets/v2/web/77e495e2-1727-4ec4-9021-a1908ec4fbb4) | 搜索框约 403×51 px → 353×45，胶囊形 | 350×48 dp；相对投影略高，保持输入与清空热区，留出系统字体放大空间。 |
| [欧洲英文待播指南・深色队列](https://support.apple.com/en-euro/guide/iphone/ipha4521ef7d/27/ios/27)，[原图](https://ipcdn-web.apple.com/assets/v2/web/a170239d-be58-4a81-9c97-a044fc8b5e54) | 模式胶囊约 82×44 px → 72×39 | 支持的两项 72×38 dp 可见胶囊、8 dp 间距，保留至少 48 dp 点击高度；不加不起作用的 AutoPlay/AutoMix 占位。 |
| KG 搜索范围、短确认、任务面板 | 以上 Apple Music 图未展示这三个与本应用等价的状态，不能量出精确半径或尺寸 | 分段范围保留 48 dp 点击行，普通文字可见轨道约 34 dp；确认框桌面/手机上限 320 dp、半径 30 dp 是本项目的收敛选择，不是 Apple 参数。任务面板保持键盘避让、等操作优先级与 28 dp 外圆角；缺乏同一面板截图，不作假精调。 |

[Apple 按钮](https://developer.apple.com/design/human-interface-guidelines/buttons)、[无障碍](https://developer.apple.com/design/human-interface-guidelines/accessibility)、[提示框](https://developer.apple.com/design/human-interface-guidelines/alerts)和[面板](https://developer.apple.com/design/human-interface-guidelines/sheets)是通用指导，不是 Apple Music 的私有规格。没有把系统热区缩到可见轮廓，也没有声称 Flutter 的圆角/折射与原生连续曲线完全相同。

## 底栏点击、拖拽和收起

- [WWDC26 UIKit Modernization 10:53](https://developer.apple.com/videos/play/wwdc2026/278/?time=653) 确认 iOS 27 能配置折叠后保留的突出标签；它是 UIKit 示例，不说明 Apple Music 每个标签的配置。继续保留 KGMusic 当前选择、展开入口和连续路由。
- [WWDC25 UIKit 8:35](https://developer.apple.com/videos/play/wwdc2025/284/?time=515) 说明反向滚动会展开栏、底栏附件从上方移到同行、空间不足时隐藏部分播放控件；其中有 Music 示例，但不是 27.3 同机录像。[Meet Liquid Glass](https://developer.apple.com/videos/play/wwdc2025/219/) 和 [SwiftUI 示例](https://developer.apple.com/videos/play/wwdc2025/323/) 解释随手指提升、光学回收及共享取样，不能据此抄出原生时长、弹簧或页面切换时刻。
- 旧实现松手会从位置维度直接删掉拖动加宽量，又让新路由重启已在运行的弹簧。现将手指定位和材质形变分别随连续进度计算，并保留接管偏移；松手时不重置胶囊宽度、起点或初始弹簧速度。触边只让轮廓沿原有玻璃的内侧贴合，不叠第二层背景模糊。保持“松手切页，光学回弹完成；取消不切页”的既有语义。
- 纵向滚动只累计本次手势行程，方向反转可中断上一次收起；收起切换交互面时取消已失效的横拖。减少动效继续使用即时定位，不启动回弹；语义、键盘焦点和单一迷你播放器保持原职责。
- 录制可复现：`UI_DOCK_HANDOFF=true` 配合 `UI_MOTION=true`、`UI_REQUIRE_REFRACTION=true` 运行 `tool/preview_ui_test.dart`，同一批离线数据拍点击、横拖松手/取消、滚动反向/收起/展开。没有获得能证明 Apple Music iOS 27.3 原生手势轨迹的录屏，不能宣称 1:1 或真机帧率。

### 选中胶囊的独立透镜

参考 [iOS 27 电话实录的按住和往返拖拽](https://github.com/shayann07/liquidglass/tree/main/review/atlas/ios-side-by-side-2026-10-20) 和 [Kyant Kotlin 实现（固定版本）](https://github.com/Kyant0/AndroidLiquidGlass/blob/28df770f7a7b4e5aec58b3a27e4e242c72739625/app/src/commonMain/kotlin/com/kyant/backdrop/catalog/components/LiquidBottomTabs.kt#L231-L281)。两者都不是 Apple Music 27.3 的逐帧规格。原生录像可见浮起轮廓与被透镜改变的图标像素，没有证据要求触点局部凹陷。

- 导航标签先绘制并单独保留纹理，选中胶囊在原底栏上对背景和标签分别折射。只在按住/回收时做局部放大、边缘折射与轻微色散，不增加一整屏模糊处理，也不复制可访问性树。保留标签纹理是为了避免主底栏已有背景滤镜时，Impeller 的第二层背景滤镜把原文字漏掉。
- 静止胶囊不折射，按住时双轴浮起。相对手速受独立带阻尼的形变影响，按住不放来回换向时保持浮起高度，只改变水平宽度和偏移，速度分量跟随反向并回弹；停住只减弱速度分量，不消掉透镜。iOS 27 电话实录抽查轮廓未见明显压扁，不凭 Kotlin 示例加上。松手提交，系统取消不切页。
- 不支持 ImageFilter.shader、用户降低透明度或需要高对比度时保留几何、颜色和触控，不强行启用折射。减少动效保留静态焦点和即时导航，不浮起、不回弹。用 `tool/tab_lens_optics_test.dart` 在完全同样的几何下开关着色器，比较实际字形亮区双向位移；实录模式可另设 `UI_DOCK_WIGGLE=true` 验证整个往返过程中不离手。

## 全屏播放器回到迷你条

- [SimpMusic 的 Now Playing（固定源码）](https://github.com/maxrave-dev/SimpMusic/blob/04b39c5f1021d53e4486c074317e1cb0448a207b/composeApp/src/commonMain/kotlin/com/maxrave/simpmusic/ui/screen/player/NowPlayingScreen.kt#L129-L170) 使用标准 Compose 全高模态 Sheet，禁止停在半开；点收起先等待 Sheet 隐藏再关闭播放器。参考的是关闭时序和下拉手感，不把这份源码说成共享封面形变，也不移植它。Apple [WWDC22 8:59](https://developer.apple.com/videos/play/wwdc2022/10147/?time=539) 说明 Music 从迷你条呈现、可跟手下拉关闭；这是较早的交互语义，不是 Apple Music iOS 27.3 的原生尺寸或弹簧参数。
- 旧版全屏卡片退出到屏幕下缘，但封面飞往小条；新版从用户实际点击的迷你条采集几何，全屏外框、背景揭露和控件消失由同一进度驱动。封面继续使用原 Hero 与既有下缘渐隐，不让标题/按钮整体挤成缩略图。
- 点击、慢拉、快甩以及取消用同一条进度，反向不切另一条透明度曲线。全屏控件进入退场后让出焦点和命中；不另建第二份播放控件。通知进入、恢复路由或视口变化导致找不到有效小条坐标时用普通滑动，不伪造落点。减少动效跳过位移。
- 在离线截取中，`UI_PLAYER_RETURN=true` 配合 `UI_MOTION=true` 同轨迹录制四种动作；这是项目的真实 Flutter 渲染，不是苹果真机的逐帧比对。
