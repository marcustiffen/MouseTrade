import SwiftUI


//struct FilterTagView: View {
//    let text: String
//    
//    var body: some View {
//        Text(text)
//            .font(.caption)
//            .padding(.horizontal, 8)
//            .padding(.vertical, 4)
//            .background(Color.green.opacity(0.1))
//            .foregroundColor(.blue)
//            .cornerRadius(8)
//    }
//}


struct FilterTagView: View {
    let text: String
    
    var body: some View {
        Text(text)
            .font(.caption)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.blue.opacity(0.1))
            .foregroundColor(.blue)
            .clipShape(Capsule())
    }
}
