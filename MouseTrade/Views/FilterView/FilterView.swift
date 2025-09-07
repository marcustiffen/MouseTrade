import SwiftUI


struct FilterView: View {
    @ObservedObject var viewModel: SearchViewModel
    @EnvironmentObject var landManager: LandManager
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        Form {
            Section(header: Text("Location Filters")) {
                Picker("Land", selection: $viewModel.selectedLand) {
                    Text("All").tag(nil as Land?)
                    
                    ForEach(landManager.lands, id: \.id) { land in
                        Text(land.id.replacingOccurrences(of: "_", with: " "))
                            .tag(Optional(land))
                    }
                }
                .onChange(of: viewModel.selectedLand) {
                    viewModel.selectedLocation = "All"
                }
                
                if viewModel.selectedLand != nil && !viewModel.availableLocations.isEmpty {
                    Picker("Location", selection: $viewModel.selectedLocation) {
                        ForEach(viewModel.availableLocations, id: \.self) { location in
                            Text(location).tag(Optional(location))
                        }
                    }
                    .onChange(of: viewModel.selectedLand) {
                        viewModel.selectedLocation = "All"
                    }
                }
            }
            
            Section(header: Text("Date & Time Filters")) {
                DatePicker(
                    "Select a specific date",
                    selection: Binding(
                        get: { viewModel.specificDate ?? Date() },
                        set: { viewModel.specificDate = $0 }
                    ),
                    displayedComponents: .date
                )
                
                // NEW: Time filtering section
                Toggle("Filter by Start Time", isOn: $viewModel.enableTimeFiltering)
                
                if viewModel.enableTimeFiltering {
                    DatePicker(
                        "Start Time",
                        selection: Binding(
                            get: { viewModel.startTime ?? Date() },
                            set: { viewModel.startTime = $0 }
                        ),
                        displayedComponents: .hourAndMinute
                    )
                    
                    DatePicker(
                        "End Time",
                        selection: Binding(
                            get: { viewModel.endTime ?? Date() },
                            set: { viewModel.endTime = $0 }
                        ),
                        displayedComponents: .hourAndMinute
                    )
                    
                    Text("Shows shifts that start between these times")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            if !viewModel.enableTimeFiltering {
                Section(header: Text("Duration")) {
                    HStack {
                        VStack {
                            Text("Min Length")
                            
                            Picker("Min Length", selection: $viewModel.minDurationTime) {
                                ForEach(0..<14, id: \.self) { length in
                                    Text("\(length)").tag(length)
                                }
                            }
                            .scrollContentBackground(.hidden)
                            .pickerStyle(WheelPickerStyle())
                        }
                        
                        VStack {
                            Text("Max Length")
                            
                            Picker("Max Length", selection: $viewModel.maxDurationTime) {
                                ForEach(0..<14, id: \.self) { length in
                                    Text("\(length)").tag(length)
                                }
                            }
                            .scrollContentBackground(.hidden)
                            .pickerStyle(WheelPickerStyle())
                        }
                    }
                }
            }
            
            Section(header: Text("Sort Options")) {
                Toggle("Sort by Date (Newest First)", isOn: $viewModel.sortByDateDescending)
            }
            
            Section {
                Button("Clear All Filters") {
                    Task {
                        await viewModel.clearFilters()
                    }
                }
                .foregroundColor(.red)
            }
        }
//        .onDisappear {
//            Task {
//                await viewModel.applyFilters()
//            }
//        }
        .navigationTitle("Filters")
        .navigationBarItems(
            leading: Button("Cancel") {
                presentationMode.wrappedValue.dismiss()
            }, trailing: Button(action: {
                Task {
                    await viewModel.applyFilters()
                    presentationMode.wrappedValue.dismiss()
                }
            }, label: {
                Text("Apply filters").bold()
            })
        )
    }
}
