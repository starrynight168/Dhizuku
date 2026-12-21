# 上游 v2.13.0–v2.13.1 移植记录

更新日期：2026-11-29
范围：上游 `iamr0s/Dhizuku` v2.13.0–v2.13.1；基线为 `af20d75`。本 fork 按功能移植，没有直接 merge 上游分支。

## 当前代码状态

- 核心移植已提交并推送至 `origin/main`。
- `89d12fd`：Dhizuku API 与 Shizuku 命令流程安全/稳定性加固。
- `078e58b`：Shizuku 激活恢复与授权前身份验证。
- `v2.14.0` 发布标签指向 `078e58b`；当前 `main` / `origin/main` 已推进至 `923e093`（本地含后续安全与稳定性加固改动）。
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
| `TERMS.md` 调整与新增风险条款 | 未同步；上游除排版外还新增 §7 锁屏凭据锁死风险与 §8 激活时用户移除风险，不影响运行行为，后续按需同步文案。 |
| Compose 管理列表/设置页重构、ClickableSpan 链接组件 | 未照搬；属于上游 Compose UI。 |
| 开源许可证页（`636268a`） | 已于 `923e093` 按 Flutter/Prism 风格独立实现（见 `flutter_ui/lib/licenses_page.dart`），不再属于未移植项。 |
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

## 上游增量检查（2026-12-06）

- 上次完整功能审查的上游基线为 `37e8c76`；本次 fetch 后检查至 `1c31400`，当前 fork 为 `09829e4`。
- `37e8c76..1c31400` 包含 Gradle Wrapper `9.9.2 → 9.9.3`（`688663c`）和法语翻译更新（`1c31400`），没有新增应用功能。
- 构建工具升级和补充翻译继续按上文记录单独评估；本次没有移植代码。下次增量检查从 `1c31400` 开始，同时重新确认上游标签及实际功能差异。
- `09829e4` 移除了无恢复记录时推测性修改系统初始化状态的逻辑，并串行化恢复与激活；本页 2026-11-29 审查中有关“已加入兼容恢复”的描述是当时的历史结论。

## 上游正式版 v2.13.1 复核与 Phase 2 修复记录（2026-12-21）

- 上次基线：`v2.13.0`（`d388b18`）
- 本次正式版：`v2.13.1`（`aae5b6b`）；上游 `main`（`9dde1f2`）中 `v2.13.1` 之后的 18 个未发布提交单独观察，不计入正式版移植完成度。
- 本地审查基线：`923e093`（含后续多进程复核加固修复）
- 已完成移植基线：`v2.13.1`（`aae5b6b`，核心安全与功能已对齐，差异项见下表）

| 上游功能或差异项 | 状态 | 本地位置 | 结论或跳过原因 |
| --- | --- | --- | --- |
| 所有者变更保护 | 已移植 | `MyDhizukuService.kt`、`DhizukuFlutterBridge.kt` | 已移植并加强（默认拦截 + fail-closed） |
| 调用方签名校验 | 已移植 | `MyDhizukuService.kt`、`RequestPermissionActivity.kt` | 每次按调用 UID 实时校验签名 |
| 数据备份保护 | 已移植 | `AndroidManifest.xml`、`backup_rules.xml`、`data_extraction_rules.xml` | 已禁用备份并排除敏感存储目录 |
| Room 并发插入修复 | 已移植 | `AppDao.kt`、`AppRepoImpl.kt` | `OnConflictStrategy.REPLACE` + `Mutex` 串行化 `upsertByUID` |
| LockTask 回调与危险权限授予 | 等价 | `DhizukuState.kt`、`DhizukuDAReceiver.kt` | 本地已有完整等价实现 |
| Shizuku 激活与 `user_setup_complete` 恢复 | 已移植 | `UserSetupCompleteBypass.kt`、`App.kt`、`ActivateViewModel.kt` | 已移植并完成恢复记录保护、异常防护与延迟监听 |
| 授权前生物识别 | 已移植 | `RequestPermissionActivity.kt`、`BiometricAuth.kt` | 仅保护待人工审批的 API 授权 |
| 打开应用前生物识别 / 开启前风险确认 | 有意跳过 | `DhizukuFlutterBridge.kt` | 本地开关明确定义为“授权前验证身份”，不锁主界面；若需锁应用应新增独立开关 |
| 开源许可证浏览页面 | 已移植 | `flutter_ui/lib/licenses_page.dart`、`flutter_ui/lib/pages.dart` | 已按 Flutter/Prism 风格实现，覆盖 Android 依赖与 Flutter `LicenseRegistry` 依赖 |
| 多语言界面（32 locale） | 有意跳过 | `flutter_ui/`、`app/src/main/res/` | 当前仅维护中英文；后续按需扩展 |
| 守护通知隐藏开关 / Compose UI / 拨号彩蛋 | 不适用 / 有意跳过 | `DhizukuAdminService.kt`、`flutter_ui/` | 已由无通知 `DeviceAdminService` 与 Flutter Prism 替代；拨号彩蛋不引入 |
| Gradle / AGP / Kotlin / KSP / NDK 升级 | 暂缓 | `gradle/`、`app/build.gradle.kts` | 作为独立构建维护任务单独评估验证（含 Gradle `9.8.0→9.9.2`、AGP `9.4.1→9.5.3`、Kotlin `2.4.20→2.4.21`、KSP `2.3.12→2.3.14`、NDK `28.2→29.0`、CI Java `21→25`） |

### 上游未发布提交观察（`aae5b6b..9dde1f2`）

- 激活资料警告、所有者转移警告、取消激活异步处理（本地已独立将取消激活移至 `Dispatchers.IO`）。其余未发布改进待进入上游正式 Release 后再纳入基线。

### Phase 2 本地问题修复（已完成）

- **P1 · 外部授权调用身份校验**（`RequestPermissionActivity.kt`）：校验 `launchedFromUid` / `callingPackage` / 去除伪造 extra 后的系统 `android-app://` `referrer`，并校验包签名非空。
- **P1 · 授权状态并发覆盖**（`AppRepo.kt`、`AppRepoImpl.kt`、`DhizukuFlutterBridge.kt`、`RequestPermissionActivity.kt`）：新增 `Mutex` 串行化的 `upsertByUID` 统一处理并发读改写。
- **P1 · 未恢复的系统设置记录被覆盖**（`UserSetupCompleteBypass.kt`）：新绕过前先恢复已有挂起记录，恢复失败时不覆写旧记录。
- **P1 · Shizuku 恢复调用异常防护**（`UserSetupCompleteBypass.kt`）：捕获 `getBinder`/`pingBinder`/`isPreV11`/`checkSelfPermission`/`newProcess` 全部异常，避免启动崩溃。
- **P1 · Shizuku 延迟启动恢复**（`App.kt`）：注册 `addBinderReceivedListenerSticky` 与 `addRequestPermissionResultListener`，在 Binder 到达或授权后补触发恢复。
- **P1 · 命令输出 Binder 容量保护**（`CommandUserService.kt`）：限制单流 64K 字符并对最终 JSON 实施 131,072 字符总长度硬上限，防 `TransactionTooLargeException`。
- **P1 · 取消激活异步化**（`DhizukuFlutterBridge.kt`）：`deactivateOwner` 移至 `Dispatchers.IO` 执行。
- **P1 · 收藏保存/删除失败反馈**（`flutter_ui/lib/pages.dart`）：`_saveFavorites` 返回 `Future<bool>`，失败时不再覆盖提示成功。
- **P2 · 账号验证器查询失败误判冻结**（`DhizukuFlutterBridge.kt`）：改为三态 `Boolean?` 查询，查询失败（`null`）时不误标冻结。
- **P2 · 异常捕获过宽**（`AppRepoImpl.kt`）：`clearDelegatedScopes` 收窄为捕获特定运行时异常并记录警告日志。

- **P1 · 授权页复用身份校验与未赋值回调**（`RequestPermissionActivity.kt`、`AndroidManifest.xml`）：`RequestPermissionActivity` 改为 `launchMode="standard"` + 独立 `taskAffinity=""`，并在 `onNewIntent` 校验前不取消原请求、拒绝时及时回调新请求的 `listener`；在写入锁内强制 `blocked => allowApi=false` 避免并发授权与封禁失步。
- **P1 · 权限落库与代理作用域清理顺序**（`AppRepoImpl.kt`）：在 `writeMutex` 内统一强制 `blocked => allowApi=false` 与保留 `existing.id/createdAt`；先执行 `dao.update`/`dao.delete` 再清理 `clearDelegatedScopes` 并捕获 `Exception` 记录警告。
- **P1 · 避免篡改共享 `DevicePolicyManager.mService`**（`UserSetupCompleteBypass.kt`）：直接反射调用包装后的 `IDevicePolicyManager` 实例，并主动关闭 `process.outputStream`。
- **P1 · Shizuku 事件恢复重试与日志**（`App.kt`）：启动与 Shizuku 事件触发统一走带 `Mutex` 去重与 3 次退避重试的 `triggerPendingSetupRestore`，失败时记录 `Log.w`。
- **P2 · 命令输出读取失败提示、停用互斥、冻结状态保留、前端状态同步与许可证页加固**（`CommandUserService.kt`、`DhizukuFlutterBridge.kt`、`pages.dart`、`licenses_page.dart`、`AndroidManifest.xml`）：输出流超时/异常在 `stderr` 明确标注；`deactivateOwner` 增加 `deactivateMutex` 防重复并发；非活跃冻结项查询返回 `null` 时保留展示；前端拉黑同步清除 `enabled`；许可证页增加 `try/catch` 与搜索框；补回 `DhizukuDAReceiver` 的 `android:description`。

### 验证

- `flutter analyze`（`flutter_ui`）：通过（No issues found）。
- `./gradlew.bat :app:compileDebugKotlin :app:compileReleaseKotlin --no-daemon --no-configuration-cache`：通过。
- `.\scripts\build-release.ps1`：通过（完整 Release APK 构建成功，含 R8 混淆与 `lintVitalRelease`）。
- 真机端到端验证：本轮未在真机执行授权、Shizuku 恢复与取消激活实测。

## 后续参考

后续同步上游版本时，先确认新的 upstream tag 和 merge-base，再按功能比较。不要把上述“有意未合并”项目当成待清理错误；只有当产品需求改变、增加多语言覆盖、升级构建工具或替换系统服务最低版本时，再单独重新评估。
