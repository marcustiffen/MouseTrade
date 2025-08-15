import SwiftUI
import Foundation



struct BackgroundColour: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                Color.mouseTradeBlue
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .ignoresSafeArea()
            )
    }
}



extension View {
    func backgroundColour() -> some View {
        modifier(BackgroundColour())
    }
}



struct CustomTextField: View {
    var placeholder: String
    var image: String?
    @Binding var text: String
    
    
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 20) {
                if let image {
                    Image(systemName: image)
                        .foregroundStyle(.white)
                        .frame(width: 20, height: 20)
                }
                TextField("", text: $text, prompt: Text(placeholder).foregroundStyle(.white))
                    .foregroundStyle(.white)
                    .frame(height: 50)
            }
            Rectangle()
                .fill(.white)
                .frame(height: 2)
        }
    }
}
