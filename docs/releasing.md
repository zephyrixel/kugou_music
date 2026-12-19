# 发布指南

[Release 工作流](../.github/workflows/desktop.yml)仅在推送版本 tag 后触发。普通
Checks 不创建 Release，也不用发布签名密钥。

## 版本

- 正式版：`vMAJOR.MINOR.PATCH+BUILD`，tag 必须指向已经合入 `main` 的提交。
- 预发布版：`vMAJOR.MINOR.PATCH-rc.N+BUILD`。GitHub 标记为 Prerelease，不设为 Latest；
  试跑发布工作流时，也允许从最新 `main` 派生的 `release/tag-platform-assets` 分支。
- 兼容不带 `+BUILD` 的正式 tag，使用 Actions 运行编号；推荐始终显式写出并递增
  `BUILD`，避免下一个构建的 Android `versionCode` 低于已安装版本。
- 组件不能有前导零。主/次/修订号和第四段构建号不得超过 65535；构建号和 RC 序号必须为正整数。
  对 APK 使用不含 `-rc.N` 的 `versionName`，用明确构建号区分 RC 和正式包。

例如（版本和构建号按实际情况修改）：

```bash
git tag v1.2.3+12 <已验证的提交>
git push origin refs/tags/v1.2.3+12
```

## 公开的下载

1. `KGMusic-<tag>-android-arm64-v8a.apk`：仅打包 ARMv8/AArch64。校验应用 ID、
   Flutter/Rust 库、第三方声明、与历史公开 APK 相同的证书，以及比最近公开正式版和预发布版 ARM64 安装包
   更高的 `versionCode`。安装过同应用的较新测试包时，仍需选择更高构建号。
2. `KGMusic-<tag>-windows-x64.zip`：便携版，先完整解压，再启动 `kgmusic.exe`。
   ZIP 内主程序和 Flutter/Rust 原生库均校验为 x64；使用系统 WinRT 音频后端，不分发
   libmpv/FFmpeg DLL。这不是正式代码签名的 MSIX，不应宣称可信发布者签名。

Windows MSIX、Linux bundle 和其他 Android ABI 仍可用本地开发文档的方式构建，但不随该
工作流发布。GitHub 自动生成同 tag 源码压缩包，不是工作流上传的二进制附件。

发布时只复用同仓库 `main` 推送、同一完整提交 SHA、24 小时内的最新成功 Checks。
该次运行的最新尝试必须包含全部三个成功 job；查询不可用、结果待定、失败或变化时，tag 会跑完整 Checks。
复用不会跳过签名、两平台构建、产物校验或公开门禁。

工作流在常规检查通过后创建或复用同 tag draft。两个构建 job 直接上传 Release assets，
不占用 Actions Artifacts。最终 job 校验 tag 指向、draft 身份、附件恰好两份、非空，
并对照两端计算的 SHA-256。部分上传或任一验证失败时 draft 保持不公开。不要在工作流
运行中手工编辑或公开 draft，也不要移动已有 tag。已经公开的同 tag Release 不可由重跑覆盖。

## Android 签名

发布只使用仓库已有四项 GitHub Actions secrets：`ANDROID_KEYSTORE_BASE64`、
`ANDROID_KEYSTORE_PASSWORD`、`ANDROID_KEY_ALIAS`、`ANDROID_KEY_PASSWORD`。
临时 keystore 只存在于签名 runner；先核对其公开证书，再用 Android SDK apksigner 对
对齐后的最终 APK 显式签名，并清理临时 keystore。缺失或证书不匹配会停止发布，不会回退到
调试密钥。不要把签名密钥或密码提交到源码、日志或 Release。

发布后检查两份下载的 SHA-256，至少用真机安装/升级 Android，并在 Windows x64 上完整
解压后启动。构建成功和通过归档校验不代表完成物理设备运行验收。
