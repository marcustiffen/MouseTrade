import SwiftUI


struct TabbarView: View {
    
    @Binding var isAuthenticated: Bool
    
    @State private var selectedTab = 0
    @EnvironmentObject var profileModel: ProfileModel
    
    
    var body: some View {
        VStack(spacing: 0) {
            // Content Area
            ZStack {
                switch selectedTab {
                case 0:
                    NavigationStack {
                        HomeView()
                            .environmentObject(profileModel)
                    }
                case 1:
                    NavigationStack {
                        SearchView()
                            .environmentObject(profileModel)
                    }
                case 2:
                    NavigationStack {
                        TradeView()
                    }
                case 3:
                    NavigationStack {
                        ProfileView(isAuthenticated: $isAuthenticated)
                            .environmentObject(profileModel)
                    }
                default:
                    EmptyView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
//            .backgroundColour()
            
            
            HStack(spacing: 0) {
                ForEach(0..<4) { index in
                    Button {
                        withAnimation {
                            selectedTab = index
                        }
                    } label: {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: getIcon(for: index) + ((selectedTab == index && selectedTab != 1) ? ".fill" : ""))
                                .font(.system(size: 24))
                                .frame(maxWidth: .infinity)
                                .foregroundStyle(selectedTab == index ? .white : .gray)
                                .padding(.vertical, 8)
                        }
                    }
                }
            }
            .padding(.bottom, 20)
            .frame(height: 80)
            .background(Color.mouseTradeDarkBlue)
        }
        .navigationBarBackButtonHidden(true)
        .ignoresSafeArea(.container)
    }
    
    private func getIcon(for index: Int) -> String {
        switch index {
        case 0: return "house"
        case 1: return "magnifyingglass"
        case 2: return "heart"
        case 3: return "person"
        default: return ""
        }
    }
}
