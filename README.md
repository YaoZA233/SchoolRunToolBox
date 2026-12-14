<div align="center">

<img src="assets/app_icon.png" alt="RunToolBox 应用图标" width="112" height="112">

# SchoolRunToolBox

**校园跑路线模拟与 NFC 调试工具箱**

基于 Flutter 与 Android 原生能力构建的路线和 NFC 工具箱：在百度地图上绘制路线、
模拟定位、读取 / 派发 NFC，并在设备本地管理路线、历史记录和配置。

[![Flutter](https://img.shields.io/badge/Flutter-3.47.6-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.13.5-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Android](https://img.shields.io/badge/Android-API%2024%2B-3DDC84?logo=android&logoColor=white)](https://developer.android.com)
[![Tests](https://img.shields.io/badge/tests-39%20passed-brightgreen)](#测试)
[![Version](https://img.shields.io/badge/version-2.1.1-blue)](pubspec.yaml)

</div>

> [!WARNING]
> 本项目仅用于**合法合规的开发、调试、学习与研究**（Android 模拟定位、NFC、轨迹算法等工程实践）。
> 请勿用于作弊、绕过平台规则、冒充第三方应用或其他违法违规用途。
> 使用本项目产生的一切后果由使用者自行承担，详见[免责声明](#免责声明)。

## 目录

- [项目简介](#项目简介)
- [应用界面](#应用界面)
- [功能特性](#功能特性)
- [工作原理](#工作原理)
- [环境要求](#环境要求)
- [快速开始](#快速开始)
- [首次使用](#首次使用)
- [项目结构](#项目结构)
- [配置项说明](#配置项说明)
- [坐标系约定](#坐标系约定)
- [测试](#测试)
- [常见问题](#常见问题)
- [数据与隐私](#数据与隐私)
- [第三方组件](#第三方组件)
- [免责声明](#免责声明)
- [项目与作者](#项目与作者)
- [许可证](#许可证)

## 项目简介

SchoolRunToolBox（应用名 **RunToolBox**）是一个 Android 端的路线与 NFC 工具箱。
应用界面采用 **Material Design 3**，包含开始、地图、路线、NFC 和设置与工具等主要页面；
路线、历史记录及配置保存在设备本地。

- 在百度地图上搜索地点、取点、绘制和编辑路线；
- 用前台服务持续向系统注入模拟定位，并生成完整的 NMEA / 卫星状态；
- 提供退出应用后仍可操作的路线悬浮小窗与系统悬浮摇杆；
- 读取与派发 NFC 标签数据；
- 在关于页面查看版本、作者及 GitHub / Gitee 仓库入口。

Dart 界面使用 Flutter 与 `flutter_markdown_plus`；百度地图、模拟定位、NFC、
悬浮窗等 Android 能力通过 `MethodChannel` / `EventChannel` 与原生层通信。

## 应用界面

| 工作台 | 地图工作台 |
| --- | --- |
| <img src="debug_img/Screenshot_20261214_230203_com_campusruntoolbox_.jpg" alt="RunToolBox 工作台" width="280"> | <img src="debug_img/Screenshot_20261214_230224_com_campusruntoolbox_.jpg" alt="地图工作台" width="280"> |

| NFC 工具 | 设置与工具 |
| --- | --- |
| <img src="debug_img/Screenshot_20261214_230230_com_campusruntoolbox_.jpg" alt="NFC 工具" width="280"> | <img src="debug_img/Screenshot_20261214_230238_com_campusruntoolbox_.jpg" alt="设置与工具" width="280"> |

## 功能特性

### 地图与路线

- 百度地图标准图 / 卫星图切换、POI 搜索、逆地理编码、点击 / 长按取点、当前位置标记。
- 路线编辑：撤销 / 重做、闭合、自动加点、自动减点（保护关键点）、
  防直角圆角、拖拽顶点、在路线附近插入顶点、删除选中顶点。
- 路线库：保存 / 重命名 / 删除，导入导出 JSON（同时写入 BD-09 与 WGS-84 两套坐标）。
- 按固定间隔录制移动路线（默认 3 秒 / 点，间隔可改）。

### 定位模拟

- **速度 / 步频**两种模式；步频按 0.8 m 平均步长换算速度。
- 速度随机游走与平滑、自然轨迹米制横向偏移、海拔 / 身高 / 概率波动。
- 循环圈数、暂停 / 继续、完成提示、隐私路线遮罩。
- 真实步数联动（按「步数/米」与 link 比例累计后推进一帧）。
- 前台服务持续注入：默认 200 ms 间隔 + `PARTIAL_WAKE_LOCK`，
  暂停、完成、切后台、熄屏都不会中断；目标应用提交成绩时仍能读到终点位置。
- 完整 NMEA（GPRMC / GPGGA / GPGSV / GPGSA / GPGVTG）与高精度元数据
  （accuracy / verticalAccuracy / speedAccuracy / bearingAccuracy）。
- 可配置卫星数（1–12）、信号质量（0–2）、HDOP、注入间隔（100–2000 ms）、
  网络定位辅助信号。

### 悬浮控件

- 离开本应用后自动浮出路线悬浮小窗（百度地图 + 暂停 / 继续），可拖动、缩放，
  回到本应用自动收起。
- 系统悬浮摇杆：步 / 跑 / 骑三档速度，可在其它应用上方控制模拟位置。

### NFC

- 前台读取（reader mode）：自动识别 URL、`android.com:pkg` 应用记录与文本记录，
  读取后自动保存为当前配置。
- 模拟 NFC：未开始模拟时登记，开始模拟后自动派发；运行中立即派发。
- 派发三级回退：NDEF → 带包名 VIEW Intent → 浏览器，并返回三档结果提示。
- 本地 NFC 配置增删改查。

### 其他

- 调试算法实验室：步频数据生成与一致性实验。
- 历史记录保留时长可配置；设置、路线、NFC 配置和历史数据保存在本机。
- 提供用户协议、免责声明、使用帮助和软件信息页面。

## 工作原理

```mermaid
flowchart TB
  subgraph Dart["Flutter / Dart"]
    UI["页面与交互<br/>main.dart"]
    ENGINE["模拟引擎<br/>route_engine.dart"]
    STORE["本地状态<br/>store.dart"]
    MODEL["数据模型<br/>models.dart"]
    COORD["坐标转换<br/>coord.dart"]
    UI --> ENGINE
    UI --> STORE
    ENGINE --> MODEL
    ENGINE --> COORD
    STORE --> MODEL
  end

  subgraph Native["Android 原生"]
    ACT["MainActivity<br/>定位 / NFC / 地图 / 悬浮窗"]
    MOCK["MockLocationService<br/>持续注入 + 完整 NMEA"]
    MAP["BaiduMapPlatformView<br/>标准图 / 卫星图"]
    OVERLAY["RouteSimulationOverlayService<br/>路线悬浮小窗"]
    JOY["JoystickOverlayService<br/>系统悬浮摇杆"]
  end

  UI <-->|"MethodChannel / EventChannel"| ACT
  ACT --> MOCK
  ACT --> MAP
  ACT --> OVERLAY
  ACT --> JOY
  MOCK --> OS[("Android 定位服务")]
```

原生层通过 `schoolrun/platform`（方法调用）、`schoolrun/location`、
`schoolrun/nfc`、`schoolrun/sensors`、`schoolrun/storage` 与 Dart 侧通信。

## 环境要求

| 组件 | 版本 / 说明 |
| --- | --- |
| Flutter | 3.47.6 已验证（Dart 3.13.5） |
| Android SDK | `compileSdk` / `targetSdk` 36，`minSdk` 24（Android 7.0+） |
| JDK | 17（`sourceCompatibility` / `targetCompatibility`） |
| Gradle | 8.14.3 |
| Android Gradle Plugin | 8.11.1 |
| Kotlin | 2.2.20 |
| 百度地图 Android SDK | 7.6.5，已放在 `android/app/libs/` |
| 设备 ABI | 百度原生库仅提供 **arm64-v8a**，请使用 64 位 ARM 真机 |

> 模拟器通常缺少 arm64 原生库与地图服务，建议使用真机调试。

## 快速开始

### 1. 克隆并安装依赖

```bash
git clone https://github.com/YaoZA233/SchoolRunToolBox.git
cd SchoolRunToolBox
flutter pub get
```

### 2. 配置 Android SDK 与百度地图 AK

复制 `android/local.properties.example` 为 `android/local.properties`，填写本机路径与 AK：

```properties
sdk.dir=D:\\Android\\Sdk
flutter.sdk=D:\\flutter
MAPS_API_KEY=你的百度地图 Android SDK AK
```

在 Arch Linux 或其他 Linux 系统上，将上面的路径替换为本机实际路径，例如：

```properties
sdk.dir=/home/你的用户名/Android/Sdk
flutter.sdk=/home/你的用户名/development/flutter
MAPS_API_KEY=你的百度地图 Android SDK AK
```

从 Windows 迁移后，在项目根目录重新执行 `flutter pub get`，以重建当前系统的
`.dart_tool/package_config.json`。该目录是生成的本机配置，不要复制旧机器上的依赖路径。
之后可以运行 `flutter analyze --no-pub`、`flutter test --no-pub` 和
`flutter build apk --debug --no-pub` 验证环境。确保已安装 JDK 17、Android SDK
以及项目所需的 SDK 组件；首次构建可能需要联网下载依赖。
Unix 环境下，如果 `.dart-local/jdk17/usr/lib/jvm/java-17-openjdk` 存在，
`android/gradlew` 会优先使用该项目本地 JDK；该目录不会提交到 Git。
若使用系统 JDK，请确保 Gradle 实际运行的 Java 版本与项目的 Gradle 版本兼容，
可在 `android` 目录运行 `./gradlew --version` 检查。

> `android/local.properties` 已被 `.gitignore` 排除，不会提交。
> 构建脚本也会读取同名环境变量 `MAPS_API_KEY`。

百度地图 AK 需在[百度地图开放平台](https://lbsyun.baidu.com/)创建，应用类型选
**Android SDK**，包名填 `com.campusruntoolbox.flutter`，并填入签名 SHA1。

调试签名的 SHA1 可用下面的命令查看：

```powershell
keytool -list -v `
  -keystore "$env:USERPROFILE\.android\debug.keystore" `
  -alias androiddebugkey -storepass android -keypass android
```

> 未配置 AK 时应用仍可启动，路线、模拟定位、NFC 等功能可用，
> 但百度地图底图会显示空白，Logcat 中会出现 `Authentication Error`。

### 3. 分析、测试与运行

```bash
flutter analyze
flutter test
flutter run
```

### 4. 构建 APK

```bash
flutter build apk --release
# 产物：build/app/outputs/flutter-apk/app-release.apk
```

### 5. 配置 release 签名（可选）

复制 `android/key.properties.example` 为 `android/key.properties` 并填写：

```properties
storeFile=app/runtoolbox-release.jks
keyAlias=your-key-alias
storePassword=your-store-password
keyPassword=your-key-password
```

- `storeFile` 相对 `android/` 目录解析。
- 未提供有效签名时，release 构建会回退到 debug 签名。
- `key.properties`、`*.jks`、`*.keystore` 均已被 `.gitignore` 排除，**请勿提交**。

## 首次使用

1. 打开应用并阅读、同意《用户协议与免责声明》。
2. 打开系统 **开发者选项 → 选择模拟位置信息应用 → RunToolBox**。
   应用内「我的 → 模拟定位权限」可直接查看状态并跳转。
3. 授予定位、通知、悬浮窗权限（悬浮窗用于路线小窗与摇杆）。

### 推荐使用流程

1. 地图工作台搜索或取点 → 「用地图点绘制路线」→ 调整路线 → 保存。
2. 在路线库点击播放 → 设置速度 / 循环 → 开始模拟。
3. 需要进入目标应用时：先在 NFC 页填好 URL 与包名（或读取真实标签），点「模拟 NFC」登记；
   开始模拟后会自动派发。也可在模拟运行中直接点「模拟 NFC」。
4. 离开本应用后悬浮小窗自动出现，可暂停 / 继续。完成后保持终点位置，
   确认目标应用提交成功再结束模拟。

## 项目结构

```text
SchoolRunToolBox/
├── lib/
│   ├── main.dart                  # 应用入口、页面与交互
│   ├── models.dart                # 路线 / 模拟 / NFC 模型
│   ├── route_engine.dart          # 模拟引擎与路线编辑算法
│   ├── coord.dart                 # WGS-84 / GCJ-02 / BD-09 转换
│   └── store.dart                 # 本地快照与历史
├── test/
│   ├── coord_test.dart            # 坐标转换 / 步数联动 / 结束条件
│   └── route_engine_test.dart     # 路线距离 / 插点 / 模拟推进
├── android/
│   ├── app/src/main/kotlin/com/campusruntoolbox/flutter/
│   │   ├── MainActivity.kt        # 平台通道：定位、NFC、地图、悬浮窗、文件、传感器
│   │   ├── MockLocationService.kt # 模拟定位前台服务（持续注入 + WakeLock）
│   │   ├── CompleteNmea.kt        # 完整 NMEA 语句生成
│   │   ├── CoordinateConverter.kt # Kotlin 侧 BD-09 / WGS-84 转换
│   │   ├── BaiduMapPlatformView.kt# 百度地图 PlatformView
│   │   ├── RouteSimulationOverlayService.kt # 路线悬浮小窗
│   │   ├── JoystickOverlayService.kt        # 系统悬浮摇杆
│   │   └── SchoolRunApplication.kt          # 初始化百度 SDK
│   ├── app/libs/                  # 百度地图 SDK（jar + arm64-v8a）
│   ├── app/build.gradle
│   ├── local.properties.example
│   └── key.properties.example
├── docs/
│   └── coordinate-system.md       # 坐标系约定与偏差修复记录
├── debug_img/                     # README 应用界面截图
├── analysis_options.yaml
├── pubspec.yaml
└── README.md
```

## 配置项说明

| 文件 | 作用 | 是否提交 |
| --- | --- | --- |
| `android/local.properties` | 本机 SDK 路径、`MAPS_API_KEY` | 否 |
| `android/key.properties` | release 签名信息 | 否 |
| `android/*.jks` / `*.keystore` | 签名密钥库 | 否 |
| `android/local.properties.example` | 本机配置模板 | 是 |
| `android/key.properties.example` | 签名配置模板 | 是 |
| `pubspec.lock` | 锁定依赖版本（应用项目应提交） | 是 |

其他常用环境变量：`MAPS_API_KEY`（同 `local.properties`）、
`FLUTTER_STORAGE_BASE_URL`（Gradle 依赖镜像，默认 `https://storage.googleapis.com`）。

## 坐标系约定

- Dart 侧、本地快照、路线编辑与百度地图绘制统一使用 **BD-09**，绘制时直接透传。
- 仅在向系统注入模拟定位、生成 NMEA 时转换为 **WGS-84**。
- 路线导出时同时写入 BD-09 与 WGS-84 两套坐标，便于其它端读取。
- `wgs84ToBd09()` 只用于「输入只有 WGS-84」的导入场景，不要接回显示链路。

完整说明、历史 Bug 与实测偏移量见 [`docs/coordinate-system.md`](docs/coordinate-system.md)。

## 测试

```bash
flutter analyze   # 静态分析：无 issue
flutter test      # Flutter 测试：当前版本 39 项通过
```

测试覆盖：

- 坐标转换、路线数据兼容、路线距离与编辑算法；
- 模拟引擎与定位启动流程；
- Material 3 页面、设置和关键交互；
- NFC、更新流程、提示信息及本地数据行为。

## 常见问题

<details>
<summary><b>地图底图空白 / Logcat 出现 Authentication Error</b></summary>

百度地图 AK 未配置，或 AK 绑定的包名 / SHA1 与当前签名不一致。
检查 `android/local.properties` 中的 `MAPS_API_KEY`，并在百度地图开放平台
核对包名 `com.campusruntoolbox.flutter` 与签名 SHA1。
</details>

<details>
<summary><b>模拟定位不生效</b></summary>

依次检查：

1. 系统「开发者选项 → 选择模拟位置信息应用」是否选中 **RunToolBox**；
2. 是否授予「精确位置」权限；
3. 模拟服务是否被系统或厂商电池策略杀死（可在通知栏看到前台服务）；
4. 部分系统需要在应用信息中允许「后台弹出界面 / 自启动」。
</details>

<details>
<summary><b>悬浮小窗或摇杆不显示</b></summary>

需要「显示在其他应用上层」权限；MIUI / EMUI / ColorOS 等还需在系统设置中
单独允许后台悬浮窗与自启动。回到本应用时路线小窗会自动收起，属正常行为。
</details>


<details>
<summary><b>NFC 读不到标签</b></summary>

确认设备支持 NFC 且已在系统设置中开启；贴卡时保持屏幕常亮并停留在 NFC 页；
部分加密卡或非 NDEF 标签无法被前台 reader mode 解析。
</details>

<details>
<summary><b>构建失败</b></summary>

- 确认 JDK 17、Android SDK 36 已安装，`flutter doctor` 无红色项；
- 先执行 `flutter pub get`；
- 签名配置缺失不影响 `flutter run`，release 会回退到 debug 签名；
- 首次构建需要下载 Gradle 依赖，网络受限时可配置 `FLUTTER_STORAGE_BASE_URL` 镜像。
</details>

<details>
<summary><b>安装后在模拟器上地图不显示 / 闪退</b></summary>

百度地图原生库仅包含 arm64-v8a，请使用 64 位 ARM 真机；x86_64 模拟器通常无法加载。
</details>

## 数据与隐私

- 路线、设置、历史记录和 NFC 配置默认保存在本机（`SharedPreferences`）。
- 应用不包含统计、广告或第三方追踪 SDK。

## 第三方组件

| 组件 | 说明 |
| --- | --- |
| [百度地图 Android SDK](https://lbsyun.baidu.com/) 7.6.5 | 地图展示、取点、POI、定位；版权归北京百度网讯科技有限公司，遵循百度地图开放平台服务条款 |
| Flutter / Material Icons | UI 框架与图标，遵循各自开源许可 |
| [flutter_markdown_plus](https://pub.dev/packages/flutter_markdown_plus) | Markdown 内容渲染，遵循其开源许可 |

仓库中的 `android/app/libs/` 仅用于本地构建，不代表对第三方 SDK 的再授权。

## 免责声明

本项目按「现状」提供，不附带任何明示或暗示的担保。作者不对使用本项目造成的
任何直接或间接损失负责。

本项目仅用于合法合规的开发、调试、学习与研究。请勿将其用于：

- 作弊或伪造校园跑 / 体育成绩；
- 绕过任何平台、应用或服务的使用规则；
- 冒充第三方应用、侵犯他人权益或其他违法违规用途。

如果你所在的学校或组织禁止此类工具，请遵守其规定。使用即表示你已理解并同意上述条款。

## 项目与作者

- 作者：YaoZA233
- GitHub：[YaoZA233/SchoolRunToolBox](https://github.com/YaoZA233/SchoolRunToolBox)
- Gitee：[YaoZA233/SchoolRunToolBox](https://gitee.com/YaoZA233/SchoolRunToolBox)

## 许可证

本仓库目前**未附带开源许可证**，代码版权归作者所有。如需引用、分发或用于商业用途，
请先联系作者获得授权。第三方组件遵循其各自许可。
