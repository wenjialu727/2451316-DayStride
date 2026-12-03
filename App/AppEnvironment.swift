import CryptoKit
import DayStrideCore
import Foundation
import Observation
import UIKit

/// App 组装层：解析存储、构造打卡服务与陪伴引擎，并暴露今日状态。
@MainActor
@Observable
public final class AppEnvironment {
    public let checkIns: any CheckInStore
    public let plans: any HabitPlanStore
    public let photos: any PhotoStore
    public let service: CheckInService
    public private(set) var companion: CompanionEngine
    public let bootstrapper: PlanBootstrapper
    public let motion: any MotionProviding

    /// 由运动快照折算出的今日摘要；读不到时为 nil。
    public private(set) var motionSummary: MotionSummary?

    /// 本机钥匙串中是否存有非空的云端密钥。
    public private(set) var cloudKeyPresent: Bool

    /// 初始化降级时给用户看的说明，正常为 nil。
    public private(set) var startupNotice: String?
    public private(set) var todayItems: [TodayOverviewItem] = []
    public private(set) var todayTotal: Int = 0
    public private(set) var todayCheckedIn: Int = 0
    public private(set) var weekStats: [SubjectStat] = []
    public private(set) var streakDays: Int = 0
    public private(set) var weeklyReview: WeeklyReview?

    private struct StoreBundle {
        let checkIns: any CheckInStore
        let plans: any HabitPlanStore
        let photos: any PhotoStore
    }

    public init() {
        let baseDirectory = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DayStride", isDirectory: true)
        try? FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)

        let bundle: StoreBundle
        var notice: String?

        let isUITest = ProcessInfo.processInfo.arguments.contains("--uitest-reset")
        if !isUITest, let fileBundle = Self.makeFileStores(baseDirectory: baseDirectory) {
            bundle = fileBundle
        } else {
            if !isUITest {
                notice = "本地存储初始化失败，本次数据仅存在内存中"
            }
            bundle = Self.makeMemoryStores()
        }

        self.checkIns = bundle.checkIns
        self.plans = bundle.plans
        self.photos = bundle.photos
        self.service = CheckInService(
            checkIns: bundle.checkIns,
            plans: bundle.plans,
            photos: bundle.photos
        )
        self.companion = CompanionEngine(providers: [], fallback: TemplateFallbackProvider())
        self.bootstrapper = PlanBootstrapper(plans: bundle.plans)
        self.motion = CoreMotionProvider()
        let storedKey = KeychainSecretStore.load()
        self.cloudKeyPresent = !(storedKey?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
        self.startupNotice = notice
        refresh()
        rebuildCompanion(apiKey: storedKey)

        if ProcessInfo.processInfo.arguments.contains("--uitest-seed-plan") {
            plans.setPlan(
                [
                    HabitUnit(subject: "编译原理", timeSlot: "上午", intensity: 60),
                    HabitUnit(subject: "最优化", timeSlot: "下午", intensity: 30),
                    HabitUnit(subject: "分布式系统", timeSlot: "晚上", intensity: 30)
                ],
                forDay: Date()
            )
            refresh()
        }
    }

    private static func makeFileStores(baseDirectory: URL) -> StoreBundle? {
        do {
            let checkIns = try JSONFileCheckInStore(
                fileURL: baseDirectory.appendingPathComponent("check-ins.json")
            )
            let plans = try JSONFileHabitPlanStore(
                fileURL: baseDirectory.appendingPathComponent("plans.json")
            )
            let photos = try FilePhotoStore(
                directory: baseDirectory.appendingPathComponent("photos", isDirectory: true)
            )
            return StoreBundle(checkIns: checkIns, plans: plans, photos: photos)
        } catch {
            return nil
        }
    }

    private static func makeMemoryStores() -> StoreBundle {
        let temporaryPhotos = FileManager.default.temporaryDirectory
            .appendingPathComponent("DayStridePhotos-\(UUID().uuidString)", isDirectory: true)
        let photos: any PhotoStore
        if let filePhotos = try? FilePhotoStore(directory: temporaryPhotos) {
            photos = filePhotos
        } else {
            photos = InMemoryPhotoStore()
        }
        return StoreBundle(
            checkIns: InMemoryCheckInStore(),
            plans: InMemoryHabitPlanStore(),
            photos: photos
        )
    }

    /// 重算今日概览与计数，并同步刷新复盘状态。
    public func refresh() {
        let today = Date()
        todayItems = service.overview(on: today)
        let count = service.recordCount(on: today)
        todayTotal = count.total
        todayCheckedIn = count.checkedIn
        refreshReview()
    }

    /// 重算近 7 天按科目统计、连续天数与周复盘；不写 `startupNotice`。
    public func refreshReview() {
        let today = Date()
        weekStats = WeekStatsBuilder.subjectStats(plans: plans, checkIns: checkIns, endingOn: today)
        streakDays = StreakCalculator.streak(endingOn: today, checkIns: checkIns.allCheckIns())
        weeklyReview = WeeklyReviewComposer.compose(subjectStats: weekStats, streakDays: streakDays)
    }

    /// 按周复盘建议调整今日计划强度；只改 intensity，不改科目与时段。
    public func applySuggestedIntensityToToday() {
        let today = Date()
        guard let todayPlan = plans.plan(forDay: today), !todayPlan.isEmpty else {
            startupNotice = "今天还没有计划，无法调整"
            return
        }
        let adjusted = PlanAdjuster.adjust(plan: todayPlan, stats: weekStats)
        plans.setPlan(adjusted, forDay: today)
        refresh()
        refreshReview()
        startupNotice = "已按本周复盘调整今日强度"
    }

    /// 给今日计划追加（或按 id 替换）一条单元；科目为空时不写、只给提示。
    public func addTodayUnit(subject: String, timeSlot: String, intensity: Int) {
        guard let subject = PlanEditing.sanitizedSubject(subject) else {
            startupNotice = "先填写科目再加进计划"
            return
        }
        let today = Date()
        let unit = HabitUnit(
            subject: subject,
            timeSlot: PlanEditing.sanitizedTimeSlot(timeSlot),
            intensity: PlanEditing.clampedIntensity(intensity)
        )
        let current = plans.plan(forDay: today) ?? []
        plans.setPlan(PlanEditing.upserting(unit, into: current), forDay: today)
        refresh()
    }

    /// 从今日计划里移除一条单元；只剩最后一条时也允许删空。
    public func removeTodayUnit(id: UUID) {
        let today = Date()
        guard let current = plans.plan(forDay: today) else { return }
        plans.setPlan(PlanEditing.removing(id: id, from: current), forDay: today)
        refresh()
    }

    /// 组装历史页需要的按天计划，再交给 Core 整理成按天倒序的记录。
    public func historyDays(limit: Int = CheckInHistoryBuilder.defaultLimit) -> [CheckInHistoryDay] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var plansByDay: [Date: [HabitUnit]] = [:]
        for offset in 0..<limit {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            if let units = plans.plan(forDay: day, calendar: calendar) {
                plansByDay[day] = units
            }
        }
        return CheckInHistoryBuilder.build(
            checkIns: checkIns.allCheckIns(),
            plansByDay: plansByDay,
            calendar: calendar,
            limit: limit
        )
    }

    /// 读盘 + 按目标像素解码缩略图；命中缓存时不再读盘。
    public func photoThumbnail(for filename: String, pointSize: CGFloat, scale: CGFloat) -> UIImage? {
        let pixelSize = ThumbnailSizing.maxPixelSize(pointSize: pointSize, scale: scale)
        if let cached = PhotoThumbnailCache.cachedImage(for: filename, maxPixelSize: pixelSize) {
            return cached
        }
        guard let data = photoData(for: filename) else { return nil }
        return PhotoThumbnailCache.image(for: filename, data: data, maxPixelSize: pixelSize)
    }

    /// 为某个计划单元打卡（可带说明与照片）；失败时给出中文提示。
    public func checkIn(
        unitId: UUID,
        text: String = "完成",
        photoData: Data? = nil,
        sceneTag: String? = nil,
        ocrExcerpt: String? = nil
    ) {
        do {
            _ = try service.record(
                CheckInDraft(
                    habitId: unitId,
                    date: Date(),
                    text: text,
                    photoData: photoData,
                    category: nil,
                    sceneTag: sceneTag,
                    ocrExcerpt: ocrExcerpt
                )
            )
            refresh()
        } catch {
            startupNotice = "打卡没有保存成功，请稍后再试"
        }
    }

    /// 读取打卡照片字节；读取失败返回 nil，不抛错、不写提示。
    public func photoData(for filename: String) -> Data? {
        try? photos.load(filename: filename)
    }

    /// 读取今日运动快照并折算为摘要；读不到时摘要为 nil。
    public func loadMotion() async {
        let snapshot = await motion.todaySnapshot()
        motionSummary = snapshot.map { MotionSummarizer.summarize($0) }
    }

    /// 保存并启用云端密钥；空输入等价于关闭云端陪伴。
    public func saveCloudKey(_ raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            clearCloudKey()
            return
        }
        guard KeychainSecretStore.save(trimmed) else {
            startupNotice = "密钥保存失败，请稍后再试"
            return
        }
        cloudKeyPresent = true
        rebuildCompanion(apiKey: trimmed)
        startupNotice = "云端陪伴已启用"
    }

    /// 关闭云端陪伴：清除密钥并退回模板兜底。
    public func clearCloudKey() {
        _ = KeychainSecretStore.clear()
        cloudKeyPresent = false
        rebuildCompanion(apiKey: nil)
        startupNotice = "已关闭云端陪伴"
    }

    /// 按当前密钥重建陪伴引擎；无密钥时保持 providers 为空，模板兜底不变。
    private func rebuildCompanion(apiKey: String?) {
        var providers: [any CompanionProvider] = []
        if let apiKey, let provider = CloudProviderFactory.makeProvider(apiKey: apiKey) {
            providers.append(provider)
        }
        companion = CompanionEngine(providers: providers, fallback: TemplateFallbackProvider())
    }

    /// 生成本周默认计划：写入成功的天数决定提示文案。
    public func bootstrapDefaultPlan() {
        let days = bootstrapper.bootstrap(from: Date())
        refresh()
        if days > 0 {
            startupNotice = "已生成本周计划 \(days) 天"
        } else {
            startupNotice = "本周计划已存在，未覆盖"
        }
    }
}

/// 最后的兜底：全部文件存储不可用时的内存照片库。
final class InMemoryPhotoStore: PhotoStore, @unchecked Sendable {
    private var files: [String: Data] = [:]
    private var records: [PhotoRecord] = []

    func save(data: Data, createdAt: Date) throws -> PhotoRecord {
        guard !data.isEmpty else { throw PhotoStoreError.emptyData }
        let hash = Self.contentHash(data)
        if let existing = records.first(where: { $0.contentHash == hash }) {
            return existing
        }
        let filename = "\(UUID().uuidString).jpg"
        let record = PhotoRecord(
            filename: filename,
            createdAt: createdAt,
            byteSize: data.count,
            contentHash: hash
        )
        files[filename] = data
        records.append(record)
        return record
    }

    func load(filename: String) throws -> Data {
        guard let data = files[filename] else { throw PhotoStoreError.notFound }
        return data
    }

    func allRecords() -> [PhotoRecord] {
        records.sorted { lhs, rhs in
            if lhs.createdAt != rhs.createdAt {
                return lhs.createdAt < rhs.createdAt
            }
            return lhs.filename < rhs.filename
        }
    }

    func delete(filename: String) throws {
        guard files[filename] != nil else { throw PhotoStoreError.notFound }
        files[filename] = nil
        records.removeAll { $0.filename == filename }
    }

    private static func contentHash(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}
