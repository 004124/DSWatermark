import SwiftUI
import UIKit
import CoreText
import ObjectiveC

enum AppLanguage: String, CaseIterable, Identifiable {
    case zh
    case en
    case ug

    var id: String { rawValue }

    /// 语言名称用各自的语言显示，不随界面语言变化
    var nativeTitle: String {
        switch self {
        case .zh: return "简体中文"
        case .en: return "English"
        case .ug: return "ئۇيغۇرچە"
        }
    }

    var layoutDirection: LayoutDirection {
        self == .ug ? .rightToLeft : .leftToRight
    }
}

enum LanguageStore {
    static let key = "appLang"

    static var code: String {
        UserDefaults.standard.string(forKey: key) ?? "zh"
    }

    static var current: AppLanguage {
        AppLanguage(rawValue: code) ?? .zh
    }

    static func set(_ lang: AppLanguage) {
        UserDefaults.standard.set(lang.rawValue, forKey: key)
    }

    static var isUyghur: Bool { current == .ug }
}

/// 界面文案查表：以中文为键，缺省回退中文
func L(_ zh: String) -> String {
    switch LanguageStore.current {
    case .zh:
        return zh
    case .en:
        return enTable[zh] ?? zh
    case .ug:
        return ugTable[zh] ?? enTable[zh] ?? zh
    }
}

private let enTable: [String: String] = [
  "主页": "Home",
  "工具": "Tools",
  "记录": "History",
  "设置": "Settings",
  "视频解析": "Video",
  "直播拉流": "Live",
  "开始解析": "Parse",
  "解析中…": "Parsing…",
  "复制直链": "Copy link",
  "保存视频": "Save video",
  "保存封面": "Save cover",
  "复制文案": "Copy caption",
  "分享": "Share",
  "粘贴": "Paste",
  "清空": "Clear",
  "关闭": "Close",
  "取消": "Cancel",
  "保存": "Save",
  "知道了": "Got it",
  "完成": "Done",
  "编辑": "Edit",
  "全选": "Select all",
  "取消全选": "Deselect all",
  "删除": "Delete",
  "播放": "Play",
  "复制": "Copy",
  "复制结果": "Copy result",
  "复制全部": "Copy all",
  "复制链接": "Copy link",
  "复制封面链": "Cover link",
  "复制图片链接": "Copy image links",
  "保存首图": "Save first image",
  "最近解析": "Recent",
  "视频链接": "Video link",
  "这次没解析出来": "Parse failed",
  "诊断": "Diagnose",
  "无水印视频 · 直播拉流 · 一条链接搞定": "No-watermark video · Live stream · One link",
  "直播拉流地址有时效，提取后请尽快播放或下载": "Stream links expire — play or download soon",
  "当前支持抖音 · 视频解析主备双线路": "Douyin only · primary + backup routes",
  "直播支持 HLS / FLV / RTMP": "Live supports HLS / FLV / RTMP",
  "已复制到剪贴板": "Copied to clipboard",
  "剪贴板是空的": "Clipboard is empty",
  "剪贴板里没有找到链接": "No link in clipboard",
  "已粘贴": "Pasted",
  "已粘贴链接": "Link pasted",
  "先粘贴一条抖音分享链接": "Paste a Douyin link first",
  "已识别视频链接": "Video link detected",
  "解析诊断": "Diagnostics",
  "请求地址": "Request URL",
  "HTTP 状态": "HTTP status",
  "备注": "Note",
  "接口原始返回": "Raw response",
  "预览": "Preview",
  "音频预览": "Audio preview",
  "正在播放": "Now Playing",
  "返回": "Back",
  "收起其他线路": "Show less",
  "查看全部": "View all",
  "长按某条线路可复制解析直链": "Long-press a route to copy its link",
  "解析设置": "Parse",
  "自动读取剪贴板": "Auto-read clipboard",
  "进主页自动填入抖音链接": "Fill Douyin link when opening Home",
  "解析后自动保存": "Auto-save after parse",
  "自动把无水印视频存进相册": "Save no-watermark video to album automatically",
  "解析线路": "Parse route",
  "优先接口": "Preferred API",
  "自动 = 主接口失败后切备用": "Auto = fall back to backup",
  "自动": "Auto",
  "主接口": "Primary",
  "备用接口": "Backup",
  "直播接口": "Live API",
  "备用接口地址已复制": "Backup API copied",
  "直播接口地址已复制": "Live API copied",
  "外观": "Appearance",
  "显示模式": "Theme",
  "浅色": "Light",
  "深色": "Dark",
  "跟随系统": "System",
  "语言": "Language",
  "通用": "General",
  "解析记录": "History",
  "重置所有设置": "Reset settings",
  "已恢复默认设置": "Settings reset",
  "关于": "About",
  "关于软件": "About app",
  "开发者": "Developer",
  "为爱发电": "Support us",
  "赞赏作者": "Tip the developer",
  "赞赏请个咖啡": "Buy me a coffee",
  "赞赏 Greasy Tool": "Support Greasy Tool",
  "如果这个 App 对你有用，欢迎扫码支持": "If this app helps you, please support it",
  "为爱发电 · 你的支持是更新的动力": "Made with love · Your support keeps updates coming",
  "用户协议与隐私政策": "Terms & Privacy",
  "用户协议与隐私": "Terms & Privacy",
  "微信赞赏": "WeChat tip",
  "支付宝": "Alipay",
  "软件说明": "About this app",
  "历史记录": "History",
  "视频": "Video",
  "直播": "Live",
  "音乐": "Music",
  "可预览": "Preview",
  "直播记录": "Live record",
  "音乐记录": "Music record",
  "记录详情": "Details",
  "播放直链": "Direct link",
  "重新解析这首歌": "Re-parse this song",
  "重新解析这条记录": "Re-parse this record",
  "重新提取拉流地址": "Re-extract stream",
  "重新提取": "Re-extract",
  "直播拉流地址已复制": "Stream link copied",
  "拉流地址": "Stream URL",
  "这条记录没有可下载的视频": "No downloadable video in this record",
  "已拿到直链，可播放或保存": "Direct link ready — play or save",
  "长按图片可保存或转发": "Long-press image to save or share",
  "最近使用": "Recently used",
  "常用工具": "Favorites",
  "全部工具": "All tools",
  "常用": "Frequent",
  "工具箱": "Toolbox",
  "点开即用": "Tap to use",
  "本地实用工具": "local tools",
  "找到": "Found",
  "个工具": "tools",
  "没有找到": "No results for",
  "相关的工具": "matching tools",
  "试试搜索 压缩、证件照、二维码、翻译、时间戳": "Try: compress, ID photo, QR, timestamp",
  "搜索工具，如 压缩 / 二维码 / 音乐": "Search tools, e.g. compress / QR / music",
  "所有工具都在本机离线处理，不会上传你的图片": "All tools run offline on your device",
  "还没有使用过工具": "No tools used yet",
  "去「工具」里随便用几个，这里会记下来": "Open Tools and try a few",
  "还没有任何记录": "No records yet",
  "还没有视频解析记录": "No video records",
  "还没有直播拉流记录": "No live records",
  "还没有音乐解析记录": "No music records",
  "回主页解析一条视频": "Parse a video on Home",
  "到主页切到「直播拉流」提取一次": "Switch to Live on Home",
  "工具里用网易云 / 汽水音乐解析一首歌": "Parse a song in NetEase / Qishui tools",
  "解析过的视频、直播和音乐会出现在这里": "Parsed videos, lives and music appear here",
  "点一下看详情": "tap for details",
  "张图": " images",
  "条线路": " routes",
  "条流": " streams",
  "条音源": " sources",
  "保存失败": "Save failed",
  "已保存到相册": "Saved to album",
  "正在保存视频": "Saving video",
  "视频已保存到相册": "Video saved to album",
  "封面已保存到相册": "Cover saved to album",
  "写入相册…": "Writing to album…",
  "直链已复制": "Link copied",
  "色值已复制": "Color copied",
  "结果已复制": "Result copied",
  "时间戳已复制": "Timestamp copied",
  "赞赏码已存入相册": "Tip QR saved to album",
  "微信赞赏码已存入相册": "WeChat tip QR saved",
  "支付宝赞赏码已存入相册": "Alipay tip QR saved",
  "赞赏码会保存到相册，用微信或支付宝扫一扫即可": "Saved to album — scan with WeChat or Alipay",
  "解析失败": "Parse failed",
  "解析成功": "Parsed",
  "网络错误": "Network error",
  "加载失败": "Load failed",
  "重试": "Retry",
  "选择图片": "Pick image",
  "选择视频": "Pick video",
  "从相册选图": "Pick from album",
  "打开链接": "Open link",
  "复制内容": "Copy text",
  "当前时间": "Current time",
  "时间戳转换": "Timestamp",
  "颜色转换": "Color convert",
  "随机密码": "Password",
  "人民币大写": "RMB uppercase",
  "字数统计": "Word count",
  "JSON 格式化": "JSON format",
  "摩斯电码": "Morse",
  "证件照制作": "ID photo",
  "证件照换底色": "ID background",
  "图片压缩": "Compress",
  "图片改尺寸": "Resize",
  "格式转换": "Convert",
  "图片裁剪": "Crop",
  "图片加水印": "Watermark",
  "扫描件滤镜": "Scan filter",
  "二维码生成": "QR generate",
  "二维码识别": "QR scan",
  "图片取色": "Color pick",
  "视频压缩": "Compress video",
  "旋转翻转": "Rotate / flip",
  "图片模糊": "Blur",
  "Base64 编解码": "Base64",
  "视频号解析": "Channels",
  "汽水音乐解析": "Qishui music",
  "网易云音乐解析": "NetEase music",
  "视频号": "Channels",
  "汽水": "Qishui",
  "网易云": "NetEase",
  "粘贴抖音分享文案会自动识别链接，解析无水印视频与封面，支持保存相册、复制直链、系统分享；另支持直播间拉流地址提取（HLS / FLV / RTMP）。": "Paste a Douyin share text to auto-detect the link, parse no-watermark video and cover; also extracts live stream URLs (HLS / FLV / RTMP).",
  "视频解析走主接口 + 备用接口双线路，解析服务由第三方提供。": "Video parsing uses primary + backup routes; parsing is provided by third parties.",
  "清空文本": "Clear text",
  "格式化": "Format",
  "压缩": "Compact",
  "转化": "Convert",
  "确定": "OK",
  "成功": "Success",
  "提示": "Notice"
]

private let ugTable: [String: String] = [
  "主页": "باش بەت",
  "工具": "قوراللار",
  "记录": "خاتىرە",
  "设置": "تەڭشەك",
  "视频解析": "ۋىدىئو ئانالىزى",
  "直播拉流": "بىۋاسىتە تارتىش",
  "开始解析": "ئانالىزنى باشلاش",
  "解析中…": "ئانالىز قىلىنىۋاتىدۇ…",
  "复制直链": "بىۋاسىتە ئۇلانمىنى كۆچۈرۈش",
  "保存视频": "ۋىدىئونى ساقلاش",
  "保存封面": "مۇقاۋىنى ساقلاش",
  "复制文案": "تېكىستنى كۆچۈرۈش",
  "分享": "ھەمبەھىرلەش",
  "粘贴": "چاپلاش",
  "清空": "تازىلاش",
  "关闭": "تاقاش",
  "取消": "بىكار قىلىش",
  "保存": "ساقلاش",
  "知道了": "بىلدىم",
  "完成": "تامام",
  "编辑": "تەھرىرلەش",
  "全选": "ھەممىنى تاللاش",
  "取消全选": "تاللاشنى بىكار قىلىش",
  "删除": "ئۆچۈرۈش",
  "播放": "قويۇش",
  "复制": "كۆچۈرۈش",
  "复制结果": "نەتىجىنى كۆچۈرۈش",
  "复制全部": "ھەممىنى كۆچۈرۈش",
  "复制链接": "ئۇلانمىنى كۆچۈرۈش",
  "复制封面链": "مۇقاۋا ئۇلانمىسى",
  "复制图片链接": "رەسىم ئۇلانمىلىرى",
  "保存首图": "بىرىنچى رەسىمنى ساقلاش",
  "最近解析": "يېقىنقى ئانالىزلار",
  "视频链接": "ۋىدىئو ئۇلانمىسى",
  "这次没解析出来": "بۇ قېتىم ئانالىز ئېلىپ بېرىلمىدى",
  "诊断": "دىئاگنوز",
  "无水印视频 · 直播拉流 · 一条链接搞定": "سۇ تامغىسىز ۋىدىئو · بىۋاسىتە تارتىش · بىر ئۇلانما",
  "直播拉流地址有时效，提取后请尽快播放或下载": "بىۋاسىتە تارتىش ئادرېسى ۋاقىتلىق — دەرھال قويۇڭ ياكى چۈشۈرۈڭ",
  "当前支持抖音 · 视频解析主备双线路": "ھازىر دوۋيىن · ئاساسىي ۋە زاپاس يول",
  "直播支持 HLS / FLV / RTMP": "بىۋاسىتە ئېقىم HLS / FLV / RTMP",
  "已复制到剪贴板": "چاپلاش تاختىسىغا كۆچۈرۈلدى",
  "剪贴板是空的": "چاپلاش تاختىسى قۇرۇق",
  "剪贴板里没有找到链接": "چاپلاش تاختىسىدىن ئۇلانما تېپىلمىدى",
  "已粘贴": "چاپلاندى",
  "已粘贴链接": "ئۇلانما چاپلاندى",
  "先粘贴一条抖音分享链接": "ئالدى بىلەن دوۋيىن ئۇلانمىسىنى چاپلاڭ",
  "已识别视频链接": "ۋىدىئو ئۇلانمىسى تونۇلدى",
  "解析诊断": "دىئاگنوز",
  "请求地址": "تەلەپ ئادرېسى",
  "HTTP 状态": "HTTP ھالىتى",
  "备注": "ئىزاھات",
  "接口原始返回": "ئەسلى جاۋاب",
  "预览": "ئالدىن كۆرۈش",
  "音频预览": "ئاۋاز ئالدىن كۆرۈش",
  "正在播放": "قويۇلۇۋاتىدۇ",
  "返回": "قايتىش",
  "收起其他线路": "يوللارنى يىغىش",
  "查看全部": "ھەممىسىنى كۆرۈش",
  "长按某条线路可复制解析直链": "بىر يولنى ئۇزۇن بېسىپ ئۇلانمىنى كۆچۈرۈڭ",
  "解析设置": "ئانالىز تەڭشىكى",
  "自动读取剪贴板": "چاپلاش تاختىسىنى ئاپتوماتىك ئوقۇش",
  "进主页自动填入抖音链接": "باش بەتكە كىرگەندە دوۋيىن ئۇلانمىسىنى تولدۇرۇش",
  "解析后自动保存": "ئانالىزدىن كېيىن ئاپتوماتىك ساقلاش",
  "自动把无水印视频存进相册": "سۇ تامغىسىز ۋىدىئونى ئاپتوماتىك ئالبومغا ساقلاش",
  "解析线路": "ئانالىز يولى",
  "优先接口": "ئالدىنقى ئۇتۇق ئۈستىلى",
  "自动 = 主接口失败后切备用": "ئاپتوماتىك = ئاساسىي مەغلۇپ بولسا زاپاسقا ئۆتۈش",
  "自动": "ئاپتوماتىك",
  "主接口": "ئاساسىي",
  "备用接口": "زاپاس",
  "直播接口": "بىۋاسىتە ئېقىم ئۈستىلى",
  "备用接口地址已复制": "زاپاس ئۈستىل ئادرېسى كۆچۈرۈلدى",
  "直播接口地址已复制": "بىۋاسىتە ئېقىم ئادرېسى كۆچۈرۈلدى",
  "外观": "كۆرۈنۈش",
  "显示模式": "كۆرسىتىش ئۇسۇلى",
  "浅色": "يورۇق",
  "深色": "قاراڭغۇ",
  "跟随系统": "سىستېمىغا ئەگىشىش",
  "语言": "تىل",
  "通用": "ئومۇمىي",
  "解析记录": "ئانالىز خاتىرىسى",
  "重置所有设置": "بارلىق تەڭشەكلەرنى ئەسلىگە قايتۇرۇش",
  "已恢复默认设置": "ئەسلى تەڭشەككە قايتۇرۇلدى",
  "关于": "ھەققىدە",
  "关于软件": "ئەپ ھەققىدە",
  "开发者": "ئاچقۇچى",
  "为爱发电": "قوللاش",
  "赞赏作者": "ئاپتورنى قوللاش",
  "赞赏请个咖啡": "بىر چەينەك قەھۋە ئىچىڭ",
  "赞赏 Greasy Tool": "Greasy Tool نى قوللاڭ",
  "如果这个 App 对你有用，欢迎扫码支持": "ئەگەر بۇ ئەپ سىزگە ياردەم بەرسە، قوللىشىڭىزنى قارشى ئالىمىز",
  "为爱发电 · 你的支持是更新的动力": "مۇھەببەت بىلەن · قوللىشىڭىز يېڭىلىنىشنىڭ ھەرىكەت كۈچى",
  "用户协议与隐私政策": "ئىشلەتكۈچى كېلىشىمى ۋە مەخپىيەتلىك",
  "用户协议与隐私": "ئىشلەتكۈچى كېلىشىمى ۋە مەخپىيەتلىك",
  "微信赞赏": "ئۈيشىن قوللاش",
  "支付宝": "ئەلىپاي",
  "软件说明": "ئەپ چۈشەندۈرۈشى",
  "历史记录": "خاتىرە",
  "视频": "ۋىدىئو",
  "直播": "بىۋاسىتە",
  "音乐": "مۇزىكا",
  "可预览": "ئالدىن كۆرۈش",
  "直播记录": "بىۋاسىتە خاتىرە",
  "音乐记录": "مۇزىكا خاتىرىسى",
  "记录详情": "تەپسىلات",
  "播放直链": "بىۋاسىتە ئۇلانما",
  "重新解析这首歌": "بۇ ناخشىنى قايتا ئانالىز قىلىش",
  "重新解析这条记录": "بۇ خاتىرىنى قايتا ئانالىز قىلىش",
  "重新提取拉流地址": "ئېقىم ئادرېسىنى قايتا ئېلىش",
  "重新提取": "قايتا ئېلىش",
  "直播拉流地址已复制": "ئېقىم ئادرېسى كۆچۈرۈلدى",
  "拉流地址": "ئېقىم ئادرېسى",
  "这条记录没有可下载的视频": "بۇ خاتىرىدە چۈشۈرۈشلىك ۋىدىئو يوق",
  "已拿到直链，可播放或保存": "بىۋاسىتە ئۇلانما تەييار — قويۇڭ ياكى ساقلاڭ",
  "长按图片可保存或转发": "رەسىمنى ئۇزۇن بېسىپ ساقلاڭ ياكى ھەمبەھىرلەڭ",
  "最近使用": "يېقىندا ئىشلىتىلگەن",
  "常用工具": "كۆپ ئىشلىتىلىدىغان قوراللار",
  "全部工具": "بارلىق قوراللار",
  "常用": "كۆپ ئىشلىتىلىدىغان",
  "工具箱": "قورال ساندۇقى",
  "点开即用": "بېسىپ ئىشلىتىڭ",
  "本地实用工具": "يەرلىك قوراللار",
  "找到": "تېپىلدى",
  "个工具": "قورال",
  "没有找到": "تېپىلمىدى",
  "相关的工具": "ماس كېلىدىغان قوراللار",
  "试试搜索 压缩、证件照、二维码、翻译、时间戳": "سىناپ بېقىڭ: پىرىسلاش، كىنىشكا رەسىم، ئىككىلىك كود، ۋاقىت بەلگىسى",
  "搜索工具，如 压缩 / 二维码 / 音乐": "قورال ئىزدەش، مەسىلەن پىرىسلاش / كود / مۇزىكا",
  "所有工具都在本机离线处理，不会上传你的图片": "بارلىق قوراللار يەرلىكتە ئىشلىنىدۇ، رەسىملىرىڭىز يۈكلىنىلمەيدۇ",
  "还没有使用过工具": "تېخى قورال ئىشلەتمىدىڭىز",
  "去「工具」里随便用几个，这里会记下来": "قورال بېتىدىن بىر قانچىسىنى ئىشلىتىڭ، بۇ يەرگە خاتىرىلىنىدۇ",
  "还没有任何记录": "تېخى خاتىرە يوق",
  "还没有视频解析记录": "تېخى ۋىدىئو خاتىرىسى يوق",
  "还没有直播拉流记录": "تېخى بىۋاسىتە خاتىرە يوق",
  "还没有音乐解析记录": "تېخى مۇزىكا خاتىرىسى يوق",
  "回主页解析一条视频": "باش بەتتە ۋىدىئو ئانالىز قىلىڭ",
  "到主页切到「直播拉流」提取一次": "باش بەتتە «بىۋاسىتە تارتىش» نى تاللاڭ",
  "工具里用网易云 / 汽水音乐解析一首歌": "قورالدا NetEase / Qishui ئارقىلىق ناخشا ئانالىز قىلىڭ",
  "解析过的视频、直播和音乐会出现在这里": "ئانالىزلانغان ۋىدىئو، بىۋاسىتە ۋە مۇزىكا بۇ يەردە كۆرىنىدۇ",
  "点一下看详情": "تەپسىلات ئۈچۈن بېسىڭ",
  "保存失败": "ساقلاش مەغلۇپ بولدى",
  "已保存到相册": "ئالبومغا ساقلاندى",
  "正在保存视频": "ۋىدىئو ساقلىنىۋاتىدۇ",
  "视频已保存到相册": "ۋىدىئو ئالبومغا ساقلاندى",
  "封面已保存到相册": "مۇقاۋا ئالبومغا ساقلاندى",
  "写入相册…": "ئالبومغا يېزىلىۋاتىدۇ…",
  "直链已复制": "ئۇلانما كۆچۈرۈلدى",
  "色值已复制": "رەڭ قىممىتى كۆچۈرۈلدى",
  "结果已复制": "نەتىجە كۆچۈرۈلدى",
  "时间戳已复制": "ۋاقىت بەلگىسى كۆچۈرۈلدى",
  "赞赏码已存入相册": "قوللاش كودى ئالبومغا ساقلاندى",
  "微信赞赏码已存入相册": "ئۈيشىن قوللاش كودى ساقلاندى",
  "支付宝赞赏码已存入相册": "ئەلىپاي قوللاش كودى ساقلاندى",
  "赞赏码会保存到相册，用微信或支付宝扫一扫即可": "ئالبومغا ساقلىنىدۇ — ئۈيشىن ياكى ئەلىپاي بىلەن سىكاننېر قىلىڭ",
  "解析失败": "ئانالىز مەغلۇپ بولدى",
  "解析成功": "ئانالىز بولدى",
  "网络错误": "تور خاتالىقى",
  "加载失败": "يۈكلەش مەغلۇپ بولدى",
  "重试": "قايتا سىناش",
  "选择图片": "رەسىم تاللاش",
  "选择视频": "ۋىدىئو تاللاش",
  "从相册选图": "ئالبومدىن تاللاش",
  "打开链接": "ئۇلانمىنى ئېچىش",
  "复制内容": "مەزمۇننى كۆچۈرۈش",
  "当前时间": "ھازىرقى ۋاقىت",
  "时间戳转换": "ۋاقىت بەلگىسى ئالماشتۇرۇش",
  "颜色转换": "رەڭ ئالماشتۇرۇش",
  "随机密码": "تاسادىپىي پارول",
  "人民币大写": "خەنجىنۆ بىلەن چوڭ يېزىش",
  "字数统计": "خەت ساناش",
  "JSON 格式化": "JSON فارماتلاش",
  "摩斯电码": "مورس كودى",
  "证件照制作": "كىنىشكا رەسىم ياساش",
  "证件照换底色": "كىنىشكا رەسىم تەگلىكى",
  "图片压缩": "رەسىم پىرىسلاش",
  "图片改尺寸": "رەسىم چوڭلۇقى",
  "格式转换": "فورمات ئالماشتۇرۇش",
  "图片裁剪": "رەسىم كېسىش",
  "图片加水印": "سۇ تامغا قوشۇش",
  "扫描件滤镜": "سىكاننېر سۈزگۈچ",
  "二维码生成": "ئىككىلىك كود ياساش",
  "二维码识别": "ئىككىلىك كود ئوقۇش",
  "图片取色": "رەڭ ئېلىش",
  "视频压缩": "ۋىدىئو پىرىسلاش",
  "旋转翻转": "ئايلاندۇرۇش / تەتۈر",
  "图片模糊": "رەسىم چىملىتىش",
  "Base64 编解码": "Base64 كودلاش",
  "视频号解析": "وىدىئو نومۇرى ئانالىزى",
  "汽水音乐解析": "Qishui مۇزىكىسى",
  "网易云音乐解析": "NetEase مۇزىكىسى",
  "视频号": "ۋىدىئو نومۇرى",
  "汽水": "Qishui",
  "网易云": "NetEase",
  "粘贴抖音分享文案会自动识别链接，解析无水印视频与封面，支持保存相册、复制直链、系统分享；另支持直播间拉流地址提取（HLS / FLV / RTMP）。": "دوۋيىن ھەمبەھىر تېكىستىنى چاپلاپ ئۇلانمىنى ئاپتوماتىك تونۇ، سۇ تامغىسىز ۋىدىئو ۋە مۇقاۋىنى ئانالىز قىل؛ بىۋاسىتە ئېقىم ئادرېسلىرىنىمۇ ئالىدۇ.",
  "视频解析走主接口 + 备用接口双线路，解析服务由第三方提供。": "ۋىدىئو ئانالىزى ئاساسىي ۋە زاپاس يول ئارقىلىق، مۇلازىمەت ئۈچىنچى تەرەپتىن.",
  "清空文本": "تېكىستنى تازىلاش",
  "格式化": "فارماتلاش",
  "压缩": "پىرىسلاش",
  "转化": "ئالماشتۇرۇش",
  "确定": "بولىدۇ",
  "成功": "مۇۋەپپەقىيەتلىك",
  "提示": "ئەسكەرتىش"
]

/// 全局字体：维吾尔语使用内置 Uyfonts11.ttf，其余使用系统字体
enum AppFont {
    /// 直接从字体文件创建的 CGFont。
    /// 注意：该字体内部 PostScript 名是 SFProDisplay-Semibold（基于 SF Pro Display 加了维吾尔语字形），
    /// 用 UIFont(name:) 容易被系统同名字体顶掉，所以这里走 CGFont -> CTFont 桥接。
    private static var cgFont: CGFont?

    static func registerFonts() {
        guard let url = Bundle.main.url(forResource: "Uyfonts11", withExtension: "ttf") else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        if let provider = CGDataProvider(url: url as CFURL), let font = CGFont(provider) {
            cgFont = font
        }
    }

    private static func customUIFont(size: CGFloat) -> UIFont? {
        guard let cgFont else { return nil }
        let ctFont = CTFontCreateWithGraphicsFont(cgFont, size, nil, nil)
        let uiFont: UIFont = unsafeBitCast(ctFont, to: UIFont.self)
        return uiFont
    }

    /// 文本里是否含阿拉伯/维吾尔字母（Uyfonts11 只覆盖拉丁 + 维吾尔字形）
    static func containsArabicScript(_ text: String) -> Bool {
        for scalar in text.unicodeScalars {
            let v = scalar.value
            if (0x0600...0x06FF).contains(v) || (0x0750...0x077F).contains(v)
                || (0x08A0...0x08FF).contains(v) || (0xFB50...0xFDFF).contains(v)
                || (0xFE70...0xFEFF).contains(v) {
                return true
            }
        }
        return false
    }

    /// 按字符串决定字体：维吾尔语模式全部用，中文/英文模式下含维吾尔文字的字符串也用
    static func text(_ string: String, size: CGFloat, weight: Font.Weight = .regular, design: Font.Design = .default) -> Font {
        if LanguageStore.isUyghur || containsArabicScript(string) {
            if let uiFont = customUIFont(size: size) { return Font(uiFont) }
        }
        return .system(size: size, weight: weight, design: design)
    }

    static func s(size: CGFloat, weight: Font.Weight = .regular, design: Font.Design = .default) -> Font {
        if LanguageStore.isUyghur, let uiFont = customUIFont(size: size) {
            return Font(uiFont)
        }
        return .system(size: size, weight: weight, design: design)
    }
}
