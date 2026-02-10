//
//  MemoDetailView.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/12/26.
//

import SwiftUI
import EventKit

// MARK: - 主视图：Memo 详情页
struct MemoDetailView: View {
    @Bindable var item: RecognizedItem
    @Environment(\.dismiss) private var dismiss
    
    // 日程状态
    @State private var extractedEvents: [ExtractedEvent] = []
    @State private var showCalendarAlert = false
    @State private var alertMessage = ""
    private let eventStore = EKEventStore()
    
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
                                    .background(Color.blue.opacity(0.1))
                                    .foregroundStyle(.blue)
                                    .cornerRadius(6)
                            }
                        }
                        
                        Divider()
                        
                        // 2.2 特殊组件：取件码
                        if item.type == .pickupCode {
                            PickupCodeBlock(code: extractCode(from: item.title) ?? item.title)
                        }
                        
                        // 2.3 智能日程入口 (识别出的时间)
                        if !extractedEvents.isEmpty {
                            CalendarEventsBlock(events: extractedEvents, onAdd: addToCalendar)
                        }
                        
                        // 2.4 🔥 核心升级：智能分点内容 (AI Logic)
                        SmartContentListView(content: item.content)
                        
                        // 2.5 备注输入区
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
            extractedEvents = DateExtractor.extractEvents(from: item.content)
        }
        .alert("日历", isPresented: $showCalendarAlert) {
            Button("好", role: .cancel) { }
        } message: {
            Text(alertMessage)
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
                        alertMessage = "✅ 已添加日程：\n\(event.title)"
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
            "截止|会议|取件|付款|核销|加急|重要|报名|集合|地点"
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
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("发现日程", systemImage: "calendar.badge.clock")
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
                    Button { onAdd(event) } label: {
                        Text("添加")
                            .font(.caption.bold())
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.red)
                            .foregroundStyle(.white)
                            .cornerRadius(20)
                    }
                }
                .padding(12)
                .background(Color(uiColor: .tertiarySystemGroupedBackground))
                .cornerRadius(12)
            }
        }
        .padding(20)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(20)
    }
}
