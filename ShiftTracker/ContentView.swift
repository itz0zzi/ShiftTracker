import SwiftUI

struct ShiftEntry: Identifiable, Codable {
    let id: UUID
    let title: String
    let amount: Double
    let date: Date

    init(id: UUID = UUID(), title: String, amount: Double, date: Date = Date()) {
        self.id = id
        self.title = title
        self.amount = amount
        self.date = date
    }
}

struct ContentView: View {
    @AppStorage("savedShiftsJSON") private var savedShiftsJSON: String = "[]"
    @State private var shifts: [ShiftEntry] = []
    @State private var titleInput: String = ""
    @State private var amountInput: String = ""
    @State private var dailyGoal: Double = 3000

    private var todayTotal: Double {
        let cal = Calendar.current
        return shifts
            .filter { cal.isDateInToday($0.date) }
            .reduce(0) { $0 + $1.amount }
    }

    private var allTimeTotal: Double {
        shifts.reduce(0) { $0 + $1.amount }
    }

    private var goalProgress: Double {
        guard dailyGoal > 0 else { return 0 }
        return min(todayTotal / dailyGoal, 1.0)
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Сегодня") {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(formatRub(todayTotal))
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                            Spacer()
                            Text("Цель: \(formatRub(dailyGoal))")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }

                        ProgressView(value: goalProgress)
                            .tint(todayTotal >= dailyGoal ? .green : .blue)

                        HStack {
                            Text("Всего за всё время:")
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(formatRub(allTimeTotal))
                                .fontWeight(.semibold)
                        }
                        .font(.footnote)
                    }
                    .padding(.vertical, 6)
                }

                Section("Добавить запись") {
                    TextField("Комментарий (например, Смена или Заказ)", text: $titleInput)
                    TextField("Сумма (₽)", text: $amountInput)
                        .keyboardType(.decimalPad)

                    Button {
                        addShift()
                    } label: {
                        Label("Сохранить сумму", systemImage: "plus.circle.fill")
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(parsedAmount == nil || parsedAmount! <= 0)
                }

                Section("История (\(shifts.count))") {
                    if shifts.isEmpty {
                        Text("Записей пока нет. Добавьте первую сумму выше.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(shifts) { item in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title.isEmpty ? "Смена" : item.title)
                                        .font(.body.weight(.medium))
                                    Text(item.date.formatted(date: .abbreviated, time: .shortened))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("+\(formatRub(item.amount))")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(.green)
                            }
                        }
                        .onDelete(perform: deleteShifts)
                    }
                }
            }
            .navigationTitle("Трекер смен")
            .onAppear(perform: loadShifts)
        }
    }

    private var parsedAmount: Double? {
        let normalized = amountInput
            .replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespaces)
        return Double(normalized)
    }

    private func addShift() {
        guard let value = parsedAmount, value > 0 else { return }
        let cleanTitle = titleInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let entry = ShiftEntry(
            title: cleanTitle.isEmpty ? "Смена" : cleanTitle,
            amount: value
        )
        withAnimation {
            shifts.insert(entry, at: 0)
        }
        saveShifts()
        titleInput = ""
        amountInput = ""
    }

    private func deleteShifts(at offsets: IndexSet) {
        withAnimation {
            shifts.remove(atOffsets: offsets)
        }
        saveShifts()
    }

    private func saveShifts() {
        if let data = try? JSONEncoder().encode(shifts),
           let json = String(data: data, encoding: .utf8) {
            savedShiftsJSON = json
        }
    }

    private func loadShifts() {
        guard let data = savedShiftsJSON.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([ShiftEntry].self, from: data) else {
            return
        }
        shifts = decoded
    }

    private func formatRub(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = "₽"
        formatter.maximumFractionDigits = value.truncatingRemainder(dividingBy: 1) == 0 ? 0 : 2
        return formatter.string(from: NSNumber(value: value)) ?? "\(Int(value)) ₽"
    }
}
