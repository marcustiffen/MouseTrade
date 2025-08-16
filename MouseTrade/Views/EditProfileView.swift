import SwiftUI


@MainActor
class EditProfileViewModel: ObservableObject {
    @Published var showAlert = false
    @Published var alertMessage = ""
    @Published var alertTitle = ""
    
    
    func resetPassword(email: String) async throws {
        try await AuthenticationManager.shared.sendPasswordResetEmail(to: email)
        alertTitle = "Password Reset"
        alertMessage = "E-mail sent to send reset password link."
        showAlert = true
    }
    
    func updateSelectedLand(_ land: Land, uid: String) async throws {
        try await UserManager.shared.updateSelectedLand(uid: uid, selectedLand: land)
    }
    
    
    func updateName(_ name: String, uid: String) async throws {
        try await AuthenticationManager.shared.updateName(name: name)
        try await UserManager.shared.updateName(uid: uid, name: name)
    }
    
    func updateHubId(_ hubId: String, uid: String) async throws {
        try await UserManager.shared.updateHubId(uid: uid, hubId: hubId)
    }
}


struct EditProfileView: View {
    
    @EnvironmentObject var profileModel: ProfileModel
    @EnvironmentObject var landManager: LandManager
    
    @StateObject var viewModel = EditProfileViewModel()
    
    @State private var selectedLand: Land?
    @State var editingName: String
    @State var editingHubId: String
    
    @State private var isEditMode: Bool = false
    
    
    var body: some View {
        VStack {
            List {
                Section {
                    if !isEditMode {
                        Text("Name: \(profileModel.user?.name ?? "")")
                            .listRowBackground(Color.white.opacity(0.1))
                        Text("HubId: \(profileModel.user?.hubId ?? "")")
                            .listRowBackground(Color.white.opacity(0.1))
                        Text("Selected Land: \(profileModel.user?.selectedLand?.id.replacingOccurrences(of: "_", with: " ") ?? "")")
                            .listRowBackground(Color.white.opacity(0.1))
                    } else {
                        TextField("Edit your name", text: $editingName)
                            .listRowBackground(Color.white.opacity(0.1))
                        TextField("Edit your HubId", text: $editingHubId)
                            .listRowBackground(Color.white.opacity(0.1))
                        Picker("Edit your Land", selection: $selectedLand) {
                            Text("Select a Land").tag(nil as Land?)
                            
                            ForEach(landManager.lands, id: \.id) { land in
                                Text(land.id.replacingOccurrences(of: "_", with: " ")).tag(Optional(land))
                            }
                        }
                        .listRowBackground(Color.white.opacity(0.1))
                        .pickerStyle(.menu)
                        .onChange(of: selectedLand) {
                            print(selectedLand as Any)
                        }
                        
                    }
                }
                
                Section {
                    
                    Button {
                        Task {
                            try await viewModel.resetPassword(email: profileModel.user?.email ?? "")
                        }
                    } label: {
                        Text("Reset Password")
                    }
                    .listRowBackground(Color.white.opacity(0.1))
                }
            }
            .scrollContentBackground(.hidden) // hide default List background
            .background(Color.mouseTradeBlue) // your custom background
            .listStyle(.insetGrouped)
        }
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .backgroundColour()
        .alert(viewModel.alertTitle, isPresented: $viewModel.showAlert) {
            Button("OK") {
                viewModel.showAlert = false
            }
        } message: {
            Text(viewModel.alertMessage)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
//                Button {
//                    if !isEditMode {
//                        isEditMode = true
//                    } else if selectedLand != profileModel.user?.selectedLand {
//                        //commit changes
//                        Task {
//                            guard let selectedLand = selectedLand else { return }
//                            try await viewModel.updateSelectedLand(selectedLand, uid: profileModel.user?.uid ?? "")
//                            profileModel.user?.selectedLand = selectedLand
//                        }
//                        isEditMode = false
//                    } else if editingName != profileModel.user?.name {
//                        Task {
//                            try await viewModel.updateName(editingName, uid: profileModel.user?.uid ?? "")
//                            profileModel.user?.name = editingName
//                        }
//                        isEditMode = false
//                    } else if editingHubId != profileModel.user?.hubId {
//                        Task {
//                            try await viewModel.updateHubId(editingHubId, uid: profileModel.user?.uid ?? "")
//                            profileModel.user?.hubId = editingHubId
//                        }
//                        isEditMode = false
//                    } else {
//                        isEditMode = false
//                    }
//                } label: {
//                    Text(isEditMode == true ? "Done" : "Edit")
//                }
                
                Button {
                    if !isEditMode {
                        isEditMode = true
                    } else {
                        Task {
                            var didChangeSomething = false
                            
                            if selectedLand != profileModel.user?.selectedLand {
                                guard let selectedLand = selectedLand else { return }
                                try await viewModel.updateSelectedLand(selectedLand, uid: profileModel.user?.uid ?? "")
                                profileModel.user?.selectedLand = selectedLand
                                didChangeSomething = true
                            }
                            
                            if editingName != profileModel.user?.name {
                                try await viewModel.updateName(editingName, uid: profileModel.user?.uid ?? "")
                                profileModel.user?.name = editingName
                                didChangeSomething = true
                            }
                            
                            if editingHubId != profileModel.user?.hubId {
                                try await viewModel.updateHubId(editingHubId, uid: profileModel.user?.uid ?? "")
                                profileModel.user?.hubId = editingHubId
                                didChangeSomething = true
                            }
                            
                            if didChangeSomething {
                                isEditMode = false
                            } else {
                                isEditMode = false
                            }
                        }
                    }
                } label: {
                    Text(isEditMode ? "Done" : "Edit")
                }

            }
        }
        .onAppear {
            selectedLand = profileModel.user?.selectedLand
            print("\(String(describing: selectedLand))")
        }
    }
}
