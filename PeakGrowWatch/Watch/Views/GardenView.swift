import SwiftUI

struct GardenView: View {
    @EnvironmentObject private var habitStore: HabitStore

    var body: some View {
        ScrollView {
            VStack(spacing: 9) {
                HStack {
                    Text("习惯花园").font(.headline)
                    Spacer()
                    Text("🔥 \(maxStreak) 天")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.orange)
                }

                ZStack {
                    PlantView(stage: habitStore.plantStage)
                    if habitStore.isPerfectDay {
                        Text("☀️")
                            .font(.system(size: 30))
                            .offset(x: 52, y: -50)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .frame(height: 132)

                HStack {
                    Text("Perfect Day")
                        .font(.system(size: 11, weight: .semibold))
                    Text("\(habitStore.completedToday) / \(habitStore.habits.count)")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    Spacer()
                    HStack(spacing: 5) {
                        ForEach(0..<habitStore.habits.count, id: \.self) { index in
                            Circle()
                                .fill(index < habitStore.completedToday ? Color.yellow : Color.gray.opacity(0.35))
                                .frame(width: 8, height: 8)
                        }
                    }
                }
                .padding(9)
                .background(Color.white.opacity(0.055))
                .clipShape(RoundedRectangle(cornerRadius: 13))

                ForEach(habitStore.habits) { habit in
                    HabitRow(habit: habit) {
                        habitStore.toggle(habit.id)
                    }
                }
            }
            .padding(.vertical, 4)
            .animation(.spring(response: 0.4, dampingFraction: 0.75), value: habitStore.plantStage)
        }
        .navigationTitle("花园")
    }

    private var maxStreak: Int {
        habitStore.habits.map { habitStore.streak(for: $0) }.max() ?? 0
    }
}

private struct HabitRow: View {
    let habit: Habit
    let action: () -> Void

    @EnvironmentObject private var habitStore: HabitStore

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                ZStack {
                    Circle()
                        .stroke(habit.isDone() ? Color.green : Color.gray.opacity(0.5), lineWidth: 2)
                        .frame(width: 20, height: 20)
                    if habit.isDone() {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.green)
                    }
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(habit.emoji) \(habit.name)")
                        .font(.system(size: 11, weight: .semibold))
                        .strikethrough(habit.isDone(), color: .gray)
                    Text(habit.detail)
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Text("\(habitStore.streak(for: habit))天")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.orange)
            }
            .padding(9)
            .background(Color.white.opacity(habit.isDone() ? 0.035 : 0.07))
            .clipShape(RoundedRectangle(cornerRadius: 13))
        }
        .buttonStyle(.plain)
    }
}
