import Foundation

/// 在 `CheckInStore` 之上叠加删除能力的子协议；不改动既有协议。
public protocol MutableCheckInStore: CheckInStore {
    func remove(id: UUID) throws
}

/// 打卡编排服务：把计划、打卡与照片串成一个同步用例层。
public final class CheckInService: @unchecked Sendable {
    private let checkIns: any CheckInStore
    private let plans: any HabitPlanStore
    private let photos: any PhotoStore
    private let calendar: Calendar

    public init(
        checkIns: any CheckInStore,
        plans: any HabitPlanStore,
        photos: any PhotoStore,
        calendar: Calendar = .current
    ) {
        self.checkIns = checkIns
        self.plans = plans
        self.photos = photos
        self.calendar = calendar
    }

    /// 写入打卡：同日同习惯幂等；带照片时先写照片，追加失败则回滚照片。
    public func record(_ draft: CheckInDraft) throws -> CheckInResult {
        let sameDay = checkIns.checkIns(onDay: draft.date, calendar: calendar)
        if let existing = sameDay.first(where: { $0.habitId == draft.habitId }) {
            return CheckInResult(
                checkIn: existing,
                wasCreated: false,
                photoFilename: existing.photoReference
            )
        }

        var savedPhoto: PhotoRecord?
        if let photoData = draft.photoData, !photoData.isEmpty {
            savedPhoto = try photos.save(data: photoData, createdAt: draft.date)
        }

        let checkIn = CheckIn(
            habitId: draft.habitId,
            date: draft.date,
            text: draft.text,
            photoReference: savedPhoto?.filename,
            category: draft.category,
            sceneTag: draft.sceneTag,
            ocrExcerpt: draft.ocrExcerpt
        )

        do {
            try checkIns.append(checkIn)
        } catch {
            if let savedPhoto = savedPhoto {
                do {
                    try photos.delete(filename: savedPhoto.filename)
                } catch PhotoStoreError.ioFailure {
                    throw PhotoStoreError.ioFailure
                } catch {
                    // notFound 视为已删除，吞掉。
                }
            }
            throw error
        }

        return CheckInResult(
            checkIn: checkIn,
            wasCreated: true,
            photoFilename: savedPhoto?.filename
        )
    }

    /// 撤回某日某习惯的全部打卡：先删照片再删记录；无打卡返回 false。
    public func undo(habitId: UUID, on day: Date, in store: any MutableCheckInStore) throws -> Bool {
        let matches = store.checkIns(onDay: day, calendar: calendar).filter { $0.habitId == habitId }
        guard !matches.isEmpty else { return false }

        for checkIn in matches {
            guard let filename = checkIn.photoReference else { continue }
            do {
                try photos.delete(filename: filename)
            } catch PhotoStoreError.ioFailure {
                throw PhotoStoreError.ioFailure
            } catch {
                // notFound 视为已删除，继续删记录。
            }
        }

        for checkIn in matches {
            try store.remove(id: checkIn.id)
        }
        return true
    }

    /// 当日概览：按计划顺序逐单元投影，不排序、不算完成度。
    public func overview(on day: Date) -> [TodayOverviewItem] {
        guard let plan = plans.plan(forDay: day, calendar: calendar), !plan.isEmpty else {
            return []
        }
        let sameDay = checkIns.checkIns(onDay: day, calendar: calendar)
        return plan.map { unit in
            let matched = sameDay.first { $0.habitId == unit.id }
            return TodayOverviewItem(
                unit: unit,
                checkIn: matched,
                photoFilename: matched?.photoReference
            )
        }
    }

    /// 当日计划单元数与已打卡单元数，仅用于 UI 展示。
    public func recordCount(on day: Date) -> (total: Int, checkedIn: Int) {
        guard let plan = plans.plan(forDay: day, calendar: calendar), !plan.isEmpty else {
            return (0, 0)
        }
        let plannedIds = Set(plan.map { $0.id })
        let sameDay = checkIns.checkIns(onDay: day, calendar: calendar)
        let checkedIds = Set(sameDay.map { $0.habitId }).intersection(plannedIds)
        return (plan.count, checkedIds.count)
    }
}
