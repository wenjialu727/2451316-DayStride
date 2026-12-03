import CryptoKit
import DayStrideCore
import Foundation
import Observation

/// App 组装层：解析存储、构造打卡服务与陪伴引擎，并暴露今日状态。
@MainActor
@Observable
public final class AppEnvironment {
    public let checkIns: any CheckInStore
    public let plans: any HabitPlanStore
    public let photos: any PhotoStore
    public let service: CheckInService
    public let companion: CompanionEngine
    public let bootstrapper: PlanBootstrapper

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

        if let fileBundle = Self.makeFileStores(baseDirectory: baseDirectory) {
            bundle = fileBundle
        } else {
            notice = "本地存储初始化失败，本次数据仅存在内存中"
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
        self.startupNotice = notice
        refresh()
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

    /// 为某个计划单元打卡（可带说明与照片）；失败时给出中文提示。
    public func checkIn(unitId: UUID, text: String = "完成", photoData: Data? = nil) {
        do {
            _ = try service.record(
                CheckInDraft(
                    habitId: unitId,
                    date: Date(),
                    text: text,
                    photoData: photoData,
                    category: nil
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
