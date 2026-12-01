//
//  duty_loopTests.swift
//  duty loopTests
//
//  Created by Penn on 2026/12/1.
//

import Foundation
import SwiftData
import Testing
@testable import duty_loop

@MainActor
struct duty_loopTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    @Test func rotatesEachRoleFromItsSelectedPerson() {
        let team = DutyTeam(name: "Release", startDate: date(2026, 12, 1), weekday: 3, intervalWeeks: 2)
        let frontend = DutyRole(name: "Frontend", order: 0, people: ["Ava", "Bo", "Chen"], startingPerson: "Bo")
        let backend = DutyRole(name: "Backend", order: 1, people: ["Dev", "Em"], startingPerson: "Dev")

        #expect(team.firstOccurrence(calendar: calendar) == date(2026, 12, 1))
        #expect(team.occurrence(at: 1, calendar: calendar) == date(2026, 12, 15))
        #expect(team.currentOccurrenceIndex(on: date(2026, 11, 30), calendar: calendar) == nil)
        #expect(team.currentOccurrenceIndex(on: date(2026, 12, 14), calendar: calendar) == 0)
        #expect(team.currentOccurrenceIndex(on: date(2026, 12, 15), calendar: calendar) == 1)
        #expect((0...3).compactMap { frontend.person(at: $0) } == ["Bo", "Chen", "Ava", "Bo"])
        #expect((0...3).compactMap { backend.person(at: $0) } == ["Dev", "Em", "Dev", "Em"])
        #expect(DutyRole(name: "Empty", order: 2).person(at: 0) == nil)
    }

    @Test func findsNextTuesdayAndHandlesDaylightSaving() {
        let team = DutyTeam(name: "Release", startDate: date(2026, 3, 4), weekday: 3, intervalWeeks: 2)

        #expect(team.firstOccurrence(calendar: calendar) == date(2026, 3, 10))
        #expect(team.occurrence(at: 1, calendar: calendar) == date(2026, 3, 24))
        #expect(team.currentOccurrenceIndex(on: date(2026, 3, 23), calendar: calendar) == 0)
        #expect(team.currentOccurrenceIndex(on: date(2026, 3, 24), calendar: calendar) == 1)

        team.startDate = date(2026, 3, 3)
        #expect(team.occurrence(at: 1, calendar: calendar) == date(2026, 3, 17))
        #expect(team.currentOccurrenceIndex(on: date(2026, 3, 17), calendar: calendar) == 1)
    }

    @Test func savesTeamAndOrderedRoleQueues() throws {
        let schema = Schema([DutyTeam.self, DutyRole.self])
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        let context = ModelContext(container)
        let team = DutyTeam(name: "Release", startDate: date(2026, 12, 1))
        context.insert(team)
        team.roles.append(DutyRole(name: "Backend", order: 1, people: ["Dev", "Em"], startingPerson: "Em"))
        team.roles.append(DutyRole(name: "Frontend", order: 0, people: ["Ava", "Bo"], startingPerson: "Bo"))
        try context.save()

        let restored = try #require(ModelContext(container).fetch(FetchDescriptor<DutyTeam>()).first)
        #expect(restored.orderedRoles.map(\.name) == ["Frontend", "Backend"])
        #expect(restored.orderedRoles.map { $0.person(at: 0) } == ["Bo", "Em"])
        #expect(restored.orderedRoles.map { $0.person(at: 1) } == ["Ava", "Dev"])
    }
}
