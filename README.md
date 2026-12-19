# 学习强国 自动刷课 IPA (WebView 版)

把「手机网页版自动刷」封装成一个 iOS App, 在自己的 iPhone 上跑。
不控制学习强国原生 App(iOS 沙盒做不到), 只控制 App 内嵌网页。

## 目录结构

```
xuexi-ipa/
  project.yml                  # xcodegen 工程配置
  ContentView.swift            # SwiftUI App + 原生驱动的刷课引擎
  brush.js                     # 注入网页的点击/滚动脚本
  .github/workflows/build.yml  # GitHub Actions 免费编译
  README.md
```

## 方案: GitHub 免费编译 + AltStore 签名续签

不用 Mac, 编译交给 GitHub Actions, 签名交给 AltStore(Windows 也能跑)。

### 1. 推到 GitHub

在 GitHub 新建一个**公开仓库**(公开仓库 Actions 不扣分钟数), 把本目录内容
作为仓库根目录推上去:

```bash
git init
git add .
git commit -m "xuexi brush ipa"
git branch -M main
git remote add origin https://github.com/你的用户名/仓库名.git
git push -u origin main
```

### 2. 触发编译

- 推送后 Actions 会自动跑; 或在仓库页 Actions 标签手动 Run workflow。
- 跑完后, 到该次运行的 **Artifacts** 里下载 `XueXiBrush-ipa`
  (内含 `XueXiBrush-unsigned.ipa`)。

### 3. 签名装到 iPhone(Windows)

1. 电脑装 [AltStore](https://altstore.io/) 的 **AltServer**(支持 Windows), 或装 [Sideloadly](https://sideloadly.io/)。
2. 手机插数据线, 用你自己的 Apple ID 登录签名工具。
3. 把下载的 `XueXiBrush-unsigned.ipa` 拖进去签名并安装到 iPhone。
4. AltStore 会在 **7 天到期前自动续签**(需电脑和手机在同一 WiFi、AltServer 定期在线)。

### 4. 使用

1. 打开 App, 在网页里**登录学习强国**(手机号+验证码, 登录态会保存)。
2. 点顶部「开始刷课」。

## 免费 Apple ID 的限制

- 签名 7 天过期(AltStore 可自动续签)。
- 一个免费账号最多同时装 **3 个**自签 App。
- 若长期稳定, 建议 $99/年开发者账号, 一年有效、省心。

## 说明与限制

- 刷的是**网页版**积分: 视频 + 文章两大块。答题/订阅/分享等 APP 专属项无法刷。
- `brush.js` 里的 `SELECTORS`(卡片选择器)是按常见结构预估的,
  `www.xuexi.cn` 改版过多次, **真机跑起来大概率要对着页面调一次**。
- 首次编译可能因为 xcodegen/Swift 版本小差异需要微调, 是正常现象。
