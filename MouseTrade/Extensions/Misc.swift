import Foundation
import SwiftUI

// MARK: - Validation Result Structure

struct ShiftTradeValidationResult {
    let isValid: Bool
    let errors: [ShiftTradeValidationError]
    let warnings: [String]
    
    var hasWarnings: Bool {
        !warnings.isEmpty
    }
    
    var primaryError: ShiftTradeValidationError? {
        errors.first
    }
    
    var allErrorMessages: [String] {
        errors.compactMap { $0.localizedDescription }
    }
    
    var combinedMessage: String {
        let errorText = allErrorMessages.joined(separator: "\n")
        let warningText = warnings.joined(separator: "\n")
        
        if !errorText.isEmpty && !warningText.isEmpty {
            return "\(errorText)\n\nWarnings:\n\(warningText)"
        } else if !errorText.isEmpty {
            return errorText
        } else if !warningText.isEmpty {
            return "Warnings:\n\(warningText)"
        } else {
            return "Trade request is valid"
        }
    }
}

// MARK: - Date Extensions for Week Handling

extension Date {
    
    /// Get the start of the week (Sunday) for this date
    var startOfWeek: Date {
        let calendar = Calendar.current
        let weekday = calendar.component(.weekday, from: self)
        let daysFromSunday = weekday - 1
        return calendar.date(byAdding: .day, value: -daysFromSunday, to: calendar.startOfDay(for: self))!
    }
    
    /// Get the end of the week (Saturday 11:59:59 PM) for this date
    var endOfWeek: Date {
        let calendar = Calendar.current
        let startOfWeek = self.startOfWeek
        let endOfSaturday = calendar.date(byAdding: .day, value: 6, to: startOfWeek)!
        return calendar.date(byAdding: .second, value: 86399, to: endOfSaturday)!
    }
    
    /// Check if this date is in the same week as another date
    func isInSameWeek(as otherDate: Date) -> Bool {
        return self.startOfWeek == otherDate.startOfWeek
    }
    
    /// Get a formatted week range string
    var weekRangeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return "\(formatter.string(from: startOfWeek)) - \(formatter.string(from: endOfWeek))"
    }
    
    /// Get week number and year for this date
    var weekInfo: (week: Int, year: Int) {
        let calendar = Calendar.current
        let week = calendar.component(.weekOfYear, from: self)
        let year = calendar.component(.yearForWeekOfYear, from: self)
        return (week, year)
    }
}

// MARK: - SwiftUI View Modifiers

struct WeekIndicator: ViewModifier {
    let shift: Shift
    let targetShift: Shift?
    let showCompatibility: Bool
    
    func body(content: Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            content
            
            HStack {
                Text("Week: \(shift.date.weekRangeString)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                if showCompatibility, let targetShift = targetShift {
                    Spacer()
                    if shift.date.isInSameWeek(as: targetShift.date) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.caption)
                    } else {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
        }
    }
}

extension View {
    func weekIndicator(shift: Shift, targetShift: Shift? = nil, showCompatibility: Bool = false) -> some View {
        self.modifier(WeekIndicator(shift: shift, targetShift: targetShift, showCompatibility: showCompatibility))
    }
}

// MARK: - Helper Views

struct WeekCompatibilityView: View {
    let shift1: Shift
    let shift2: Shift
    
    private var areCompatible: Bool {
        shift1.date.isInSameWeek(as: shift2.date)
    }
    
    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text("Your shift")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(shift1.date.weekRangeString)
                    .font(.footnote)
            }
            
            Spacer()
            
            Image(systemName: areCompatible ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(areCompatible ? .green : .red)
                .font(.title2)
            
            Spacer()
            
            VStack(alignment: .trailing) {
                Text("Target shift")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(shift2.date.weekRangeString)
                    .font(.footnote)
            }
        }
        .padding()
        .background(areCompatible ? Color.green.opacity(0.1) : Color.red.opacity(0.1))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(areCompatible ? Color.green : Color.red, lineWidth: 1)
        )
    }
}

struct PendingPairIndicator: View {
    let pair: ShiftTradePair
    let manager: ShiftTradeManager
    
    var body: some View {
        if manager.isPairPending(pair) {
            HStack {
                Image(systemName: "clock.fill")
                    .foregroundColor(.orange)
                Text("Pending request exists")
                    .font(.caption)
                    .foregroundColor(.orange)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.orange.opacity(0.1))
            .cornerRadius(4)
        }
    }
}
