# PeakGrow 在线打包与自签安装说明

## 先说清楚能做什么、不能做什么

- ✅ **iOS IPA**：GitHub Actions 云 Mac 编译出**未签名 IPA**，你下载后用自己的工具（爱思助手 / Sideloadly / AltStore）重签安装到 iPhone。
- ❌ **watchOS App**：无法从 IPA 安装。Apple 只允许用 Xcode 连接配对 iPhone 装到手表。任何"在线方案"或签名工具都绕不开这一条。
- ⚠️ 自签（个人 Apple ID）装出来的 App 通常 7 天过期，需重签；这是 Apple 限制。

## 一、把工程推到 GitHub

在本目录（PeakGrowWatch）执行：

```bash
git init
git add .
git commit -m "PeakGrow iOS 27 + watchOS 27"
git remote add origin https://github.com/你的用户名/你的仓库.git
git branch -M main
git push -u origin main
```

仓库可以是 Private。

## 二、触发在线编译

1. GitHub 网页打开仓库 → **Actions** 标签
2. 左侧选 **Build PeakGrow iOS IPA** → `Run workflow` → 选 `main` → 运行
3. 云 Mac 在 `macos-26`（自带 Xcode 27）上编译，约几分钟
4. 跑完在本次运行页面底部 **Artifacts** 下载 `PeakGrow-unsigned-ipa`（ZIP，解压得 `.ipa`）

> 不需要配置任何证书或 Secrets——工作流输出的是未签名包，签名你自己在本地做。

## 三、用爱思助手签名安装（你选的方式）

1. Mac/Windows 装**爱思助手**，用数据线连上 iPhone，信任设备
2. 打开「应用游戏」→「导入 IPA」（或把 IPA 拖进应用列表）
3. 选择 IPA → 点「安装」，爱思会用自带证书重签并装到手机
4. 首次打开前：设置 → 通用 → VPN与设备管理 → 信任对应证书

**备选工具**：Sideloadly（填自己的 Apple ID，签名更稳）、AltStore。

## 四、常见问题

- **编译失败找不到 Scheme**：在 Xcode 里确认 `PeakGrow` scheme 存在；工程里已配置好，一般不用改。
- **爱思装完打不开**：检查是否信任了证书；个人签名 7 天后过期需重装。
- **想换签名身份**：把 IPA 拖进 Sideloadly，填自己的 Apple ID 重签即可。
- **手表端怎么办**：等你有 Mac 时，用 Xcode 打开工程 → 选 `PeakGrowWatch` target → 连配对 iPhone 运行。工程里 Watch target 已配好，Watch 与 iOS 端通过 WatchConnectivity 同步习惯数据。

## 五、工程结构

```
PeakGrowWatch.xcodeproj
├── PeakGrowWatch/
│   ├── Shared/     # 数据模型、HealthKit、习惯存储、WatchConnectivity 同步、通用组件
│   ├── iOS/        # iOS 27 端界面（TabView 四页）
│   ├── Watch/      # watchOS 27 端界面（TabView 四页 + Views）
│   └── Assets.xcassets
└── .github/workflows/build-ios-ipa.yml
```
