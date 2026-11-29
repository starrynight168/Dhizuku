# 上游 v2.13.0–v2.13.1 移植记录

更新日期：2026-11-29
范围：上游 `iamr0s/Dhizuku` v2.13.0–v2.13.1；基线为 `af20d75`。本 fork 按功能移植，没有直接 merge 上游分支。

## 当前代码状态

- 核心移植已提交并推送至 `origin/main`。
- `89d12fd`：Dhizuku API 与 Shizuku 命令流程安全/稳定性加固。
- `078e58b`：Shizuku 激活恢复与授权前身份验证。
- `v2.14.0` 发布标签指向 `078e58b`；当前 `main` / `origin/main` 为 `89688d0`。原始记录已提交，本轮复核补充尚未提交。
- 本次复核的上游标签目标：`v2.13.0`=`d388b18`，`v2.13.1`=`aae5b6b`。

## 已移植或已有等价实现

### 安全与可靠性

- 通过 Dhizuku API 拦截第三方发起的设备/配置文件所有者变更；默认不允许，并提供设置开关和开启确认。
- 每次按调用 UID 校验客户端签名，不复用服务实例中的旧签名状态。
- 关闭应用备份，并排除凭据存储及设备保护存储中的敏感目录。
- 对 DaemonReceiver 的广播 Action 做白名单校验；Room 插入采用 `REPLACE`；Provider 改用非空检查。
- 补齐 LockTask 状态回调；减少 Koin 日志输出。
- 上游 Android 9+ `grantPermissions` 判断修复在 fork 中已有等价实现，无需重复移植。

### API 与 Shizuku

- Dhizuku Server API 升至 `0.3.0`，HiddenApiBypass 升至 `6.2`。
- 命令控制台的 Shizuku UserService 绑定增加超时和绑定失败处理。
- Android 8.0/8.1 隐藏不支持的所有者转移入口。
- 上游 Android 12+ `user_setup_complete` 激活绕过已移植并加强：仅当原值为 `1` 才临时改值；先写入设备保护存储恢复标记；激活结束后恢复，进程中断后应用启动时重试恢复。
- 上游 Android N 以下的激活反射回退未移植，因为 fork 的 `minSdk` 为 26，相关分支不可达。

### 生物识别授权

- 设置中新增可选的“授权前验证身份”，默认关闭。
- 新的/待人工审批的 Dhizuku API 权限请求，在用户点同意后使用 AndroidX `BiometricPrompt` 验证生物识别或锁屏凭据。
- 已记住的授权仍自动通过，不会每次调用 API 都弹验证。
- 取消、验证失败、超时或运行时没有可用验证方式时拒绝授权。
- 开启设置前检查设备是否具备可用的验证方式；不可用时保持关闭并显示 Prism 提示。
- 授权 Activity 在系统提示出现时不会因 `onPause` 提前拒绝；超时回调和认证提示在完成、切换请求及销毁时清理。
- Android 原生提示目前提供英文和简体中文字符串。

## 有意未合并的上游内容

| 上游内容 | 当前处理与影响 |
| --- | --- |
| 约 32 个 locale 的生物识别标题/副标题和商店 changelog 翻译 | 未补齐；原生系统提示只有英文和简体中文，其他语言可能回退为英文。影响翻译完整度，不影响认证功能。若要完整支持现有所有语言，可单独补资源。 |
| 拨号彩蛋 `*#*#3449858#*#*`（`937b010`） | 有意不加；纯隐藏彩蛋，需要额外接收入口，不属于权限管理必需功能。 |
| KSP `2.3.12 → 2.3.14`、Gradle Wrapper `9.8.0 → 9.9.2` | 暂缓为独立构建维护任务，不与功能移植混在一起。构建工具需要单独验证 Flutter/Android 构建。 |
| AGP `9.4.1 → 9.5.3`、Kotlin `2.4.20 → 2.4.21`、Compose 版本更新 | 暂不采用；fork 页面已改用 Flutter/Prism，Compose 工具链升级不带来当前功能收益，需单独做构建兼容验证。 |
| 上游降低 `minSdk 26 → 23` 并加入 core library desugaring | 不采用；当前 fork 使用 API 26+ 的 `DeviceAdminService`。降低最低版本需要替换该架构。 |
| v2.13.1 版本号、Fastlane/商店 changelog | 不照搬；fork 使用独立的 `2.14.0` 版本线和发布说明。 |
| `TERMS.md` 格式调整 | 未同步；仅文档格式，不影响运行行为。 |
| Compose 管理列表/设置页重构、ClickableSpan 链接组件 | 未照搬；属于上游 Compose UI。 |
| 开源许可证页（`636268a`） | 未移植；原实现依赖 Compose。对依赖许可证透明度有实际价值，可按 Flutter/Prism 单独实现；不影响现有功能。 |
| 在打开设置页时要求生物识别 | Fork 未复用“授权前验证身份”开关锁设置页；该开关目前只保护待人工批准的 Dhizuku API 授权，符合其名称和原需求。若需要本地设置页保护，应新增独立选项。 |
| `DaemonService` 常驻通知隐藏/通知内容设置 | 不适用；fork 已采用系统绑定的 `DeviceAdminService`，移除了对应的常驻 Daemon 通知方案。 |
| 上游 `build.yml` / `release.yml` 产物命名调整 | 不适用；fork 使用自有 Flutter 构建工作流。 |
| 部分日志删除、OptIn 标记清理及 lint 清理 | 未整体照搬；属于上游局部整理。fork 保留必要的安全和运行诊断日志。 |

上游其他共享运行依赖已核对：`androidx.annotation`、`core-ktx`、Biometric 和 HiddenApiBypass 等已与所需版本一致；Compose 相关依赖因 Flutter UI 迁移而移除。

## 最终差异审查（2026-11-29）

对比基线：fork 自有 v2.13.0=`1fd4918`，当前 fork `main`=`89688d0` / v2.14.0 代码标签=`078e58b`；upstream v2.13.0=`d388b18`、v2.13.1=`aae5b6b`、当前 `upstream/main`=`37e8c76`。上游 v2.13.1 标签之后只有 CI 产物命名与西班牙语文案两处改动，没有新增应用功能。

| 级别 | 差异 | 当前处理/建议 |
| --- | --- | --- |
| 已修复 · P2 | `DhizukuAdminService.kt` 的 `verify()` 把 `allowApi=false` / `blocked=true` 当成陈旧记录；启动扫描会删除明确拒绝/拉黑的授权记录。上游 `DaemonService.isStale()` 只按包缺失或签名变化清理。 | 已改为仅按包缺失或签名变化清理；拒绝/拉黑状态继续保留。 |
| 已修复 · P2 | 2.14 新增监听 `PACKAGE_REMOVED`，但没有忽略 `Intent.EXTRA_REPLACING=true`；APK 更新过程可能被当作卸载并删除授权记录。 | 已跳过替换广播，行为与上游 `6cc95d5` 对齐。 |
| 已修复 · P2 | `DhizukuState.kt` 逐项授予权限时未捕获单项异常；一项失败会中断后续授权。 | 已逐项隔离失败并记录警告，后续权限继续处理。 |
| 已修复 · P2（低频） | `UserSetupCompleteBypass.restorePending()` 没有恢复标记时不检查旧版遗留的 `user_setup_complete=0`；上游启动恢复会结合 `device_provisioned=1` 修复。 | 已加入兼容恢复，仅在 Android 12+、设置值为 `0` 且设备已 provision 时恢复。 |
| 条件性 | 所有者变更拦截比上游严格，遇到核心事务反射不完整会 fail-closed。 | 未发现常规路径比上游更弱；OEM/隐藏 API 解析异常时可能拦截其他 DPM 调用。`clearDeviceOwnerApp()` 是 DevicePolicyManager 外层方法，实际 Binder 调用名为已列入必需集合的 `clearDeviceOwner`，不是缺失事务。 |
| 有意差异 | 生物识别保护只覆盖待批准的 Dhizuku API 授权，不锁整个设置页；认证能力运行时消失时 fork 拒绝授权，上游允许继续。 | 现有设置文案和安全策略更明确/严格。若要锁设置页，应新增独立选项。 |
| 可选功能 | 上游应用内开源许可证页、更多语言翻译。 | 许可证页有透明度价值，需用 Flutter/Prism 实现；翻译属于覆盖度提升。 |
| 不适用/维护 | 上游通知开关依赖前台 `DaemonService`；Compose 页面和纯 Gradle 发布流；上游工具链高于 fork。 | fork 的 `DeviceAdminService` 与 Flutter UI 取代这些结构；Gradle/KSP/AGP/Kotlin 升级应独立验证，不能直接替换 Flutter CI。 |

fork 自有 v2.13.0 已有用户/账户管理与一键冻结；2.14 的新增是兼容性和并发可靠性改进。Shizuku 命令行、Prism UI、无常驻通知服务也属于 fork 自有增量。上游最新分支没有比 v2.13.1 多出的功能提交。

本轮由三个独立审查方向完成源码比对；四项 P2 均已修复。Release 构建成功并安装到 Honor MAA-AN10，应用进程正常启动；未在手机上模拟每一种边界广播、权限错误和旧 setup 残留场景。

## 验证边界

- `flutter analyze`：无问题。
- `scripts/build-release.ps1`：Release 构建成功。
- APK 已安装到 Honor MAA-AN10 并启动；启动检查未发现崩溃。
- 尚未在真实第三方应用的待授权流程中手动完成生物识别，也未在手机上实际执行所有者激活流程；需要对应请求/设备状态才能端到端验证。

## 后续参考

后续同步上游版本时，先确认新的 upstream tag 和 merge-base，再按功能比较。不要把上述“有意未合并”项目当成待清理错误；只有当产品需求改变、增加多语言覆盖、升级构建工具或替换系统服务最低版本时，再单独重新评估。
