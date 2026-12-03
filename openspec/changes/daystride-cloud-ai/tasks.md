# Tasks: daystride-cloud-ai

## 1. Core：provider 工厂

- [x] 1.1 新增 `Sources/DayStrideCore/Network/CloudProviderFactory.swift`：`defaultEndpointString`、`defaultModel`
- [x] 1.2 `makeProvider(apiKey:endpointString:model:transport:)`：密钥空、endpoint 非 https 或不可解析、model 空均返回 nil
- [x] 1.3 不做连通性测试、不打印、不持久化错误

## 2. 单元测试

- [x] 2.1 新增 `Tests/DayStrideCoreTests/CloudProviderFactoryTests.swift`（7 条）：空密钥、空白密钥、非法 URL、非 https、空 model、合法输入 layer、桩传输收到的请求
- [x] 2.2 自建 `RecordingTransport: HTTPTransport` 记录请求并返回 OpenAI 兼容 JSON
- [x] 2.3 不断言真实网络，不打印密钥全文

## 3. App：钥匙串

- [x] 3.1 新增 `App/KeychainSecretStore.swift`：`save` / `load` / `clear`，service 固定、不同步、不打印

## 4. App：环境与视图

- [x] 4.1 `AppEnvironment.companion` 改为 `private(set) var`，新增 `cloudKeyPresent`、`rebuildCompanion(apiKey:)`、`saveCloudKey(_:)`、`clearCloudKey()`
- [x] 4.2 设置页新增「云端陪伴」分区：说明、`SecureField`、保存并启用、状态与关闭按钮
- [x] 4.3 陪伴页回复气泡显示来源层，空态文案随密钥状态变化

## 5. 验证

- [x] 5.1 `npx --no-install openspec validate daystride-cloud-ai --strict`
- [x] 5.2 `npx --no-install openspec validate --all --strict`（12 passed）
- [ ] 5.3 `swift test`：本机 Windows 无 Swift 工具链，未验证，由 CI `swiftpm` job 执行
- [ ] 5.4 `xcodebuild`：本机无 Xcode，未验证，由 CI `app` job 执行
