# Proposal: daystride-cloud-ai

## Why

四层 provider 抽象（`CompanionProvider` / `CompanionEngine` / `CloudCompanionProvider` / `URLSessionTransport`）已交付并单测覆盖，但 App 侧始终 `providers: []`：没有任何输入入口可以给云端密钥，`CloudCompanionProvider` 在生产代码中从未被构造，陪伴页也无法告诉用户本条回复来自哪一层。

## What Changes

- 新增 `CloudProviderFactory`：校验密钥、endpoint（必须 https）、model 合法性后构造 `CloudCompanionProvider`；只做构造，不发请求、不打印。
- 新增 `KeychainSecretStore`（App）：把密钥存入本机钥匙串（`kSecClassGenericPassword`，不同步），提供保存、读取、清除。
- `AppEnvironment`：`companion` 由 `let` 改为可重建，新增 `cloudKeyPresent` 与 `rebuildCompanion(apiKey:)`，并新增 `saveCloudKey(_:)` / `clearCloudKey()`。
- 设置页新增「云端陪伴」分区：密钥输入、保存并启用、关闭开关与当前状态说明。
- 陪伴页：每条回复气泡下方标注来源层，空态文案随密钥状态变化。

## Impact

- 受影响能力：新增 `daystride-cloud-ai`。
- 受影响代码：`Sources/DayStrideCore/Network/CloudProviderFactory.swift`、`Tests/DayStrideCoreTests/CloudProviderFactoryTests.swift`、`App/KeychainSecretStore.swift`（新增）、`App/AppEnvironment.swift`、`App/Views/SettingsView.swift`、`App/Views/CompanionView.swift`（修改）。
- 安全：密钥只存本机钥匙串，不入仓库、不入 Info.plist、不打印；无密钥时行为与上一批一致（模板兜底）。
- 不受影响：其余 Core 文件、既有测试、`Package.swift`、`project.yml`、CI 工作流、其余视图。
