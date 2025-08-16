import SwiftUI
import WebKit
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


struct CustomSecureField: View {
    var placeholder: String
    var image: String?
    @Binding var text: String
    
    @State private var showPassword = false
    
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 20) {
                if let image {
                    Image(systemName: image)
                        .foregroundStyle(.white)
                        .frame(width: 20, height: 20)
                }
                if showPassword {
                    TextField("", text: $text, prompt: Text(placeholder).foregroundStyle(.white))
                        .textInputAutocapitalization(.never)
                        .foregroundStyle(.white)
                        .frame(height: 50)
                } else {
//                    SecureField("", text: $text, prompt: Text(placeholder).font(.h2).foregroundStyle(.syncGrey))
//                        .foregroundStyle(.syncBlack)
//                        .h2Style()
//                        .frame(height: 50)
//                        .padding(.trailing, 10)
                    SecureField("", text: $text, prompt: Text(placeholder).foregroundStyle(.white))
                        .textInputAutocapitalization(.never)
                        .foregroundStyle(.white)
                        .frame(height: 50)
                }
                
                Spacer()
                
                Button {
                    showPassword.toggle()
                } label: {
                    Image(systemName: showPassword ? "eye" : "eye.slash")
                        .foregroundStyle(.white)
                }
                .frame(width: 20, height: 20)
                .padding(.trailing, 4)
            }
            Rectangle()
                .fill(.white)
                .frame(height: 2)
        }
    }
}


struct CustomPicker<T: Hashable & Identifiable>: View {
    let title: String
    let options: [T]
    @Binding var selection: T?
    let display: (T) -> String
    
    var body: some View {
        Menu {
            ForEach(options) { option in
                Button {
                    selection = option
                } label: {
                    HStack {
                        Text(display(option))
                        if selection?.id == option.id {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        } label: {
            HStack {
                Text(selection.map(display) ?? title)
                    .foregroundColor(selection == nil ? .gray : .black)
                Spacer()
                Image(systemName: "chevron.down")
                    .foregroundColor(.gray)
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .shadow(radius: 1)
        }
    }
}




struct WebView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        return WKWebView()
    }
    
    func updateUIView(_ webView: WKWebView, context: Context) {

        let request = URLRequest(url: url)
        webView.load(request)
    }
}
