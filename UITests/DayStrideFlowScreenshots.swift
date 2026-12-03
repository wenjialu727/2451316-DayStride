import XCTest

/// 端到端旅程截图：一次跑完产品所有可操作流程，每个关键状态截一张图。
final class DayStrideFlowScreenshots: XCTestCase {

    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["--uitest-reset", "--uitest-seed-plan"]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20))
    }

    func testCaptureAllFlows() throws {
        // 1. 今日页：日期进度、今日活动、AR 入口（模拟器禁用）、今日计划三条
        capture("01-today")

        // 2. 计划编辑：空表单 → 填写 → 加入 → 关闭
        app.buttons["today-edit-plan"].tap()
        XCTAssertTrue(app.textFields["plan-subject"].waitForExistence(timeout: 10))
        capture("02-plan-editor-empty")

        let subject = app.textFields["plan-subject"]
        subject.tap()
        subject.typeText("统计学")
        capture("03-plan-editor-filled")

        app.buttons["plan-add"].tap()
        capture("04-plan-editor-added")

        app.buttons["完成"].tap()
        XCTAssertTrue(app.buttons["today-checkin"].waitForExistence(timeout: 10))
        capture("05-today-after-plan-edit")

        // 3. 打卡：表单 → 写备注 → 保存
        app.buttons["today-checkin"].firstMatch.tap()
        XCTAssertTrue(app.textFields["checkin-note"].waitForExistence(timeout: 10))
        capture("06-checkin-sheet")

        let note = app.textFields["checkin-note"]
        note.tap()
        note.typeText("第三章刷完，错题重做一遍")
        capture("07-checkin-filled")

        app.buttons["checkin-save"].tap()
        sleep(1)
        capture("08-today-after-checkin")

        // 4. 记录页与打卡详情
        app.tabBars.buttons["记录"].tap()
        sleep(1)
        capture("09-history")

        app.staticTexts["编译原理"].firstMatch.tap()
        sleep(1)
        capture("10-history-detail")

        app.buttons["完成"].tap()

        // 5. 复盘页
        app.tabBars.buttons["复盘"].tap()
        sleep(1)
        capture("11-review")

        // 6. 设置页：云端陪伴入口与密钥输入
        app.tabBars.buttons["设置"].tap()
        sleep(1)
        capture("12-settings")

        // 7. 陪伴页：空态 → 发一句 → 等回复（键盘会盖住 tab 栏，放最后一步）
        app.tabBars.buttons["陪伴"].tap()
        sleep(1)
        capture("13-companion-empty")

        let input = app.textFields["companion-input"].exists
            ? app.textFields["companion-input"]
            : app.textViews["companion-input"]
        input.tap()
        input.typeText("今天有点累")
        app.buttons["companion-send"].tap()
        sleep(3)
        capture("14-companion-reply")
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
