# Design: daystride-ar-ring

## Context

App 已有存储、打卡、复盘、照片、云端陪伴与 CoreMotion 传感器。Core 在 macOS 上编译（`swiftpm` job），App 由 `app` job 用模拟器构建，模拟器不能真跑 AR。

## Decisions

### 1. 几何计算留在 Core，便于单测

`RingGeometry.segments(planned:completed:gapFraction:)` 与 `overallFraction(planned:completed:)` 是纯函数：输入两个整数，输出扇区数组与 0...1 的比例。

理由：一张圆环好不好看取决于扇区是否首尾相接、间隙是否均匀、最后一个扇区是否越界，这些都是可以用 `XCTAssertLessThan` 断言的事实。放进 App 层就只能靠看屏幕判断，而屏幕我们只有模拟器。

### 2. App 只做渲染胶水

`WeeklyRingARView` 里没有几何算术：扇区来自 Core，App 把每个扇区的中点角度换算成位置与朝向，挂到实体上。

理由：角度换算是 8 行代码，几何是边界条件；把边界条件锁在 Core，App 越薄越好。

### 3. 用 AnchorEntity(plane:) 自动落地，不手写射线检测

`AnchorEntity(plane: .horizontal, minimumBounds: [0.2, 0.2])` 交给 RealityKit 自己匹配平面锚点，`minimumBounds` 过滤掉过小的平面。

理由：手写 `session.raycast` 需要处理查询时机、命中过滤、失败重试与拖拽调整，是另一个批次的量级；本批只要「环出现并能放下」，自动锚点足够。代价是放置位置不可控，用户需要移动手机找平面。

### 4. 扇区用方块拼环，不自绘网格

每个扇区是一个 `MeshResource.generateBox(width: 0.03, height: 0.012, depth: 0.02)`，按半径 0.12 沿圆周摆放。

理由：`generateBox` 是现成 API，不需要构造顶点数组与法线；统一尺寸的方块天然形成「刻度环」的观感，已填/未填用颜色区分即可。代价是扇区宽度不随比例变化（视觉上所有扇区一样宽），这与「等分」的语义一致。

## Risks

- 模拟器没有 ARC 相机与真实平面，无法验证 AR 效果；本批只能证明代码编译通过，落地效果必须在 SE2 真机确认。
- 弱纹理桌面（纯白桌、玻璃桌）平面检测容易失败，环不会出现；文案已经提示用户「慢慢移动」，但不保证成功。
- `planned` 为 0 时必须禁用入口：`segments` 返回空数组，`ringEntity` 只返回空 `Entity`，用户会看到一个什么都没有的 AR 场景。入口按钮已加 `.disabled(weekPlanned == 0)` 并给出替代文案。
