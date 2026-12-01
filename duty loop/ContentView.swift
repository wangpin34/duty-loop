import SwiftUI
import SwiftData

private enum Palette {
    static let ink = Color(red: 0.12, green: 0.16, blue: 0.15)
    static let muted = Color(red: 0.39, green: 0.44, blue: 0.41)
    static let accent = Color(red: 0.18, green: 0.39, blue: 0.31)
    static let canvas = Color(red: 0.96, green: 0.97, blue: 0.95)
    static let line = Color(red: 0.85, green: 0.88, blue: 0.84)
}

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \DutyTeam.name) private var teams: [DutyTeam]
    @State private var selection: DutyTeam?
    @State private var showingNewTeam = false

    var body: some View {
        NavigationSplitView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 10) {
                    Image(systemName: "arrow.trianglehead.2.clockwise.rotate.90")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Palette.accent)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("DUTY LOOP").font(.system(size: 12, weight: .bold, design: .rounded))
                        Text("Release support").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(20)
                HStack {
                    Text("TEAMS").font(.system(size: 10, weight: .bold)).foregroundStyle(.secondary)
                    Spacer()
                    Button { showingNewTeam = true } label: { Image(systemName: "plus") }
                        .buttonStyle(.plain).help("Add team")
                }
                .padding(.horizontal, 20).padding(.bottom, 8)
                List(selection: $selection) {
                    ForEach(teams) { team in
                        HStack(spacing: 10) {
                            Image(systemName: "person.3").foregroundStyle(Palette.accent)
                            Text(team.name)
                        }
                        .tag(team)
                    }
                }
                .listStyle(.sidebar)
            }
            .navigationSplitViewColumnWidth(min: 190, ideal: 230)
        } detail: {
            if let selection {
                TeamWorkspace(team: selection, onDelete: {
                    self.selection = nil
                    modelContext.delete(selection)
                })
                .id(selection.persistentModelID)
            } else {
                ContentUnavailableView {
                    Label("Your teams, in rotation", systemImage: "person.3.sequence")
                } description: {
                    Text(teams.isEmpty ? "Create a team to start planning release support." : "Select a team to see its schedule.")
                } actions: {
                    if teams.isEmpty {
                        Button("Create team") { showingNewTeam = true }
                            .buttonStyle(.borderedProminent).tint(Palette.accent)
                    }
                }
            }
        }
        .sheet(isPresented: $showingNewTeam) {
            TeamNameSheet(title: "Create team", initialName: "") { name in
                let team = DutyTeam(name: name)
                modelContext.insert(team)
                selection = team
            }
        }
    }
}

private struct TeamWorkspace: View {
    @Bindable var team: DutyTeam
    let onDelete: () -> Void
    @State private var showingRoleEditor = false
    @State private var editingRole: DutyRole?
    @State private var showingRename = false
    @State private var confirmingDelete = false
    @Environment(\.modelContext) private var modelContext

    private var weekdays: [String] { Calendar.current.weekdaySymbols }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                Divider().overlay(Palette.line)
                VStack(alignment: .leading, spacing: 32) {
                    TimelineView(.periodic(from: .now, by: 60)) { context in
                        dutyBoard(on: context.date)
                    }
                    scheduleSettings
                    rolesSection
                    TimelineView(.periodic(from: .now, by: 60)) { context in
                        scheduleSection(on: context.date)
                    }
                }
                .padding(.vertical, 28)
            }
            .frame(maxWidth: 1050, alignment: .leading)
            .padding(.horizontal, 36)
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .background(Palette.canvas)
        .foregroundStyle(Palette.ink)
        .sheet(isPresented: $showingRoleEditor, onDismiss: { editingRole = nil }) {
            RoleEditor(role: editingRole) { name, people, starter in
                if let role = editingRole {
                    role.name = name
                    role.people = people
                    role.startingPerson = starter
                } else {
                    team.roles.append(DutyRole(name: name, order: (team.roles.map(\.order).max() ?? -1) + 1, people: people, startingPerson: starter))
                }
            }
        }
        .sheet(isPresented: $showingRename) {
            TeamNameSheet(title: "Rename team", initialName: team.name) { team.name = $0 }
        }
        .confirmationDialog("Delete \(team.name)?", isPresented: $confirmingDelete) {
            Button("Delete team", role: .destructive, action: onDelete)
        } message: {
            Text("The team's roles and schedule will also be deleted.")
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 7) {
                Text("RELEASE SUPPORT / TEAM")
                    .font(.system(size: 10, weight: .bold)).foregroundStyle(Palette.accent)
                Text(team.name).font(.system(size: 30, weight: .semibold, design: .rounded))
                Text("Duty schedule and rotation").font(.subheadline).foregroundStyle(Palette.muted)
            }
            Spacer()
            Menu {
                Button("Rename team", systemImage: "pencil") { showingRename = true }
                Button("Delete team", systemImage: "trash", role: .destructive) { confirmingDelete = true }
            } label: {
                Image(systemName: "ellipsis").frame(width: 30, height: 30)
            }
            .menuStyle(.borderlessButton).fixedSize().help("Team options")
        }
        .padding(.vertical, 28)
    }

    private func dutyBoard(on date: Date) -> some View {
        let currentIndex = team.currentOccurrenceIndex(on: date)
        let changeover = team.occurrence(at: currentIndex.map { $0 + 1 } ?? 0)
        return VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Label(currentIndex == nil ? "SCHEDULE NOT STARTED" : "ON DUTY NOW", systemImage: "circle.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color(red: 0.69, green: 0.87, blue: 0.70))
                    Text(currentIndex == nil ? "Upcoming support" : "Release support")
                        .font(.system(size: 23, weight: .semibold, design: .rounded))
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 5) {
                    Text(currentIndex == nil ? "STARTS" : "NEXT CHANGEOVER")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white.opacity(0.7))
                    Text(changeover, format: .dateTime.month(.abbreviated).day().year())
                        .font(.subheadline.weight(.semibold))
                }
            }

            if team.orderedRoles.isEmpty {
                Text("No roles assigned yet.")
                    .font(.subheadline).foregroundStyle(.white.opacity(0.75))
            } else if let currentIndex {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), alignment: .leading)], alignment: .leading, spacing: 18) {
                    ForEach(team.orderedRoles) { role in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "person.crop.circle.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(Color(red: 0.69, green: 0.87, blue: 0.70))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(role.name).font(.caption.weight(.medium)).foregroundStyle(.white.opacity(0.75))
                                Text(role.person(at: currentIndex) ?? "Unassigned")
                                    .font(.headline)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            } else {
                Text("No one is on duty until the first changeover.")
                    .font(.subheadline).foregroundStyle(.white.opacity(0.75))
            }
        }
        .foregroundStyle(.white)
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(red: 0.12, green: 0.28, blue: 0.23), in: RoundedRectangle(cornerRadius: 6))
    }

    private var scheduleSettings: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeading("01", "Rotation", "When the duty changes")
            HStack(alignment: .bottom, spacing: 20) {
                VStack(alignment: .leading, spacing: 7) {
                    fieldLabel("START ON OR AFTER")
                    DatePicker("Start date", selection: $team.startDate, displayedComponents: .date).labelsHidden()
                }
                VStack(alignment: .leading, spacing: 7) {
                    fieldLabel("CHANGEOVER DAY")
                    Picker("Changeover day", selection: $team.weekday) {
                        ForEach(1...7, id: \.self) { day in Text(weekdays[day - 1]).tag(day) }
                    }
                    .labelsHidden().frame(width: 140)
                }
                VStack(alignment: .leading, spacing: 7) {
                    fieldLabel("REPEAT")
                    Stepper(value: $team.intervalWeeks, in: 1...52) {
                        Text(team.intervalWeeks == 1 ? "Every week" : "Every \(team.intervalWeeks) weeks")
                            .frame(width: 100, alignment: .leading)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(18)
            .background(.white.opacity(0.75), in: RoundedRectangle(cornerRadius: 6))
            Text("First changeover: \(team.firstOccurrence().formatted(date: .abbreviated, time: .omitted))")
                .font(.caption).foregroundStyle(Palette.muted)
        }
    }

    private var rolesSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center) {
                sectionHeading("02", "Roles & queues", "Each role rotates independently")
                Spacer()
                Button {
                    editingRole = nil
                    showingRoleEditor = true
                } label: { Label("Add role", systemImage: "plus") }
                .buttonStyle(.bordered)
            }
            if team.orderedRoles.isEmpty {
                Text("No roles yet. Add a role and its support queue.")
                    .font(.subheadline).foregroundStyle(Palette.muted)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(20)
                    .background(.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 6))
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(team.orderedRoles.enumerated()), id: \.element.persistentModelID) { index, role in
                        if index > 0 { Divider().overlay(Palette.line) }
                        HStack(spacing: 16) {
                            Text(String(format: "%02d", index + 1))
                                .font(.system(.caption, design: .monospaced)).foregroundStyle(Palette.muted)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(role.name).font(.headline)
                                Text(role.people.isEmpty ? "No people in queue" : role.people.joined(separator: "  ·  "))
                                    .font(.caption).foregroundStyle(Palette.muted).textSelection(.enabled)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 4) {
                                fieldLabel("STARTS WITH")
                                Text(role.person(at: 0) ?? "Not set").font(.subheadline)
                            }
                            Menu {
                                Button("Edit role", systemImage: "pencil") {
                                    editingRole = role
                                    showingRoleEditor = true
                                }
                                Button("Move up", systemImage: "arrow.up") { moveRole(at: index, by: -1) }
                                    .disabled(index == 0)
                                Button("Move down", systemImage: "arrow.down") { moveRole(at: index, by: 1) }
                                    .disabled(index == team.orderedRoles.count - 1)
                                Divider()
                                Button("Delete role", systemImage: "trash", role: .destructive) {
                                    team.roles.removeAll { $0 == role }
                                    modelContext.delete(role)
                                }
                            } label: { Image(systemName: "ellipsis").frame(width: 24, height: 28) }
                            .menuStyle(.borderlessButton).fixedSize().help("Role options")
                        }
                        .padding(16)
                    }
                }
                .background(.white.opacity(0.75), in: RoundedRectangle(cornerRadius: 6))
            }
        }
    }

    private func scheduleSection(on date: Date) -> some View {
        let currentIndex = team.currentOccurrenceIndex(on: date)
        let firstVisibleIndex = currentIndex ?? 0
        return VStack(alignment: .leading, spacing: 16) {
            sectionHeading("03", "Duty schedule", "Current and upcoming changeovers")
            if team.orderedRoles.isEmpty {
                Text("Add a role to see the schedule.")
                    .font(.subheadline).foregroundStyle(Palette.muted).padding(.vertical, 8)
            } else {
                VStack(spacing: 0) {
                    ForEach(firstVisibleIndex..<(firstVisibleIndex + 6), id: \.self) { index in
                        if index > firstVisibleIndex { Divider().overlay(Palette.line) }
                        HStack(alignment: .top, spacing: 20) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(team.occurrence(at: index), format: .dateTime.month(.abbreviated).day().year())
                                    .font(.subheadline.weight(.semibold))
                                Text(index == currentIndex ? "ON DUTY" : "UPCOMING")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(index == currentIndex ? Palette.accent : Palette.muted)
                            }
                            .frame(width: 115, alignment: .leading)
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(team.orderedRoles) { role in
                                    HStack {
                                        Text(role.name).foregroundStyle(Palette.muted)
                                        Spacer(minLength: 12)
                                        Text(role.person(at: index) ?? "Unassigned").fontWeight(.medium)
                                    }
                                    .font(.subheadline)
                                }
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(16)
                        .background(index == currentIndex ? Palette.accent.opacity(0.07) : .clear)
                    }
                }
                .background(.white.opacity(0.75), in: RoundedRectangle(cornerRadius: 6))
            }
        }
    }

    private func sectionHeading(_ number: String, _ title: String, _ subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number).font(.system(.caption, design: .monospaced)).foregroundStyle(Palette.accent).padding(.top, 3)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 17, weight: .semibold, design: .rounded))
                Text(subtitle).font(.caption).foregroundStyle(Palette.muted)
            }
        }
    }

    private func fieldLabel(_ title: String) -> some View {
        Text(title).font(.system(size: 9, weight: .bold)).foregroundStyle(Palette.muted)
    }

    private func moveRole(at index: Int, by offset: Int) {
        var roles = team.orderedRoles
        let destination = index + offset
        guard roles.indices.contains(destination) else { return }
        roles.swapAt(index, destination)
        for (position, role) in roles.enumerated() { role.order = position }
    }
}

private struct TeamNameSheet: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let onSave: (String) -> Void
    @State private var name: String

    init(title: String, initialName: String, onSave: @escaping (String) -> Void) {
        self.title = title
        self.onSave = onSave
        _name = State(initialValue: initialName)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(title).font(.title2.weight(.semibold))
            TextField("Team name", text: $name).textFieldStyle(.roundedBorder).onSubmit(save)
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                Button("Save", action: save)
                    .buttonStyle(.borderedProminent).tint(Palette.accent)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(24).frame(width: 380)
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        onSave(trimmed)
        dismiss()
    }
}

private struct RoleEditor: View {
    @Environment(\.dismiss) private var dismiss
    let role: DutyRole?
    let onSave: (String, [String], String) -> Void
    @State private var name: String
    @State private var people: [String]
    @State private var starter: String
    @State private var newPerson = ""

    init(role: DutyRole?, onSave: @escaping (String, [String], String) -> Void) {
        self.role = role
        self.onSave = onSave
        _name = State(initialValue: role?.name ?? "")
        _people = State(initialValue: role?.people ?? [])
        _starter = State(initialValue: role?.startingPerson ?? "")
    }

    private var trimmedPerson: String { newPerson.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var canAddPerson: Bool {
        !trimmedPerson.isEmpty && !people.contains { $0.localizedCaseInsensitiveCompare(trimmedPerson) == .orderedSame }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(role == nil ? "Add role" : "Edit role").font(.title2.weight(.semibold))
            TextField("Role name, e.g. Frontend", text: $name).textFieldStyle(.roundedBorder)
            HStack {
                Text("Queue").font(.headline)
                Spacer()
                Text("First to last").font(.caption).foregroundStyle(.secondary)
            }
            if people.isEmpty {
                Text("No people added yet.").font(.subheadline).foregroundStyle(.secondary)
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(people.enumerated()), id: \.element) { index, person in
                            HStack {
                                Text("\(index + 1)").foregroundStyle(.secondary).frame(width: 24)
                                Text(person)
                                Spacer()
                                Button { movePerson(at: index, by: -1) } label: { Image(systemName: "arrow.up") }
                                    .disabled(index == 0).help("Move up")
                                Button { movePerson(at: index, by: 1) } label: { Image(systemName: "arrow.down") }
                                    .disabled(index == people.count - 1).help("Move down")
                                Button {
                                    people.remove(at: index)
                                    if starter == person { starter = people.first ?? "" }
                                } label: { Image(systemName: "minus.circle") }.help("Remove person")
                            }
                            .buttonStyle(.borderless).padding(.vertical, 6)
                        }
                    }
                }
                .frame(maxHeight: 180)
            }
            HStack {
                TextField("Person's name", text: $newPerson).textFieldStyle(.roundedBorder).onSubmit(addPerson)
                Button(action: addPerson) { Image(systemName: "plus") }.disabled(!canAddPerson).help("Add person")
            }
            if !people.isEmpty {
                Picker("Start with", selection: $starter) {
                    ForEach(people, id: \.self) { Text($0).tag($0) }
                }
            }
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                Button("Save") {
                    onSave(name.trimmingCharacters(in: .whitespacesAndNewlines), people, people.contains(starter) ? starter : (people.first ?? ""))
                    dismiss()
                }
                .buttonStyle(.borderedProminent).tint(Palette.accent)
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(24).frame(width: 440)
    }

    private func addPerson() {
        guard canAddPerson else { return }
        people.append(trimmedPerson)
        if starter.isEmpty { starter = trimmedPerson }
        newPerson = ""
    }

    private func movePerson(at index: Int, by offset: Int) {
        let destination = index + offset
        guard people.indices.contains(destination) else { return }
        people.swapAt(index, destination)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [DutyTeam.self, DutyRole.self], inMemory: true)
}