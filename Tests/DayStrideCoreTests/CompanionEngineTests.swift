import XCTest
@testable import DayStrideCore

/// 可配置的 provider 桩：返回成功值 / 抛错 / 延迟，并记录调用次数。
final class StubProvider: CompanionProvider, @unchecked Sendable {
    let layer: ProviderLayer

    private let result: Result<CompanionReply, ProviderError>
    private let delayNanoseconds: UInt64
    private let lock = NSLock()
    private var count = 0

    var callCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return count
    }

    init(
        layer: ProviderLayer,
        result: Result<CompanionReply, ProviderError>,
        delayNanoseconds: UInt64 = 0
    ) {
        self.layer = layer
        self.result = result
        self.delayNanoseconds = delayNanoseconds
    }

    /// 同步加锁自增：NSLock 的 lock/unlock 标有 noasync，不能直接在异步方法里调用。
    private func incrementCount() {
        lock.lock()
        count += 1
        lock.unlock()
    }

    func respond(to context: CompanionContext, userMessage: String) async throws -> CompanionReply {
        incrementCount()
        if delayNanoseconds > 0 {
            try await Task.sleep(nanoseconds: delayNanoseconds)
        }
        return try result.get()
    }
}

/// CompanionEngine：顺序尝试、空白失败、fallback 降级、常量兜底、永不 throw。
final class CompanionEngineTests: XCTestCase {

    private func makeContext(rate: Double? = 1.0) -> CompanionContext {
        CompanionContext(
            todayCompletionRate: rate,
            streakDays: 3,
            plannedUnitCount: 2,
            checkedInUnitCount: 2,
            recentSubjects: ["数学", "英语"]
        )
    }

    private func reply(_ text: String, layer: ProviderLayer = .classifier) -> CompanionReply {
        CompanionReply(text: text, layer: layer, isFallback: false)
    }

    // 1. 首个 provider 成功时直接返回，后续 provider 不被调用
    func testFirstProviderSuccessShortCircuits() async {
        let first = StubProvider(layer: .classifier, result: .success(reply("第一条回复")))
        let second = StubProvider(layer: .cloud, result: .success(reply("第二条回复", layer: .cloud)))
        let engine = CompanionEngine(providers: [first, second], fallback: TemplateFallbackProvider())

        let result = await engine.reply(to: makeContext(), userMessage: "你好")

        XCTAssertEqual(result.text, "第一条回复")
        XCTAssertEqual(first.callCount, 1)
        XCTAssertEqual(second.callCount, 0)
    }

    // 2. 首个抛 unavailable 时跳到第二个 provider
    func testThrowingProviderFallsThrough() async {
        let first = StubProvider(layer: .classifier, result: .failure(.unavailable))
        let second = StubProvider(layer: .cloud, result: .success(reply("云端回复", layer: .cloud)))
        let engine = CompanionEngine(providers: [first, second], fallback: TemplateFallbackProvider())

        let result = await engine.reply(to: makeContext(), userMessage: "你好")

        XCTAssertEqual(result.text, "云端回复")
        XCTAssertEqual(first.callCount, 1)
        XCTAssertEqual(second.callCount, 1)
    }

    // 3. 首个返回空白文本（全空格）视为失败并跳下一个
    func testBlankTextIsTreatedAsFailure() async {
        let first = StubProvider(layer: .classifier, result: .success(reply("   ")))
        let second = StubProvider(layer: .onDevice, result: .success(reply("端侧回复", layer: .onDevice)))
        let engine = CompanionEngine(providers: [first, second], fallback: TemplateFallbackProvider())

        let result = await engine.reply(to: makeContext(), userMessage: "你好")

        XCTAssertEqual(result.text, "端侧回复")
        XCTAssertEqual(second.callCount, 1)
    }

    // 4. 全部 provider 失败时返回 fallback 的回复
    func testAllProvidersFailUsesFallback() async {
        let first = StubProvider(layer: .classifier, result: .failure(.timeout))
        let second = StubProvider(layer: .cloud, result: .success(reply("  \n")))
        let fallback = StubProvider(
            layer: .template,
            result: .success(CompanionReply(text: "兜底回复", layer: .template, isFallback: true))
        )
        let engine = CompanionEngine(providers: [first, second], fallback: fallback)

        let result = await engine.reply(to: makeContext(), userMessage: "你好")

        XCTAssertEqual(result.text, "兜底回复")
        XCTAssertTrue(result.isFallback)
        XCTAssertEqual(fallback.callCount, 1)
    }

    // 5. fallback 也失败时返回常量兜底文案
    func testFallbackFailureReturnsConstant() async {
        let first = StubProvider(layer: .classifier, result: .failure(.unavailable))
        let fallback = StubProvider(layer: .template, result: .failure(.unavailable))
        let engine = CompanionEngine(providers: [first], fallback: fallback)

        let result = await engine.reply(to: makeContext(), userMessage: "你好")

        XCTAssertEqual(result.text, "今天先把最小的一件事做完就好。")
        XCTAssertEqual(result.layer, .template)
        XCTAssertTrue(result.isFallback)
    }

    // 6. CompanionEngine.reply 在任何情况下都不 throw（含 providers 为空数组）
    func testReplyNeverThrows() async {
        let emptyEngine = CompanionEngine(providers: [], fallback: StubProvider(layer: .template, result: .failure(.timeout)))
        let emptyResult = await emptyEngine.reply(to: makeContext(rate: nil), userMessage: "你好")
        XCTAssertFalse(emptyResult.text.isEmpty)

        let throwingEngine = CompanionEngine(
            providers: [
                StubProvider(layer: .classifier, result: .failure(.unavailable)),
                StubProvider(layer: .cloud, result: .failure(.timeout))
            ],
            fallback: StubProvider(layer: .template, result: .failure(.unavailable))
        )
        let throwingResult = await throwingEngine.reply(to: makeContext(), userMessage: "   ")
        XCTAssertEqual(throwingResult.text, "今天先把最小的一件事做完就好。")
    }
}
