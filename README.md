# Greasy Tool（Greasy助手）

一款用 **SwiftUI** 写的 iOS 原生工具箱 + 视频 / 音乐解析 App。

当前版本：**v1.28.0 (43)** · 最低系统：iOS 16.0 · 语言：简体中文 / English / ئۇيغۇرچە（维吾尔语 RTL + 内置 Uyfonts11 全局字体）

<p>
  <img alt="platform" src="https://img.shields.io/badge/iOS-16.0%2B-blue">
  <img alt="language" src="https://img.shields.io/badge/SwiftUI-5-orange">
  <img alt="version" src="https://img.shields.io/badge/version-1.28.0-green">
</p>

---

## 下载

未签名 IPA 在 **Releases** 页面：

- **完整功能侧载版**：`DSWatermark-unsigned.ipa`（v1.28.0，bundle id `com.dsh.nowatermark`）
- **App Store 审核版**：`GreasyTool-AppStore-unsigned.ipa`（v2.0.3，bundle id `com.greasy.tool`，仅本地工具箱）

> 都是未签名包，需要用自己的 Apple ID 签名后安装（Sideloadly / AltStore / SideStore / TrollStore / 自签证书）。

---

## 功能

### 解析与播放（侧载完整版）

- **抖音无水印视频解析**：粘贴分享文案 / 链接 → 自动提取短链 → 主接口失败自动切备用接口；保存无水印视频与封面到相册、复制文案与直链、系统分享
- **抖音直播拉流**：支持直播间链接或 19 位 room_id，递归提取 HLS / FLV / RTMP 地址，可复制或在线预览播放
- **视频号 / 汽水音乐 / 网易云音乐解析**（工具页内）：自动识别平台，显示封面、歌名、歌手、文案，支持在线播放
- **Apple Music 风格音乐播放器**：模糊封面壁纸、Apple Music 同款进度条（可拖动）、已播/总时长、上一首/暂停/下一首、封面自动加载（http 封面统一升级 https）
- **解析诊断**（主页解析失败时可查看请求地址、状态码、接口原始返回）

### 本地工具箱（22 个离线工具）

- 图片 / 视频：证件照制作、证件照换底色、图片压缩、改尺寸、格式转换、裁剪、加水印、扫描件滤镜、取色器、旋转翻转、模糊、视频压缩
- 二维码：生成、识别
- 文本 / 编码：Base64 编解码、时间戳转换、颜色格式转换、随机密码、人民币大写、字数统计、JSON 格式化、摩斯电码

侧载完整版工具箱额外含 3 个平台解析工具：视频号、汽水音乐、网易云音乐（共 25 个）。

### 其他

- **历史记录**：视频 / 直播 / 音乐 / 工具 四个分类，多选删除、点击回看详情、旧记录再次解析
- **多语言**：简体中文、English、ئۇيغۇرچە；维吾尔语下全界面 RTL 镜像并使用内置 **Uyfonts11.ttf** 全局字体（标题、导航栏、分段选项、弹窗、抽屉全部覆盖）；中英文模式下含维吾尔文字的字符串也用该字体
- **语言切换确认弹窗**：自绘卡片式弹窗（取消 / 切换），切换后整界面按新语言重新加载
- **外观**：浅色 / 深色 / 跟随系统
- **iOS 27 液态玻璃 dock**：毛玻璃胶囊 + 多层渐变高光 + 折射描边 + `matchedGeometryEffect` 液态透镜，点击时透镜带回弹滑动
- **用户协议与隐私政策**：首次启动需阅读同意（协议版本 2），版本更新会重新提示

---

## App Store 审核版（`#if APPSTORE`）

同一份代码，通过 `build.sh store` 传 `SWIFT_ACTIVE_COMPILATION_CONDITIONS=APPSTORE` 构建出符合审核要求的版本：

- 隐藏主页、视频/直播/音乐解析、赞赏作者、开发者外链、解析设置与接口线路，只保留 **本地工具箱 + 工具历史 + 设置**
- dock 只有 工具 / 记录 / 设置；语言、外观、协议保留
- 协议换成纯本地工具版（离线处理、不收集数据）
- `PrivacyInfo.xcprivacy`：不追踪、无数据收集，声明 UserDefaults（CA92.1）与 FileTimestamp（C617.1）
- 默认 ATS（无 `NSAllowsArbitraryLoads`）、无外部支付入口
- 仅 iPhone（`TARGETED_DEVICE_FAMILY = 1`），App 图标为无 alpha 的 RGB PNG
- bundle id `com.greasy.tool`，版本 2.0.3

---

## 构建

### 本地（macOS + Xcode 15/16）

```bash
chmod +x build.sh
./build.sh            # 完整功能版 → DSWatermark-unsigned.ipa
./build.sh store      # App Store 审核版 → GreasyTool-AppStore-unsigned.ipa
```

脚本执行 `xcodebuild -target DSWatermark -configuration Release -sdk iphoneos -arch arm64 CODE_SIGNING_ALLOWED=NO`，再组装 `Payload/` 打成 ipa，无需开发者账号。

### GitHub Actions（无需 Mac）

- `.github/workflows/build-ipa.yml`：push 到 main / 手动触发 → 产出 `DSWatermark-unsigned-ipa`
- `.github/workflows/build-appstore.yml`：同上 → 产出 `GreasyTool-AppStore-unsigned-ipa`

macOS runner 自带 Xcode，产物为未签名 ipa，可在 Actions 的 Artifacts 下载。

### 在 Xcode 里装真机 / 上架

打开 `DSWatermark.xcodeproj` → Target → Signing & Capabilities → 选自己的 Team（免费账号 7 天有效）→ 选设备运行。
上架 App Store：用 `APPSTORE` 编译条件 + 自己的 Distribution 证书 Archive → Distribute App → App Store Connect。

---

## 项目结构

```
DSWatermark/
├── DSWatermark.xcodeproj/         手写完整工程（gen_pbxproj.js 生成）
├── DSWatermark/
│   ├── DSWatermarkApp.swift       入口、深浅色、语言环境、字体注册
│   ├── RootView.swift             主页/工具/记录/设置 容器 + 液态玻璃 TabBar + 下载 HUD
│   ├── HomeView.swift             抖音视频解析 / 直播拉流 / 预览 / 诊断
│   ├── ResultCard.swift           结果卡片（保存 / 复制 / 分享 / 多线路）
│   ├── DouyinAPI.swift            抖音主备接口、分享文案抽链接
│   ├── LiveAPI.swift              直播拉流接口
│   ├── PlatformAPI.swift          视频号 / 汽水音乐 / 网易云 统一解析（AnyMediaAPI）
│   ├── PlatformTools.swift        三个平台解析工具页
│   ├── MusicPlayer.swift          Apple Music 风格播放器（MusicPlayerSheet / MusicProgressBar）
│   ├── ToolsTab.swift             工具列表、收藏、搜索、ToolHostView
│   ├── ToolViews.swift            各工具界面
│   ├── ToolOps.swift              图片 / 二维码 / 视频压缩等本地处理
│   ├── HistoryTab.swift           历史记录 + 详情页
│   ├── HistoryView.swift          主页解析记录
│   ├── SettingsView.swift         设置 / 关于 / 语言切换弹窗 / 协议
│   ├── LaunchView.swift           开屏 / 协议门槛 / 协议正文
│   ├── Localization.swift         中/英/维 翻译表、LanguageStore、AppFont（Uyfonts11）
│   ├── StoreConfig.swift          APPSTORE 编译宏开关
│   ├── Components.swift           GlassCard、渐变按钮、Toast、appNavigationTitle
│   ├── Theme.swift                配色、蓝色背景
│   ├── CoverImage.swift           带 Referer 的封面缓存加载 + http→https 升级
│   ├── MediaSaver.swift           下载 → 相册
│   ├── Downloader.swift           进度下载器
│   ├── Models.swift               历史记录 / 工具使用统计 / ToastCenter / DownloadHub
│   ├── TipView.swift              赞赏页 / QRImageLoader
│   ├── Info.plist                 相册权限、UIAppFonts、出口合规
│   ├── Resources/
│   │   ├── Uyfonts11.ttf          维吾尔语全局字体（537 KB）
│   │   └── PrivacyInfo.xcprivacy  隐私清单
│   └── Assets.xcassets            1024 图标（RGB 无 alpha）
├── tools/
│   ├── gen_pbxproj.js             扫描 .swift 与 Resources 重新生成工程并升级版本号
│   ├── import_font.js             把 DSH-Go/Uyfonts11.ttf 复制进 Resources
│   ├── make_icon.js               生成 1024 图标（无 alpha PNG）
│   ├── pack_kit.js                打包工程快照 zip
│   ├── dsh_iterate.js             通过 GitHub API 推送并轮询构建
│   ├── dsh_fetch_ipa.js           下载最新 CI 产物 ipa
│   └── ...
├── build.sh                       一条命令出未签名 ipa（dev / store 双模式）
└── .github/workflows/
    ├── build-ipa.yml              完整功能版 CI
    └── build-appstore.yml         App Store 审核版 CI
```

---

## 第三方接口说明

| 用途 | 地址 |
| --- | --- |
| 抖音无水印解析（主） | `https://api.qsy.ink/api/douyin` |
| 抖音无水印解析（备） | `https://pan.hlywlkjj.cn/sph/index.php?dy=<链接>` |
| 直播拉流 | `https://pan.hlywlkjj.cn/sph/index.php?live=<链接或 room_id>` |
| 视频号 / 汽水音乐 / 网易云音乐解析 | 同上一个接口（`AnyMediaAPI` 统一解析） |

解析类功能依赖第三方接口，接口字段与可用性可能随时变化；图片 / 视频 / 二维码 / 文本类工具全部在本机离线完成。

---

## 免责声明

本项目仅用于个人学习、研究与备份自己拥有权利的内容。请勿用于侵犯他人著作权、肖像权、隐私权或其他合法权益的行为，不得用于商业转售、批量抓取或任何违法用途。因使用本项目产生的全部法律责任由使用者自行承担。

## License

MIT
