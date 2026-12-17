import Foundation

/// Chinese display names for the settings interface.
///
/// The raw English gesture and action identifiers are also the persistent
/// preference format. Never write these translated strings back to the
/// preferences file: translate only at the presentation boundary.
enum L10n {
    static let allApplications = "所有应用程序"
    static let otherApplication = "其他应用"

    static func application(_ raw: String) -> String {
        raw == allApplicationsName ? allApplications : raw
    }

    static func gesture(_ raw: String) -> String {
        gestureNames[raw] ?? raw
    }

    static func action(_ raw: String) -> String {
        if raw == "-" { return "不执行操作" }
        return actionNames[raw] ?? raw
    }

    private static let gestureNames: [String: String] = [
        // Trackpad
        "One-Fix Left-Tap": "单指固定·左侧轻点",
        "One-Fix Right-Tap": "单指固定·右侧轻点",
        "One-Fix One-Slide": "单指固定·单指滑动",
        "One-Fix Two-Slide-Up": "单指固定·双指上滑",
        "One-Fix Two-Slide-Down": "单指固定·双指下滑",
        "One-Fix-Press Two-Slide-Up": "单指按住·双指上滑",
        "One-Fix-Press Two-Slide-Down": "单指按住·双指下滑",
        "Two-Fix Index-Double-Tap": "双指固定·食指双击",
        "Two-Fix Middle-Double-Tap": "双指固定·中指双击",
        "Two-Fix Ring-Double-Tap": "双指固定·无名指双击",
        "Two-Fix One-Slide-Up": "双指固定·单指上滑",
        "Two-Fix One-Slide-Down": "双指固定·单指下滑",
        "Two-Fix One-Slide-Left": "双指固定·单指左滑",
        "Two-Fix One-Slide-Right": "双指固定·单指右滑",
        "Three-Finger Tap": "三指轻点",
        "Three-Finger Click": "三指按压",
        "Three-Finger Pinch-In": "三指捏合",
        "Three-Finger Pinch-Out": "三指张开",
        "Three-Swipe-Up": "三指上滑",
        "Three-Swipe-Down": "三指下滑",
        "Three-Swipe-Left": "三指左滑",
        "Three-Swipe-Right": "三指右滑",
        "Four-Finger Tap": "四指轻点",
        "Four-Finger Click": "四指按压",
        "Four-Swipe-Up": "四指上滑",
        "Four-Swipe-Down": "四指下滑",
        "Four-Swipe-Left": "四指左滑",
        "Four-Swipe-Right": "四指右滑",
        "Pinky-To-Index": "小指依次点至食指",
        "Index-To-Pinky": "食指依次点至小指",
        "Left-Side Scroll": "左侧边缘滚动",
        "Right-Side Scroll": "右侧边缘滚动",
        "Left-Side Volume Scrub": "左侧音量滑动",
        "Right-Side Volume Scrub": "右侧音量滑动",
        "All Unassigned Gestures": "所有未分配手势",

        // Magic Mouse
        "Middle-Fix Index-Near-Tap": "中指固定·食指近端点按",
        "Middle-Fix Index-Far-Tap": "中指固定·食指远端点按",
        "Index-Fix Middle-Near-Tap": "食指固定·中指近端点按",
        "Index-Fix Middle-Far-Tap": "食指固定·中指远端点按",
        "Middle-Fix Index-Slide-Out": "中指固定·食指滑出",
        "Middle-Fix Index-Slide-In": "中指固定·食指滑入",
        "Index-Fix Middle-Slide-Out": "食指固定·中指滑出",
        "Index-Fix Middle-Slide-In": "食指固定·中指滑入",
        "V-Shape": "V 形手势",
        "Middle Click": "中键点击",
        "Thumb": "拇指滑动",

        // Drawing
        "Up": "向上",
        "Down": "向下",
        "Left": "向左",
        "Right": "向右",
        "Left-Right": "先左后右",
        "Right-Left": "先右后左",
        "Up-Left": "先上后左",
        "Up-Right": "先上后右",
        "Left-Up": "先左后上",
        "Right-Up": "先右后上",
        "/ Up": "斜线向上",
        "/ Down": "斜线向下",
        "\\ Up": "反斜线向上",
        "\\ Down": "反斜线向下",
    ]

    private static let actionNames: [String: String] = [
        "Copy": "复制",
        "Paste": "粘贴",
        "New": "新建",
        "Open": "打开",
        "Save": "保存",
        "New Tab": "新建标签页",
        "Close / Close Tab": "关闭 / 关闭标签页",
        "Quit": "退出",
        "Hide": "隐藏",
        "Minimize": "最小化",
        "Zoom": "缩放",
        "Maximize": "最大化",
        "Un-Maximize": "取消最大化",
        "Maximize Left": "最大化到左侧",
        "Maximize Right": "最大化到右侧",
        "Refresh": "刷新",
        "Next Tab": "下一个标签页",
        "Previous Tab": "上一个标签页",
        "Open Recently Closed Tab": "重新打开最近关闭的标签页",
        "Full Screen": "进入全屏",
        "Launch Finder": "打开访达",
        "Launch Browser": "打开浏览器",
        "Show Desktop": "显示桌面",
        "Mission Control": "调度中心",
        "Application Windows": "应用窗口",
        "Application Switcher": "应用切换器",
        "Previous Window": "上一个窗口",
        "Launchpad": "启动台",
        "Scroll to Top": "滚动到顶部",
        "Scroll to Bottom": "滚动到底部",
        "Play / Pause": "播放 / 暂停",
        "Next": "下一个",
        "Previous": "上一个",
        "Volume Up": "增大音量",
        "Volume Down": "减小音量",
        "Brightness Up": "提高亮度",
        "Brightness Down": "降低亮度",
        "Left Click": "左键点击",
        "Right Click": "右键点击",
        "Middle Click": "中键点击",
        "Open Link in New Tab": "在新标签页打开链接",
        "Select Tab Above Cursor": "选择光标上方的标签页",
        "Move / Resize": "移动 / 调整大小",
        "Auto Scroll": "自动滚动",
        "Volume Scrub": "滑动调节音量",
        "Quick Tab Switching": "快速切换标签页",
        "Open File": "打开文件",
        "Open Website": "打开网页",
    ]
}
