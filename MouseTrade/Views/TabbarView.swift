import SwiftUI


//struct TabbarView: View {
//    
//    @Binding var isAuthenticated: Bool
//    
//    @State private var selectedTab = 0
//    @EnvironmentObject var profileModel: ProfileModel
//    
//    
//    var body: some View {
//        VStack(spacing: 0) {
//            // Content Area
//            ZStack {
//                switch selectedTab {
//                case 0:
//                    NavigationStack {
//                        HomeView()
//                            .environmentObject(profileModel)
//                    }
//                case 1:
//                    NavigationStack {
//                        SearchView()
//                            .environmentObject(profileModel)
//                    }
//                case 2:
//                    NavigationStack {
//                        TradeView()
//                    }
//                case 3:
//                    NavigationStack {
//                        ProfileView(isAuthenticated: $isAuthenticated)
//                            .environmentObject(profileModel)
//                    }
//                default:
//                    EmptyView()
//                }
//            }
//            .frame(maxWidth: .infinity, maxHeight: .infinity)
//            
//            
//            HStack(spacing: 0) {
//                ForEach(0..<4) { index in
//                    Button {
//                        withAnimation {
//                            selectedTab = index
//                        }
//                    } label: {
//                        VStack(spacing: 0) {
//                            Image(systemName: getIcon(for: index) + ((selectedTab == index && selectedTab != 1) ? ".fill" : ""))
//                                .font(.system(size: 24))
//                                .frame(maxWidth: .infinity)
//                                .foregroundStyle(selectedTab == index ? .white : .gray)
//                                .padding(.vertical, 8)
//                            
//                            Text(getTabTitle(for: index))
//                                .font(.caption)
//                                .foregroundStyle(selectedTab == index ? .white : .gray)
//                                
//                        }
//                    }
//                }
//            }
//            .padding(.bottom, 20)
//            .frame(height: 80)
//            .background(Color.mouseTradeDarkBlue)
//        }
//        .navigationBarBackButtonHidden(true)
//        .ignoresSafeArea(.container)
//    }
//    
//    private func getIcon(for index: Int) -> String {
//        switch index {
//        case 0: return "house"
//        case 1: return "magnifyingglass"
//        case 2: return "arrow.left.arrow.right.circle"
//        case 3: return "person"
//        default: return ""
//        }
//    }
//    
//    private func getTabTitle(for index: Int) -> String {
//        switch index {
//        case 0: return "Home"
//        case 1: return "Search"
//        case 2: return "Trade"
//        case 3: return "Profile"
//        default: return ""
//        }
//    }
//}

struct TabbarView: View {
    
    @Binding var isAuthenticated: Bool
    
    @State private var selectedTab = 0
    @EnvironmentObject var profileModel: ProfileModel
    
    @State private var showCreateShiftSheet = false
    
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
                            .environmentObject(profileModel)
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
            
            // Custom Tab Bar
            HStack(spacing: 0) {
                ForEach(0..<5) { index in
                    if index == 2 {
                        // Plus Button
                        Button {
                            showCreateShiftSheet.toggle()
                        } label: {
                            Image(systemName: "plus.square.fill")
                                .font(.system(size: 36, weight: .bold))
                                .foregroundColor(.white)
                                .offset(y: -5) // make it float above the tab bar
                        }
                        .frame(maxWidth: .infinity)
                    } else {
                        // Normal Tabs
                        let tabIndex = index > 2 ? index - 1 : index
                        Button {
                            withAnimation {
                                selectedTab = tabIndex
                            }
                        } label: {
                            VStack(spacing: 0) {
                                Image(systemName: getIcon(for: tabIndex) + ((selectedTab == tabIndex && tabIndex != 1) ? ".fill" : ""))
                                    .font(.system(size: 20))
                                    .frame(maxWidth: .infinity)
                                    .foregroundStyle(selectedTab == tabIndex ? .white : .gray)
                                    .padding(.vertical, 8)
                                
                                Text(getTabTitle(for: tabIndex))
                                    .font(.system(size: 12))
                                    .foregroundStyle(selectedTab == tabIndex ? .white : .gray)
                            }
                        }
                    }
                }
            }
            .padding(.bottom, 20)
            .padding(.horizontal, 5)
            .frame(height: 80)
            .background(Color.mouseTradeDarkBlue)
        }
        .navigationBarBackButtonHidden(true)
        .ignoresSafeArea(.container)
        .sheet(isPresented: $showCreateShiftSheet, content: {
            NavigationStack {
                CreateShiftView(showCreateTradeSheet: $showCreateShiftSheet)
                    .environmentObject(profileModel)
            }
        })
    }
    
    
    private func getIcon(for index: Int) -> String {
        switch index {
        case 0: return "house"
        case 1: return "magnifyingglass"
        case 2: return "arrow.left.arrow.right.circle"
        case 3: return "person"
        default: return ""
        }
    }
    
    private func getTabTitle(for index: Int) -> String {
        switch index {
        case 0: return "Home"
        case 1: return "Search"
        case 2: return "Requests"
        case 3: return "Profile"
        default: return ""
        }
    }
}

