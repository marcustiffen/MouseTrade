import SwiftUI



//struct ShiftRowView: View {
//    let shift: Shift
//    
//    var isSelected: Bool
//        
//    private let dateFormatter: DateFormatter = {
//        let formatter = DateFormatter()
//        formatter.dateStyle = .medium
//        formatter.timeStyle = .short
//        return formatter
//    }()
//    
//    private let dateOnlyFormatter: DateFormatter = {
//        let formatter = DateFormatter()
//        formatter.dateStyle = .medium
//        formatter.timeStyle = .none
//        return formatter
//    }()
//    
//    private let timeOnlyFormatter: DateFormatter = {
//        let formatter = DateFormatter()
//        formatter.dateStyle = .none
//        formatter.timeStyle = .short
//        return formatter
//    }()
//    
//    private let fullDateTimeFormatter: DateFormatter = {
//        let formatter = DateFormatter()
//        formatter.dateFormat = "dd MMM yyyy h:mma"
//        formatter.amSymbol = "am"
//        formatter.pmSymbol = "pm"
//        return formatter
//    }()
//
//    
//    var body: some View {
//            
//            VStack(alignment: .leading, spacing: 8) {
//                HStack(alignment: .center) {
//                    Text(shift.land.replacingOccurrences(of: "_", with: " ")).tag(Optional(shift.land))
//                        .font(.system(size: 20)).fontWeight(.bold)
//                        .foregroundColor(.primary)
//                        .lineLimit(3)
//                    
//                    Spacer()
//                    
//                    Text(shift.status.capitalized)
//                        .font(.system(size: 20))
//                        .fontWeight(.semibold)
//                        .padding(.horizontal, 4)
//                        .padding(.vertical, 2)
//                        .background(statusColor.opacity(0.2))
//                        .foregroundColor(statusColor)
//                        .cornerRadius(4)
//                }
//                
//                // Location Row
//                HStack {
//                    Image(systemName: "location.fill")
//                        .foregroundColor(.blue)
//                    
//                    Text(shift.location)
//                        .foregroundColor(.secondary)
//                    
//                    Spacer()
//                }
//                .font(.system(size: 16))
//                
//                // Date Row
//                HStack {
//                    Image(systemName: "calendar")
//                        .foregroundColor(.orange)
//                    
//                    Text(fullDateTimeFormatter.string(from: shift.date))
//                        .foregroundColor(.secondary)
//                }
//                .font(.system(size: 16))
//                
//                // Posted By Row
//                HStack {
//                    Image(systemName: "person.circle")
//                        .foregroundColor(.purple)
//                    
//                    Text("Posted by: \(shift.userName)")
//                        .foregroundColor(.secondary)
//                    
//                    Spacer()
//                    
//                    //                // Hub ID
//                    //                HStack(spacing: 4) {
//                    //                    Image(systemName: "building.2")
//                    //                        .foregroundColor(.cyan)
//                    //                        .font(.caption)
//                    //
//                    //                    Text("Hub: \(shift.hubId)")
//                    //                        .font(.caption)
//                    //                        .foregroundColor(.secondary)
//                    //                }
//                }
//                .font(.system(size: 16))
//                
//                // Accepted By (if applicable)
//                if shift.status == "accepted", let acceptedBy = shift.acceptedBy {
//                    HStack {
//                        Image(systemName: "person.crop.circle.fill")
//                            .foregroundColor(.green)
//                            .font(.caption)
//                        
//                        Text("Accepted by: \(acceptedBy.userName)")
//                            .font(.caption)
//                            .foregroundColor(.green)
//                            .fontWeight(.medium)
//                        
//                        Spacer()
//                        
//                        Text("Hub: \(acceptedBy.hubId)")
//                            .font(.caption2)
//                            .foregroundColor(.secondary)
//                    }
//                    .padding(.horizontal, 8)
//                    .padding(.vertical, 4)
//                    .background(Color.green.opacity(0.1))
//                    .cornerRadius(6)
//                }
//                
//                //            // Creation timestamp
//                //            HStack {
//                //                Image(systemName: "clock.arrow.circlepath")
//                //                    .foregroundColor(.gray)
//                //                    .font(.caption2)
//                //
//                //                Text("Created: \(shift.createdAt, formatter: dateFormatter)")
//                //                    .font(.caption2)
//                //                    .foregroundColor(.secondary)
//                //
//                //                Spacer()
//                //            }
//            }
//            .padding(.vertical, 8)
//            .padding(.horizontal, 4)
//            .background(Color(.systemBackground))
//            .cornerRadius(8)
//            //        .shadow(color: .gray.opacity(0.1), radius: 2, x: 0, y: 1)
//        
//    }
//    
//    private var statusColor: Color {
//        switch shift.status.lowercased() {
//        case "available":
//            return .green
//        case "accepted":
//            return .blue
//        case "pending":
//            return .orange
//        case "rejected":
//            return .red
//        default:
//            return .gray
//        }
//    }
//}

struct ShiftRowView: View {
    let shift: Shift
    var showHubIdButton: Bool
    
    @State private var showHubId: Bool = false
    
    @Binding var isEditMode: Bool
        
    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()
    
    private let dateOnlyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()
    
    private let timeOnlyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter
    }()
    
    private let fullDateTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd MMM yyyy h:mma"
        formatter.amSymbol = "am"
        formatter.pmSymbol = "pm"
        return formatter
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center) {
                Text(shift.land.replacingOccurrences(of: "_", with: " ")).tag(Optional(shift.land))
                    .font(.system(size: 20)).fontWeight(.bold)
                    .foregroundColor(.primary)
                    .lineLimit(3)
                
                Spacer()
                
                Text(shift.status.capitalized)
                    .font(.system(size: 20))
                    .fontWeight(.semibold)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 2)
                    .background(statusColor.opacity(0.2))
                    .foregroundColor(statusColor)
                    .cornerRadius(4)
            }
            
            // Location Row
            HStack {
                Image(systemName: "location.fill")
                    .foregroundColor(.blue)
                
                Text(shift.location)
                    .foregroundColor(.secondary)
                
                Spacer()
            }
            .font(.system(size: 16))
            
            // Date Row
            HStack {
                Image(systemName: "calendar")
                    .foregroundColor(.orange)
                
                Text(fullDateTimeFormatter.string(from: shift.date))
                    .foregroundColor(.secondary)
            }
            .font(.system(size: 16))
            
            HStack {
                Image(systemName: "clock")
                    .foregroundColor(.cyan)
                
                Text("\(shift.duration, specifier: "%.1f") hours")
                    .foregroundColor(.secondary)
            }
            .font(.system(size: 16))
            
            // Posted By Row
            HStack {
                Image(systemName: "person.circle")
                    .foregroundColor(.purple)
                
                Text("Posted by: \(shift.userName)")
                    .foregroundColor(.secondary)
                
                Spacer()
                
                if showHubIdButton == true {
                    if showHubId == false {
                        Button {
                            showHubId = true
                        } label: {
                            Text("Show HubId")
                        }
                    } else {
                        Button {
                            showHubId = false
                        } label: {
                            Text("\(shift.acceptedBy?.hubId ?? "Not accepted yet")")
                        }
                    }
                }
                if isEditMode == true {
                    HStack(spacing: 0) {
                        Text("Edit")
                        Image(systemName: "pencil")
                    }
                    .foregroundStyle(.blue)
                }
            }
            .font(.system(size: 16))
        }
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
//        .background(isSelected ? Color.blue.opacity(0.1) : Color(.systemBackground))
        .cornerRadius(8)
//        .overlay(
//            RoundedRectangle(cornerRadius: 8)
//                .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
//        )
    }
    
    private var statusColor: Color {
        switch shift.status.lowercased() {
        case "available":
            return .green
        case "unavailable":
            return .red
        default:
            return .gray
        }
    }
}

//struct ShiftRowView_Previews: PreviewProvider {
//    
//    let acceptedUser = AcceptedByUser(
//        userId: "user_789",
//        userName: "Bob Johnson",
//        hubId: "hub_456"
//    )
//    
//    
//    static var previews: some View {
//        let sampleShift = Shift(
//            id: "shift_001",
//            userId: "user_123",
//            userName: "Alice Smith",
//            hubId: "hub_456",
//            land: "FantasyLand",
//            location: "Classics Route 1 - Casey Jr, Pinocchio, Snow White",
//            date: Date().addingTimeInterval(3600), // 1 hour from now
//            status: "available",
//            createdAt: Date().addingTimeInterval(-86400), // 1 day ago
//            acceptedBy: nil
//        )
//        
//        return Group {
//            List {
//                ShiftRowView(shift: sampleShift)
//                    .previewLayout(.sizeThatFits)
//                    .padding()
//            }
//        }
//    }
//}

