//
//  DiaryView.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/11/26.
//


import SwiftUI
import SwiftData
import EventKit

struct DiaryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \DiaryEvent.date, order: .reverse)
    private var events: [DiaryEvent]
    
    private let eventStore = EKEventStore()
    @State private var showingCalendarAlert = false
    @State private var calendarAlertMessage = ""

    var body: some View {
        NavigationStack {
            List {
                if events.isEmpty {
                    // ✅ 修复点：description 使用 Text() 包裹
                    ContentUnavailableView(
                        "暂无日记",
                        systemImage: "book.closed",
                        description: Text("识别到的事件或日记将显示在这里")
                    )
                } else {
                    ForEach(events) { event in
                        NavigationLink(destination: DiaryDetailView(event: event)) {
                            HStack(alignment: .top, spacing: 16) {
                                VStack(spacing: 2) {
                                    Text(event.date, format: .dateTime.day())
                                        .font(.title2).bold()
                                        .foregroundStyle(.white)
                                    
                                    Text(event.date, format: .dateTime.month())
                                        .font(.caption2).bold()
                                        .foregroundStyle(.white.opacity(0.8))
                                }
                                .frame(width: 50, height: 60)
                                .background(Color.indigo)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(event.title)
                                        .font(.headline)
                                        .lineLimit(1)
                                    
                                    Text(event.detail)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                    
                                    Text(event.date, style: .time)
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .onDelete(perform: deleteEvents)
                }
            }
            .navigationTitle("日记 & 事件")
        }
    }
    
    private func deleteEvents(offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                modelContext.delete(events[index])
            }
        }
    }
}

struct DiaryDetailView: View {
    let event: DiaryEvent
    @State private var showCalendarSuccess = false
    @State private var errorMessage: String?
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Image(systemName: "calendar")
                        .foregroundStyle(.indigo)
                    Text(event.date, format: .dateTime.year().month().day().weekday())
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(event.date, style: .time)
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)
                
                Divider()
                
                Text(event.title)
                    .font(.title2).bold()
                
                Text(event.detail)
                    .font(.body)
                    .lineSpacing(6)
                
                Spacer()
                
                Button(action: addToSystemCalendar) {
                    HStack {
                        Image(systemName: "calendar.badge.plus")
                        Text("添加到系统日历")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.indigo)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .padding(.top, 40)
            }
            .padding()
        }
        .navigationTitle("事件详情")
        .navigationBarTitleDisplayMode(.inline)
        .alert("日历", isPresented: $showCalendarSuccess) {
            Button("好", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "已成功添加到系统日历！")
        }
    }
    
    private func addToSystemCalendar() {
        let store = EKEventStore()
        
        store.requestFullAccessToEvents { granted, error in
            DispatchQueue.main.async {
                if granted {
                    let newEvent = EKEvent(eventStore: store)
                    newEvent.title = event.title
                    newEvent.startDate = event.date
                    newEvent.endDate = event.date.addingTimeInterval(3600)
                    newEvent.notes = event.detail
                    newEvent.calendar = store.defaultCalendarForNewEvents
                    
                    do {
                        try store.save(newEvent, span: .thisEvent)
                        self.errorMessage = nil
                        self.showCalendarSuccess = true
                    } catch {
                        self.errorMessage = "保存失败: \(error.localizedDescription)"
                        self.showCalendarSuccess = true
                    }
                } else {
                    self.errorMessage = "请在设置中允许访问日历"
                    self.showCalendarSuccess = true
                }
            }
        }
    }
}
