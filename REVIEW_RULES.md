# Dhizuku 项目审查与维护规则

> 适用于 `E:\app\Dhizuku`（`starrynight168/Dhizuku`）。本规则继承根目录 `AGENTS.md`、`docs/UPSTREAM_SYNC_GUIDE.md`、`docs/UPSTREAM_MERGE_STATUS_2.13.md` 的全部既有边界与决策，不得推翻。

---

## 1. 项目画像与边界

- **仓库模式**：**Fork 维护模式**（最小侵入，按功能吸收上游 `iamr0s/Dhizuku` 正式 Release，禁止直接全量 merge 上游分支）。
  - 当前已对齐正式版基线：`v2.13.1`（`aae5b6b`）；上游未发布提交单独观察，不计入正式版完成度。
  - 独立维护版本号（`version.properties`）、Flutter/Prism UI、无通知 `DeviceAdminService` 架构与发布流。
- **目录职责与公用模块**：
  - `app/src/main/java/com/rosan/dhizuku/server/`：Dhizuku 服务端、DeviceAdmin/广播接收器、调用签名与所有者变更拦截（安全核心区）。
  - `app/src/main/java/com/rosan/dhizuku/data/`：`account/`（Shizuku 跨用户账号/冻结）、`settings/`（Room 授权表 + SharedPreferences 设置）、`common/util/`（公共工具：`BiometricAuth`、`UserSetupCompleteBypass`、`PackageInfoUtil`、`ShizukuUtil`）。
  - `app/src/main/java/com/rosan/dhizuku/command/`：Shizuku 独立进程 `CommandUserService`（命令执行与 Binder 输出限流）。
  - `app/src/main/java/com/rosan/dhizuku/ui/`：Android 宿主 Activity（`SettingsActivity`、`RequestPermissionActivity`、`ProvisioningActivity`、`FinalizeActivity`）、`DhizukuFlutterBridge`、`ActivateViewModel`。
  - `app/src/main/java/com/rosan/dhizuku/di/`：Koin 依赖注入与启动期 `HiddenApiBypass`（`reflect_module.kt`）。
  - `flutter_ui/lib/`：Flutter/Prism UI（`main.dart`、`pages.dart`、`licenses_page.dart`、`api.dart`、`app_components.dart`、`texts.dart`）。
  - `docs/`：`UPSTREAM_SYNC_GUIDE.md`（同步规范）、`UPSTREAM_MERGE_STATUS_2.13.md`（移植状态与有意跳过清单）。
- **冻结 / 禁改区**：
  - `flutter_ui/packages/prism_ui/`：内嵌 UI 组件库，无明确需求不改动。
  - `flutter_ui/.android/`：Flutter 生成的 Android 宿主脚手架，仅通过 `flutter pub get` 刷新。
  - `hidden-api/`：编译期系统隐藏 API 存根，仅按需补签名声明，不放业务逻辑。
  - `fastlane/`：上游多语言商店元数据，fork 不主动维护。
  - `local.properties`、`keystore/`、`build/`、`app/build/`、`.gradle/`、`.kotlin/`：本机路径、签名密钥与构建产物，严禁提交或写入真实机器路径到受版本控制文件。
- **推荐查询方式**：
  - 优先使用 `fastsh` MCP（`run_batch` + `rg` / `fd` / `outline` / `slice` / `git diff`）做批量只读搜索与调用链核查。
  - 上游对照使用 `git diff af20d75..<release_commit> -- <path>`，过滤纯翻译与构建产物。

---

## 2. 三层全覆盖与双轨道审查机制

执行具体审查或改造任务前，先按本规则提炼 **6–8 条「本次任务专属守则」**，再按 **「文件夹 → 源码文件（`.kt` / `.dart` / `.xml`）→ 函数/类」** 三层自顶向下覆盖（目录查职责与跨包依赖、文件查导入/合并/残留、函数查状态/分支/并发/复用）。**先只读列证据再修改**，每条问题必须给出：`文件:行号 + 调用链依据 + 触发条件 + 实际结果 vs 预期结果`。**轨道 A 与轨道 B 必须分开执行，禁止混改。**

### 轨道 A：逻辑与领域正确性（只修问题，不顺手重构）

按以下 **6 条本项目领域不变量** 逐文件、逐函数核查静默错误、崩溃、竞态、资源/FD 泄漏与安全边界：

1. **调用方身份与签名边界**：外部授权请求必须校验系统级调用身份（Android 14+ `launchedFromUid` / 系统内部 `mReferrer`）及非空签名；`onNewIntent` 拒绝复用且不中断当前活跃请求，拒绝时须回调新请求的 `listener` 防挂起；服务端每次按调用 UID 实时校验签名。
2. **授权状态机与并发不变量**：`AppRepoImpl` 写入由 `writeMutex` 串行化，锁内强制 `blocked => allowApi = false`；撤销/删除先写 Room 再清理 `clearDelegatedScopes`（清理异常只记日志不阻断落库）；隐式/自动拒绝（暂停总开关、白名单、`onPause`、`finish`）不得覆写已有授权记录。
3. **所有者变更保护（Fail-Closed）**：默认拦截第三方 `IDevicePolicyManager` 所有者转移/清除事务；核心事务反射不完整时 fail-closed 拦截。
4. **IPC / Binder 与主线程边界**：`CommandUserService` 输出必须低于 Binder 安全容量（单流 ≤ 64K 字符、最终 JSON ≤ 131,072 字符），读流超时/异常须显式提示不得静默返回空串；`deactivateOwner`、`getInitialData` 同步与权限授予循环均在 IO 线程执行并防并发重入；激活取消不得返回成功。
5. **系统状态恢复与隐藏 API 安全**：`UserSetupCompleteBypass` 写入前先恢复已有挂起记录，失败不覆写旧记录并中止激活；直接反射调用包装后的 `IDevicePolicyManager`，不修改进程共享 `DevicePolicyManager.mService` 单例；`forceUpdateUserSetupComplete` 缓存刷新失败仅记日志不阻断恢复；Shizuku 全链路异常兜底并监听 Binder/权限事件重试恢复。
6. **跨版本与既有有意差异边界**：`minSdk = 26`、`compileSdk = targetSdk = 37`，不引入 API < 26 兼容分支；严格保留既有有意跳过项（“授权前验证身份”不锁主界面、仅维护中英文、跳过拨号彩蛋、无通知 `DeviceAdminService` 替代 `DaemonService`、暂缓 Gradle/AGP/Kotlin/KSP/NDK 工具链升级）。

- **独立验证原则**：能编译、静态检查通过均不足以证明运行时正确；授权校验、生物识别、Shizuku 激活/恢复、停用与命令控制台等关键路径必须结合真机端到端验证或独立复现用例，未真机验证时必须显式注明验证边界。

### 轨道 B：工程整洁与结构收敛（独立于轨道 A 执行）

1. **职责归属与适度合并**：代码按上述目录归属放置；同职责、同依赖的小文件适度合并，不拆得过碎。
2. **冗余与残留**：清理无调用方死代码、废弃配置、无用导入与临时产物。
3. **合理复用**：跨模块真实复用（≥ 2 处）的逻辑收敛至 `data/common/util/` 或 `flutter_ui/lib/app_components.dart`，保持单一实现。
4. **旧兼容与过度防御**：不引入 `minSdk < 26` 历史兼容分支；不为推测性或罕见边界堆砌锁、重试、抽象与宽泛 `runCatching`。
5. **依赖单向**：保持 `ui -> data/server`、`flutter_ui -> api.dart -> DhizukuFlutterBridge -> data/server` 单向依赖，杜绝反向依赖与循环导入。

---

## 3. 多进程并行审查规范

- **何时开启**：全仓/多模块审查、上游版本大范围对照，或同时评估安全/UI/构建多维风险时。
- **拆分原则（写审分离）**：按互不重叠的目录或维度拆分 2–3 个只读子进程并行审查（如：① `server/` + `data/` + `command/` + `App.kt` + `AndroidManifest.xml`；② `ui/` + `flutter_ui/lib/`；③ `gradle/` + `.github/` + `docs/` + `res/`），确保无遗漏、无重叠。
- **汇总纪律**：主进程统一去重、核验真伪与冲突，仅采纳有代码证据的 P0/P1；禁止多进程同时修改同一文件；交叉审查最多 1–2 轮即收敛。

---

## 4. 三道验证门禁与 Git 规范

每批改动必须依次通过以下门禁，红灯禁止叠加下一批改动：

1. **静态检查门禁（本地）**：
   - Flutter Lint：`cd flutter_ui && flutter analyze`（遵循 `flutter_ui/analysis_options.yaml` 中的 `flutter_lints`）。
   - 格式与补丁检查：`git diff --check`。
   - Android Kotlin 编译：`./gradlew.bat :app:compileDebugKotlin :app:compileReleaseKotlin --no-daemon --no-configuration-cache`。
2. **构建与回归测试门禁**：
   - **本地完整 Release 构建**（前置：`local.properties` 已配 `sdk.dir`/`java.home`/`flutter.sdk`、锁定 NDK `28.2.13676358` 已安装、`flutter_ui/.android/local.properties` 有效）：`.\scripts\build-release.ps1`（覆盖 R8 混淆与 `lintVitalRelease`）。
   - **远程 CI**：`.github/workflows/build.yml`（push/PR 自动构建 Debug ARM64 APK）。
   - 能自动复现的 P0/P1 修复同步补 1 条最小回归测试；同一核心链路连续多轮出 Bug 时，停止静态找茬，优先补齐该链路测试。
3. **独立结果验证**：
   - 真机冒烟：`adb install -r app\build\outputs\apk\release\app-release.apk` 后启动 `com.rosan.dhizuku/.ui.activity.SettingsActivity`，检查 `logcat *:E` 无崩溃，并按改动范围手测第三方授权、生物识别、命令控制台、账号冻结或许可证页；无真机连接时必须在报告中明确写出未覆盖边界。

- **Git 分批提交与收尾**：
  - 每次独立功能/缺陷修复或累计 5–8 个文件且门禁全绿即做一次语义清晰的提交；**仅在用户明确要求时执行 `git commit`、`git push` 或打 tag 发布**，推送前核对分支与远端（`origin` = `starrynight168/Dhizuku`）。
  - 任务结束前清理临时脚本、日志与中间产物，确认 `local.properties`、`keystore/`、APK 未被误追踪，保持 `git status` 干净。

---

## 5. 缺陷分级与硬停手线

- **P0 / P1（必修，必须有代码证据）**：构建/静态检查/冒烟失败、必现崩溃、授权/签名/所有者安全边界漏洞、明确可达的并发数据损坏、状态恢复卡死或资源/Binder 溢出。
- **P2（默认只记录不改）**：纯静态推测的极端边界、未复现的假设性风险、日志级别/代码风格偏好；不为此增加锁、重试、抽象或冗余测试。
- **硬停手标准**：三道门禁全绿 + 本轮已证实 P0/P1 清零 + `git status` 干净 → **立即冻结基线并结束本轮审查**，不再无限全仓找茬。

---

## 规则来源说明

- **继承自既有文档**：
  - `AGENTS.md`：本机 `local.properties` 约束、Release 统一构建脚本 `.\scripts\build-release.ps1`、锁定 NDK 检查与 Flutter 模块刷新要求。
  - `docs/UPSTREAM_SYNC_GUIDE.md`：Fork 维护模式、正式 Release 基线（`v2.13.1` / `aae5b6b`）、不直接全量 merge、避免为推测性风险堆砌锁/重试/抽象、仅按用户要求提交/推送。
  - `docs/UPSTREAM_MERGE_STATUS_2.13.md`：已移植项与既有有意跳过项（不锁主界面生物识别、中英文、跳过彩蛋、无通知 `DeviceAdminService`、`minSdk = 26`、暂缓工具链升级）。
  - `flutter_ui/analysis_options.yaml` 与 `.gitignore`：`flutter_lints` 静态规则及本机配置/密钥/构建产物忽略范围。
- **按本项目用途补充归纳**：
  - 第 1 节目录归属与冻结区划分（`prism_ui`、`.android`、`hidden-api`、`fastlane`）。
  - 第 2 节 6 条 Android Device Owner / Shizuku / Flutter 混合架构领域不变量（调用方身份校验、`blocked => allowApi=false` 并发不变量、隐式拒绝不落库、Binder 载荷限流、不篡改共享 `DevicePolicyManager.mService`、主线程防阻塞 IPC）及双轨道/三层审查机制。
  - 第 3–5 节多进程只读拆分规范、三道门禁具体命令组合与硬停手线。
