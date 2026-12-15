import Foundation

#if APPSTORE
/// App Store 审核版：隐藏解析 / 下载 / 赞赏 / 外链跳转等不合规功能，只保留本地工具箱
let isAppStoreBuild = true
#else
let isAppStoreBuild = false
#endif
