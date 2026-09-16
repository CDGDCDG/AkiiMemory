//
//  MemoDetailView.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/12/26.
//

import SwiftUI
import EventKit
import SwiftData

// MARK: - 主视图：Memo 详情页
struct MemoDetailView: View {
    @Bindable var item: RecognizedItem
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    // 全部记忆（用于「相关记忆」智能关联）
    @Query(sort: \RecognizedItem.date, order: .reverse) private var allItems: [RecognizedItem]

    // 日程状态
    @State private var extractedEvents: [ExtractedEvent] = []
    @State private var showCalendarAlert = false
    @State private var alertMessage = ""
    @State private var relatedItemToShow: RecognizedItem?
    private let eventStore = EKEventStore()

    // MARK: - 相关记忆（小布记忆式智能联想）
    private var relatedItems: [RecognizedItem] {
        let related = allItems
            .filter { $0.id != item.id }
            .compactMap { candidate -> (RecognizedItem, Int)? in
                let score = relevanceScore(between: item, and: candidate)
                return score > 0 ? (candidate, score) : nil
            }
            .sorted { $0.1 > $1.1 }
            .prefix(3)
            .map { $0.0 }
        return related
    }

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 0) {

                    // MARK: - 1. 视差伸缩头部 (Parallax Header)
                    GeometryReader { proxy in
                        let minY = proxy.frame(in: .named("SCROLL")).minY
                        // 下拉时图片高度增加，实现弹簧效果
                        let height = size.height * 0.45 + (minY > 0 ? minY : 0)

                        if let data = item.imageData, let uiImage = UIImage(data: data) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: size.width, height: height)
                                .clipped()
                                .offset(y: minY > 0 ? -minY : 0) // 保持置顶
                        } else {
                            // 无图时的占位背景
                            ZStack {
                                LinearGradient(colors: [.blue.opacity(0.3), .purple.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing)
                                Image(systemName: "photo.on.rectangle.angled")
                                    .font(.system(size: 60))
                                    .foregroundStyle(.white.opacity(0.5))
                            }
                            .frame(width: size.width, height: height)
                            .offset(y: minY > 0 ? -minY : 0)
                        }
                    }
                    .frame(height: size.height * 0.45) // 默认占据屏幕 45% 高度

                    // MARK: - 2. 智能详情卡片
                    VStack(alignment: .leading, spacing: 24) {

                        // 顶部小把手 (视觉提示)
                        HStack {
                            Spacer()
                            Capsule().fill(Color.secondary.opacity(0.2)).frame(width: 40, height: 5)
                            Spacer()
                        }
                        .padding(.top, 12)

                        // 2.1 标题区：简练精干
                        VStack(alignment: .leading, spacing: 10) {
                            Text(item.title)
                                .font(.system(size: 28, weight: .heavy, design: .rounded)) // 大字重
                                .foregroundStyle(.primary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)

                            // 元数据行
                            HStack(spacing: 8) {
                                Label(item.date.formatted(date: .long, time: .shortened), systemImage: "clock")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)

                                Spacer()

                                // 类型标签
                                Text(item.type.rawValue)
                                    .font(.caption.bold())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(typeColor(for: item.type).opacity(0.12))
                                    .foregroundStyle(typeColor(for: item.type))
                                    .cornerRadius(6)
                            }
                        }

                        Divider()

                        // 2.2 特殊组件：取件码
                        if item.type == .pickupCode {
                            PickupCodeBlock(code: extractCode(from: item.title) ?? extractCode(from: item.content) ?? item.title)
                        }

                        // 2.3 智能日程入口 (识别出的时间)
                        if !extractedEvents.isEmpty {
                            CalendarEventsBlock(events: extractedEvents, onAdd: addToCalendar, onRemind: addToReminder)
                        }

                        // 2.4 🔥 核心升级：智能分点内容 (AI Logic)
                        SmartContentListView(content: item.content)

                        // 2.5 小布记忆式「相关记忆」
                        if !relatedItems.isEmpty {
                            RelatedMemoriesBlock(items: relatedItems) { related in
                                relatedItemToShow = related
                            }
                        }

                        // 2.6 备注输入区
                        VStack(alignment: .leading, spacing: 10) {
                            Label("我的笔记", systemImage: "pencil.line")
                                .font(.headline)
                                .foregroundStyle(.secondary)

                            TextField("记录你的想法...", text: $item.note, axis: .vertical)
                                .padding()
                                .background(Color(uiColor: .secondarySystemBackground))
                                .cornerRadius(12)
                                .lineLimit(1...5)
                        }

                        Spacer().frame(height: 50)
                    }
                    .padding(.horizontal, 24)
                    .background(Color(uiColor: .systemBackground))
                    // 卡片圆角，覆盖在图片之上
                    .clipShape(UnevenRoundedRectangle(
                        topLeadingRadius: 32,
                        bottomLeadingRadius: 0,
                        bottomTrailingRadius: 0,
                        topTrailingRadius: 32
                    ))
                    .shadow(color: .black.opacity(0.08), radius: 15, y: -5)
                    .offset(y: -40) // 向上偏移，产生覆盖效果
                }
            }
            .coordinateSpace(name: "SCROLL")
            .edgesIgnoringSafeArea(.top)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar) // 隐藏导航栏背景，让图片透出来
        .onAppear {
            if extractedEvents.isEmpty {
                extractedEvents = DateExtractor.extractEvents(from: item.content)
            }
        }
        .alert("日历", isPresented: $showCalendarAlert) {
            Button("好", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
        .sheet(item: $relatedItemToShow) { related in
            NavigationStack {
                MemoDetailView(item: related)
            }
        }
    }

    // MARK: - 逻辑方法

    func extractCode(from text: String) -> String? {
        let pattern = "[0-9A-Z]+(-[0-9A-Z]+)*"
        if let range = text.range(of: pattern, options: .regularExpression) {
            return String(text[range])
        }
        return nil
    }

    private func addToCalendar(event: ExtractedEvent) {
        eventStore.requestFullAccessToEvents { granted, error in
            DispatchQueue.main.async {
                if granted && error == nil {
                    let ekEvent = EKEvent(eventStore: eventStore)
                    ekEvent.title = event.title
                    ekEvent.startDate = event.date
                    ekEvent.endDate = event.date.addingTimeInterval(60 * 60)
                    ekEvent.calendar = eventStore.defaultCalendarForNewEvents

                    do {
                        try eventStore.save(ekEvent, span: .thisEvent)
                        // 同步设置系统提醒（提前 30 分钟）
                        let reminderDate = event.date.addingTimeInterval(-30 * 60)
                        NotificationManager.scheduleReminder(
                            title: "⏰ 日程提醒",
                            body: "「\(event.title)」即将开始",
                            at: reminderDate,
                            identifier: "event-\(event.id.uuidString)"
                        )
                        alertMessage = "✅ 已添加日程并设置提醒：\n\(event.title)"
                        showCalendarAlert = true
                    } catch {
                        alertMessage = "❌ 添加失败: \(error.localizedDescription)"
                        showCalendarAlert = true
                    }
                } else {
                    alertMessage = "❌ 无日历权限，请去设置开启"
                    showCalendarAlert = true
                }
            }
        }
    }

    private func addToReminder(event: ExtractedEvent) {
        eventStore.requestFullAccessToReminders { granted, error in
            DispatchQueue.main.async {
                if granted && error == nil {
                    let reminder = EKReminder(eventStore: eventStore)
                    reminder.title = event.title
                    // 无具体时间，仅在当天提醒（默认 9:00），避免硬编码用户作息
                    let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: event.date)
                    reminder.dueDateComponents = components
                    reminder.startDateComponents = components

                    guard let list = eventStore.defaultCalendarForNewReminders() else {
                        alertMessage = "❌ 未找到提醒事项列表，请先在「提醒事项」App 中创建列表"
                        showCalendarAlert = true
                        return
                    }
                    reminder.calendar = list

                    do {
                        try eventStore.save(reminder, commit: true)
                        alertMessage = "✅ 已添加提醒事项：\n\(event.title)"
                        showCalendarAlert = true
                    } catch {
                        alertMessage = "❌ 添加失败: \(error.localizedDescription)"
                        showCalendarAlert = true
                    }
                } else {
                    alertMessage = "❌ 无提醒事项权限，请去设置开启"
                    showCalendarAlert = true
                }
            }
        }
    }

    // MARK: - 类型配色
    private func typeColor(for type: RecognizedItemType) -> Color {
        switch type {
        case .pickupCode: return .blue
        case .document: return .orange
        case .todo: return .red
        case .bill: return .green
        case .standard: return .purple
        }
    }

    // MARK: - 相关性评分（简单但有效的记忆联想）
    /// 对比两份记忆的关键信息（数字/英文词 + 中文文本特征），返回重合分
    private func relevanceScore(between a: RecognizedItem, and b: RecognizedItem) -> Int {
        let keywordsA = extractKeywords(from: a.title + " " + a.content)
        let keywordsB = extractKeywords(from: b.title + " " + b.content)
        let intersection = keywordsA.intersection(keywordsB)
        guard !intersection.isEmpty else { return 0 }

        // 同一天或相邻日期的记忆加权加分
        let sameDayBonus = Calendar.current.isDate(a.date, inSameDayAs: b.date) ? 3 : 0
        return intersection.count + sameDayBonus
    }

    /// 抽取关键词：保留字母/数字串，并对中文文本做 2 字窗口切片
    private func extractKeywords(from text: String) -> Set<String> {
        var words = Set<String>()

        // 1) 字母/数字连续串
        let alnumPattern = "[A-Za-z0-9]+"
        if let regex = try? NSRegularExpression(pattern: alnumPattern) {
            let range = NSRange(location: 0, length: text.utf16.count)
            regex.enumerateMatches(in: text, options: [], range: range) { match, _, _ in
                if let match = match, let r = Range(match.range, in: text) {
                    words.insert(String(text[r]).uppercased())
                }
            }
        }

        // 2) 中文 2 字窗口切片
        let scalars = Array(text.unicodeScalars)
        var i = 0
        while i < scalars.count - 1 {
            let c1 = scalars[i]
            let c2 = scalars[i + 1]
            func isSimpleCJK(_ scalar: Unicode.Scalar) -> Bool {
                (scalar.value >= 0x4E00 && scalar.value <= 0x9FFF)
            }
            if isSimpleCJK(c1) && isSimpleCJK(c2) {
                words.insert("\(Character(c1))\(Character(c2))")
            }
            i += 1
        }

        return words
    }
}

// MARK: - 🔥 核心升级：智能内容列表组件 (SmartContentListView)
// 这个组件负责将大段文本拆解、分点，并对重点进行高亮
struct SmartContentListView: View {
    let content: String

    // 1. 数据清洗：按行分割，去除空白行
    var lines: [String] {
        content.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "text.viewfinder")
                    .foregroundStyle(.purple)
                Text("智能识别详情")
                    .font(.headline)
            }
            .padding(.bottom, 4)

            if lines.isEmpty {
                Text("暂无详细内容")
                    .foregroundStyle(.secondary)
            } else {
                // 2. 分点列出
                ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        // 序号 (如 01. 02.)
                        Text(String(format: "%02d.", index + 1))
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .foregroundStyle(.purple.opacity(0.6))

                        // 内容 (应用富文本高亮)
                        Text(highlightKeyInfo(in: line))
                            .font(.body)
                            .lineSpacing(5)
                            .foregroundStyle(.primary.opacity(0.85))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 2)

                    // 分割线 (如果是最后一行则不显示)
                    if index < lines.count - 1 {
                        Divider().padding(.leading, 36).opacity(0.5)
                    }
                }
            }
        }
        .padding(20)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(20) // 大圆角，卡片感
    }

    // 3. AI 逻辑：正则高亮引擎
    private func highlightKeyInfo(in text: String) -> AttributedString {
        var attributedString = AttributedString(text)

        // 定义要高亮的正则表达式模式
        let patterns = [
            // 金额 (如 ¥100, 50元) -> 重点关注
            "(¥?\\d+(\\.\\d{1,2})?元?)|(\\d+块钱?)",
            // 日期和时间 (如 2025-01-01, 周三, 14:00) -> 重点关注
            "(\\d{4}[-./年]\\d{1,2}[-./月]\\d{1,2}日?)|(\\d{1,2}月\\d{1,2}日)|(周[一二三四五六日])|(\\d{1,2}:\\d{2})",
            // 强关键词 (如 截止, 会议) -> 重点关注
            "截止|会议|取件|付款|核销|加急|重要|报名|集合|地点|考试"
        ]

        for pattern in patterns {
            do {
                let regex = try NSRegularExpression(pattern: pattern, options: [])
                let range = NSRange(location: 0, length: text.utf16.count)
                let matches = regex.matches(in: text, options: [], range: range)

                for match in matches {
                    if let range = Range(match.range, in: text) {
                        if let lower = AttributedString.Index(range.lowerBound, within: attributedString),
                           let upper = AttributedString.Index(range.upperBound, within: attributedString) {

                            // 🔥 设置高亮样式：加粗 + 黄色荧光笔底色
                            attributedString[lower..<upper].font = .system(.body, design: .rounded).bold()
                            attributedString[lower..<upper].backgroundColor = Color.yellow.opacity(0.3)
                            attributedString[lower..<upper].foregroundColor = .black
                        }
                    }
                }
            } catch {
                print("Regex error: \(error)")
            }
        }
        return attributedString
    }
}

// MARK: - 相关记忆组件（小布记忆式关联联想）
struct RelatedMemoriesBlock: View {
    let items: [RecognizedItem]
    let onSelect: (RecognizedItem) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "link")
                    .foregroundStyle(.indigo)
                Text("相关记忆")
                    .font(.headline)
                Spacer()
                Image(systemName: "sparkles")
                    .font(.caption)
                    .foregroundStyle(.indigo.opacity(0.6))
            }

            ForEach(items) { related in
                Button {
                    onSelect(related)
                } label: {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(relatedTypeColor(related.type).opacity(0.12))
                                .frame(width: 34, height: 34)
                            Image(systemName: relatedTypeIcon(related.type))
                                .font(.caption)
                                .foregroundStyle(relatedTypeColor(related.type))
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Text(related.title)
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Text(related.date.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(12)
                    .background(Color(uiColor: .tertiarySystemGroupedBackground))
                    .cornerRadius(12)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(20)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(20)
    }

    private func relatedTypeIcon(_ type: RecognizedItemType) -> String {
        switch type {
        case .pickupCode: return "shippingbox.fill"
        case .document: return "doc.text.fill"
        case .todo: return "checklist"
        case .bill: return "receipt.fill"
        case .standard: return "sparkles"
        }
    }

    private func relatedTypeColor(_ type: RecognizedItemType) -> Color {
        switch type {
        case .pickupCode: return .blue
        case .document: return .orange
        case .todo: return .red
        case .bill: return .green
        case .standard: return .purple
        }
    }
}

// MARK: - 辅助组件

struct PickupCodeBlock: View {
    let code: String
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("取件码").font(.caption).foregroundStyle(.secondary)
                Text(code)
                    .font(.system(size: 36, weight: .heavy, design: .rounded))
                    .foregroundStyle(.blue)
            }
            Spacer()
            Image(systemName: "shippingbox.fill")
                .font(.system(size: 40))
                .foregroundStyle(.blue.opacity(0.15))
        }
        .padding()
        .background(Color.blue.opacity(0.05))
        .cornerRadius(16)
    }
}

struct CalendarEventsBlock: View {
    let events: [ExtractedEvent]
    let onAdd: (ExtractedEvent) -> Void
    let onRemind: (ExtractedEvent) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("日程建议", systemImage: "calendar.badge.clock")
                .font(.headline)
                .foregroundStyle(.red)

            ForEach(events) { event in
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(event.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.system(.body, design: .rounded)).bold()
                        Text(event.title).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    if event.hasTime {
                        // 有具体时间：可以直接加入日历
                        Button { onAdd(event) } label: {
                            Text("加入日程")
                                .font(.caption.bold())
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(Color.red)
                                .foregroundStyle(.white)
                                .cornerRadius(20)
                        }
                    } else {
                        // 信息不足（只有日期没有时间）：建议加入提醒事项
                        Button { onRemind(event) } label: {
                            Text("设为提醒")
                                .font(.caption.bold())
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(Color.orange)
                                .foregroundStyle(.white)
                                .cornerRadius(20)
                        }
                    }
                }
                .padding(12)
                .background(Color(uiColor: .tertiarySystemGroupedBackground))
                .cornerRadius(12)
            }

            // 信息不足的提示
            if events.contains(where: { !$0.hasTime }) {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.circle")
                    Text("未识别到具体时间，建议设为提醒事项以便准时收到通知")
                        .font(.footnote)
                }
                .foregroundStyle(.orange)
            }
        }
        .padding(20)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(20)
    }
}