# Jitouch Modern 中文定制版

面向 **macOS 27 / Apple Silicon** 的 Jitouch 社区定制版。基于官方
[JitouchApp/Jitouch](https://github.com/JitouchApp/Jitouch) `v2.82.1` 的历史，
整合了 [kitjub/Jitouch](https://github.com/kitjub/Jitouch)（Jitouch Modern）的
原生 arm64 应用外壳与稳定性修复，并加入下列本地定制。原始代码与历史完整保留，
遵循 GNU GPL v3.0。

> 非官方分支，与原 Jitouch 作者无隶属关系。原版 Jitouch、Aaron Kollasch 与
> kitjub 的版权和贡献归各自作者所有。详细改动记录见 [FORK-NOTES.md](FORK-NOTES.md)。

## 下载与安装

前往 [Releases](https://github.com/Mr-city/jitouch-cn/releases/latest) 下载
`Jitouch-Modern-2.84.0-arm64.zip`。

1. 解压后把 **Jitouch Modern.app** 拖入「应用程序」文件夹并打开。
2. 本构建为本地 ad-hoc 签名，未经 Apple 公证。若系统阻止首次打开，请在
   **系统设置 → 隐私与安全性** 中点击「仍要打开」，或在终端执行：

   ```sh
   xattr -dr com.apple.quarantine "/Applications/Jitouch Modern.app"
   ```

3. 按提示授予权限。macOS 27 上无障碍类权限在
   **隐私与安全性 → 系统与 App 保护覆盖** 中管理，另外还需要开启
   **输入监控**。授权后回到设置的「通用」页点击「重试」。
4. 启用后菜单栏会出现 Jitouch 图标；原有 `com.jitouch.Jitouch` 手势配置
   会直接继承。

也可以用 `make install` 安装到 `~/Applications/Jitouch Modern.app` 并设置登录自启。

## 相对官方 2.82.1 的改进

- **原生 arm64 菜单栏应用 + 独立中文设置窗口**：不再依赖在 macOS 27 上会空白的
  旧 `NSPreferencePane`，支持触控板、妙控鼠标、手势绘制三页管理。
- **简体中文界面**：设置窗口、手势名称、动作名称、弹窗、菜单栏菜单与编辑提示
  均已中文化；磁盘上的原始英文配置键保持不变，兼容已有配置。
- **恢复手势动画预览**：鼠标停在手势行上，旁边显示带三角箭头的气泡并循环播放
  原版手势动画；气泡完全鼠标穿透，不会挡住点击或编辑，也支持左右手镜像。
- **自定义键盘快捷键**：编辑任意可自定义手势时直接显示「自定义快捷键」录制框，
  按下组合键即可原样发送，不套用内置标签页/窗口逻辑。也可选择内置动作、打开文件或网页。
- **手势引擎稳定性**：事件监听失效自动恢复、三指拖移保护、防止重复触发与模拟按键卡住、
  唤醒恢复等。
- **修复切标签误点图片**：单指固定左右轻点时，点击抑制会持续到固定手指最后抬起，
  再保留 180ms 宽限期，吞掉 macOS「轻点来点按」延迟送达的点击。
- **手绘手感优化**：
  - 默认单指书写：两指稍微分开轻触，抬起一指后用剩下手指书写，默认触发间距仅触控板宽度的 6%；
  - 可切换双指书写，默认触发间距由原版 33% 降至 14%，并修复两指同时落下的启动问题；
  - 设置页可直接调节 4%–34% 的触发间距、触发等待延长到 0.6 秒、放宽按压力度与起笔抖动；
  - 修复双指向上书写被误判为未分配的 `\ Up`、`/ Up` 或 `?` 而瞬间取消的问题。
- **干净的安装与更新**：更新时原地替换，不再生成会被启动台识别为重复 App 的备份。

## 从源码构建

只需要 Apple 命令列工具（Command Line Tools），不需要完整 Xcode，适用于 Apple Silicon macOS 13+：

```sh
make          # 构建 build/Jitouch Modern.app（原生 arm64，ad-hoc 本地签名）
make verify   # 验证架构、Bundle ID 与签名
make test     # 运行策略、设置、手势动画、手绘等回归测试
make release  # 打包 release 用的 zip 并输出 SHA-256
make install  # 安装到 ~/Applications 并开启登录自启
```

macOS 27.3 的 CLT SDK 把 SwiftUI `@State` 声明为缺失的 `SwiftUIMacros` 插件宏；
`scripts/build-clt.sh` 会自动回退到已安装的兼容 SDK，也可用 `JITOUCH_SDK=/path/to/MacOSX.sdk` 显式指定。

## 许可

GNU General Public License v3.0，见 [LICENSE](LICENSE) 与 [FORK-NOTES.md](FORK-NOTES.md)。
