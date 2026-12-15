# DSWatermark · 去水印本地实用小工具APP

SwiftUI 原生 App，输入/粘贴抖音分享链接 → 解析无水印视频与封面 → 保存相册 / 复制直链 / 系统分享。
底部两个 Tab：**主页**、**设置**。设置里有开发者、关于软件、接口密钥、自动读剪贴板、解析后自动保存、显示模式、解析记录、重置。

- 最低系统：iOS 16.0
- Bundle ID：`com.dsh.nowatermark`（要改就改这里的 `PRODUCT_BUNDLE_IDENTIFIER`）
- 视频解析（主）：`https://api.qsy.ink/api/douyin?key=<key>&url=<链接>`
- 视频解析（备）：`https://pan.hlywlkjj.cn/sph/index.php?dy=<链接>`
- 直播拉流：`https://pan.hlywlkjj.cn/sph/index.php?live=<直播间链接 或 19位 room_id>`
- 两条视频线路同一套字段：`data.title` `data.url` `data.cover` `data.video_list[]` `data.vid`；`video_list` 里混有广告图，客户端按 URL 特征过滤只留 mp4
- 密钥 `DYYY` 已实测可用；设置页「接口密钥」可换

## v1.2.0 功能

- 主页顶部切换 **视频解析 / 直播拉流**
- 粘贴整段抖音分享文案 → 自动收敛成 `https://v.douyin.com/xxxx/` 再请求
- 视频解析走主接口，失败自动切备用接口（设置里可锁定单一线路）
- 结果卡片标注本次走的线路（主接口 / 备用接口）
- 直播拉流：支持链接或 19 位 room_id，递归抓 HLS/FLV/RTMP，逐条复制或播放
- 失败时出现「诊断」按钮，可看请求地址、HTTP 状态、接口原始 JSON

## 赞赏码内置（v1.9.0）

赞赏页只读内置资源，没有任何选图入口。把两张图放进 `DSH-Go` 后执行：

```bash
node tools/import_qr.js      # 装进 Assets.xcassets 的 qr_wechat / qr_alipay imageset
node tools/dsh_iterate.js    # 推 CI 出包
```

文件名：`qr_wechat.jpg`（微信赞赏）、`qr_alipay.jpg`（支付宝），png 也认。
找不到内置资源时会回退读 App 沙盒 Documents 里的同名 jpg（老版本选过图就不会丢）。

## 目录

```
DSWatermark/
├── DSWatermark.xcodeproj/project.pbxproj   手写好的完整工程，双击即开
├── DSWatermark/
│   ├── DSWatermarkApp.swift      入口 + 深浅色
│   ├── RootView.swift            自定义玻璃 TabBar
│   ├── HomeView.swift            主页：输入 / 解析 / 记录 / 预览播放
│   ├── ResultCard.swift          结果卡片：保存视频、封面、复制、分享、多线路
│   ├── SettingsView.swift        设置页 + 关于弹窗 + 密钥弹窗
│   ├── DouyinAPI.swift           接口调用，容错解析，分享文案抽链接
│   ├── MediaSaver.swift          下载 → 相册（PHPhotoLibrary）
│   ├── CoverImage.swift          带 Referer 的封面加载与缓存
│   ├── Components.swift          玻璃卡片、渐变按钮、Toast、分享面板
│   ├── Theme.swift               配色与背景光晕
│   ├── Models.swift              模型 / 历史记录 / ToastCenter
│   ├── Info.plist                相册权限、ATS、QQ 唤起白名单
│   └── Assets.xcassets           1024 图标（脚本生成）、强调色
├── tools/make_icon.js            重新生成图标
├── tools/gen_pbxproj.js          重新生成工程文件（加了 .swift 就跑一次）
├── project.yml                   XcodeGen 写法（可选）
├── build.sh                      一条命令出未签名 IPA
└── .github/workflows/build-ipa.yml  push 即出 IPA 的 CI
```

## 出 IPA 的三条路

### A. 有 Mac（最快）

```bash
cd DSWatermark
chmod +x build.sh
./build.sh
# 产物：DSWatermark-unsigned.ipa
```

脚本做了：`xcodebuild -target DSWatermark -configuration Release -sdk iphoneos -arch arm64 CODE_SIGNING_ALLOWED=NO` → 组装 `Payload/` → zip 成 ipa。

### B. 没有 Mac：GitHub Actions 免费出包

1. 把 `DSWatermark` 整个目录推到一个 GitHub 仓库（`.github/workflows/build-ipa.yml` 已在里面）
2. Actions 里跑 `build-ipa`，或用 `workflow_dispatch` 手动触发
3. 跑完在 Artifacts 下载 `DSWatermark-unsigned-ipa` → 里面就是 `DSWatermark-unsigned.ipa`

macOS runner 自带 Xcode，不需要账号、不需要证书，产物是未签名的。

### C. 有 Apple 开发者账号 / 想在 Xcode 里跑真机

打开 `DSWatermark.xcodeproj` → Target → Signing & Capabilities → 勾 Automatically manage signing、选自己的 Team（免费账号也行，7 天有效）→ 选设备 Run。
免费账号想长期用，用下面的侧载工具重签即可。

## 安装未签名 IPA

| 方式 | 说明 |
| --- | --- |
| Sideloadly（Win/Mac） | 拖入 ipa，填 Apple ID，签完直接装，免费账号 7 天 |
| AltStore / SideStore | 手机端自签，7 天自动续签 |
| TrollStore | iOS 14.0–17.0 特定版本，装上即永久签名 |
| 企业签名 / 自签工具 | 用你自己的 p12 + mobileprovision：`codesign -f -s "证书名" --entitlements ent.plist Payload/DSWatermark.app` |

## 免费账号注意事项

- 免费签名 7 天过期，重签一次即可，App 内数据（历史记录）会保留
- 相册写入权限首次保存时会弹窗，拒绝过就到「设置 → 去水印 → 照片」里打开

## 改东西的入口

- 换接口 / 增加平台：`DouyinAPI.swift` 里 `parse(text:key:base:)`
- 调 UI 配色：`Theme.swift` 的 `accent` / `accent2`
- 加新的设置项：`SettingsView.swift` 里 `section { ... }` 加一条 `row(...)` 或 `toggleRow(...)`
- 加了新的 `.swift` 文件后跑 `node tools/gen_pbxproj.js` 重新生成工程

## 网页版

`../web/index.html`：同一套接口的纯前端版本，Safari 打开 → 分享 → 添加到主屏幕，等于一个不用签名的 App。适合先验证接口，或在没装 App 的设备上用。
