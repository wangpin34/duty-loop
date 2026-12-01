//
//  Item.swift
//  duty loop
//
//  Created by Penn on 2026/12/1.
//

import Foundation
import SwiftData

@Model
final class DutyTeam {
    var name: String
    var startDate: Date
    var weekday: Int
    var intervalWeeks: Int
    @Relationship(deleteRule: .cascade) var roles: [DutyRole] = []

    init(name: String, startDate: Date = .now, weekday: Int = 3, intervalWeeks: Int = 2) {
        self.name = name
        self.startDate = startDate
        self.weekday = weekday
        self.intervalWeeks = intervalWeeks
    }

    var orderedRoles: [DutyRole] {
        roles.sorted { $0.order < $1.order }
    }

    func firstOccurrence(calendar: Calendar = .current) -> Date {
        let start = calendar.startOfDay(for: startDate)
        let currentWeekday = calendar.component(.weekday, from: start)
        let offset = (weekday - currentWeekday + 7) % 7
        return calendar.date(byAdding: .day, value: offset, to: start) ?? start
    }

    func occurrence(at index: Int, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: index * max(intervalWeeks, 1) * 7, to: firstOccurrence(calendar: calendar)) ?? firstOccurrence(calendar: calendar)
    }

    func currentOccurrenceIndex(on date: Date = .now, calendar: Calendar = .current) -> Int? {
        let first = firstOccurrence(calendar: calendar)
        let day = calendar.startOfDay(for: date)
        guard day >= first else { return nil }
        let days = calendar.dateComponents([.day], from: first, to: day).day ?? 0
        return days / (max(intervalWeeks, 1) * 7)
    }
}

@Model
final class DutyRole {
    var name: String
    var order: Int
    var people: [String]
    var startingPerson: String

    init(name: String, order: Int, people: [String] = [], startingPerson: String = "") {
        self.name = name
        self.order = order
        self.people = people
        self.startingPerson = startingPerson
    }

    func person(at occurrence: Int) -> String? {
        guard !people.isEmpty, occurrence >= 0 else { return nil }
        let start = people.firstIndex(of: startingPerson) ?? 0
        return people[(start + occurrence % people.count) % people.count]
    }
}
