//
//  CalendarManager.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/12/26.
//

import Foundation
import EventKit
import UIKit

class CalendarManager {
    static let shared = CalendarManager()
    private let eventStore = EKEventStore()
    
    // ✅ 升级：支持开始时间和结束时间
    func addEvent(title: String, notes: String, startDate: Date, endDate: Date, location: String = "") async throws -> Bool {
        // iOS 17+ 权限请求
        if #available(iOS 17.0, *) {
            let granted = try await eventStore.requestFullAccessToEvents() // 或者 requestWriteOnlyAccessToEvents
            guard granted else { return false }
        } else {
            let granted = try await eventStore.requestAccess(to: .event)
            guard granted else { return false }
        }
        
        return try saveEvent(title: title, notes: notes, startDate: startDate, endDate: endDate, location: location)
    }
    
    private func saveEvent(title: String, notes: String, startDate: Date, endDate: Date, location: String) throws -> Bool {
        let event = EKEvent(eventStore: eventStore)
        
        event.title = title
        event.notes = notes
        event.startDate = startDate
        event.endDate = endDate
        event.location = location
        event.calendar = eventStore.defaultCalendarForNewEvents
        
        // 提前 30 分钟提醒
        event.addAlarm(EKAlarm(relativeOffset: -1800))
        
        try eventStore.save(event, span: .thisEvent)
        return true
    }
}
