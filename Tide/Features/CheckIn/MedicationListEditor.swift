import SwiftUI
import TideShared

struct MedicationListEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    let day: TideDay
    let locale: Locale
    let apply: ([Medication]) -> Void

    private let initialMedications: [Medication]?
    private let initialRows: [Row]
    @State private var rows: [Row]
    @FocusState private var focusedField: Field?

    init(day: TideDay, medications: [Medication]?, locale: Locale, apply: @escaping ([Medication]) -> Void) {
        self.day = day
        self.locale = locale
        self.apply = apply
        initialMedications = medications
        let rows = medications?.map { Row($0, locale: locale) } ?? [Row()]
        initialRows = rows
        _rows = State(initialValue: rows)
    }

    var body: some View {
        NavigationStack {
            List {
                Group {
                    instructions

                    if rows.isEmpty {
                        Text("No daily medications")
                            .font(.subheadline)
                            .foregroundStyle(TidePalette.secondary)
                    }
                    ForEach($rows.enumerated(), id: \.element.wrappedValue.id) { index, row in
                        medicationFields(row, index: index)
                            .swipeActions {
                                removeButton(row.wrappedValue, index: index)
                            }
                            .contextMenu {
                                removeButton(row.wrappedValue, index: index)
                            }
                    }

                    addButton
                        .listRowSeparator(.hidden, edges: .bottom)
                }
                .listRowBackground(Color.clear)
                .listRowSeparatorTint(TidePalette.stroke)
                .listRowInsets(EdgeInsets(top: TideSpacing.sm, leading: TideSpacing.lg,
                                          bottom: TideSpacing.sm, trailing: TideSpacing.lg))
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .background { TideBackdrop() }
            .navigationTitle("Medication list")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", action: dismiss.callAsFunction)
                        .accessibilityIdentifier("medication-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark", action: complete)
                        .disabled(completedList == nil)
                        .accessibilityIdentifier("medication-done")
                }
            }
        }
        .tint(TidePalette.accent)
        .interactiveDismissDisabled(rows != initialRows)
    }

    private var instructions: some View {
        VStack(alignment: .leading, spacing: TideSpacing.xs) {
            Text("Starting \(day.formatted(.dateTime.weekday(.wide).month(.wide).day().locale(locale)))")
                .font(.headline)
                .foregroundStyle(TidePalette.ink)
            Text("Enter the total amount of each medication you take in a day.")
                .font(.subheadline)
                .foregroundStyle(TidePalette.secondary)
        }
    }

    private var addButton: some View {
        Button {
            let row = Row()
            rows.append(row)
            focusedField = .name(row.id)
        } label: {
            Label("Add medication", systemImage: "plus.circle.fill")
                .frame(minHeight: TideSpacing.touchTarget)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(TidePalette.accent)
        .accessibilityIdentifier("medication-add")
    }

    private func removeButton(_ row: Row, index: Int) -> some View {
        Button("Remove", systemImage: "trash", role: .destructive) {
            rows.removeAll { $0.id == row.id }
        }
        .accessibilityLabel(row.name.isEmpty ? Text("Remove medication") : Text("Remove \(row.name)"))
        .accessibilityIdentifier("medication-remove-\(index)")
    }

    private var completedList: [Medication]? {
        if rows.isEmpty { return initialMedications.map { _ in [] } }
        let medications = rows.compactMap { $0.medication(locale: locale) }
        return medications.count == rows.count ? medications : nil
    }

    private func medicationFields(_ row: Binding<Row>, index: Int) -> some View {
        let id = row.wrappedValue.id
        let doseLayout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: TideSpacing.sm))
            : AnyLayout(HStackLayout(alignment: .top, spacing: TideSpacing.lg))

        return VStack(alignment: .leading, spacing: TideSpacing.xs) {
            TextField("Medication name", text: row.name,
                      prompt: Text("Medication name").foregroundStyle(TidePalette.secondary))
                .font(.body.weight(.semibold))
                .autocorrectionDisabled()
                .focused($focusedField, equals: .name(id))
                .submitLabel(.next)
                .onSubmit { focusedField = .amount(id) }
                .frame(minHeight: TideSpacing.touchTarget)
                .accessibilityIdentifier("medication-name-\(index)")

            doseLayout {
                doseField("Total per day") {
                    TextField("Total per day", text: row.amount,
                              prompt: Text("Amount").foregroundStyle(TidePalette.secondary))
                        .monospacedDigit()
                        .keyboardType(.decimalPad)
                        .focused($focusedField, equals: .amount(id))
                        .accessibilityIdentifier("medication-amount-\(index)")
                }
                doseField("Unit") {
                    TextField("Unit", text: row.unit,
                              prompt: Text("Unit (e.g. mg)").foregroundStyle(TidePalette.secondary))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .accessibilityIdentifier("medication-unit-\(index)")
                }
            }
        }
        .textFieldStyle(.plain)
        .foregroundStyle(TidePalette.ink)
    }

    private func doseField(_ title: LocalizedStringKey, field: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.caption)
                .foregroundStyle(TidePalette.secondary)
                .accessibilityHidden(true)
            field()
                .frame(minHeight: TideSpacing.touchTarget)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func complete() {
        guard let list = completedList else { return }
        apply(list)
        dismiss()
    }

    private enum Field: Hashable {
        case name(UUID), amount(UUID)
    }

    private struct Row: Equatable, Identifiable {
        let id: UUID
        var name: String
        var amount: String
        var unit: String

        init(_ medication: Medication? = nil, locale: Locale = .current) {
            id = medication?.id ?? UUID()
            name = medication?.name ?? ""
            amount = medication?.formattedAmount(locale: locale) ?? ""
            unit = medication?.unit ?? ""
        }

        func medication(locale: Locale) -> Medication? {
            let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
            let unit = unit.trimmingCharacters(in: .whitespacesAndNewlines)
            let number = amount.trimmingCharacters(in: .whitespacesAndNewlines)
            let parser = Decimal.ParseStrategy(format: .number.locale(locale), lenient: false)
            let parts = number.components(separatedBy: locale.decimalSeparator ?? ".")
            // Foundation accepts a valid numeric prefix even with strict parsing.
            guard !name.isEmpty, !unit.isEmpty, parts.count <= 2,
                  parts.allSatisfy({ $0.unicodeScalars.allSatisfy(CharacterSet.decimalDigits.contains) }),
                  let amount = try? parser.parse(number), amount > 0 else { return nil }
            return Medication(id: id, name: name, amount: amount, unit: unit)
        }
    }
}
