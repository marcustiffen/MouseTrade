import SwiftUI


struct SearchView: View {
    @EnvironmentObject var profileModel: ProfileModel
    @StateObject var searchViewModel = SearchViewModel()
    @State private var showFilters = false
    @State private var selectedShift: Shift? = nil
    
    var filteredShifts: [Shift] {
        let baseShifts = searchViewModel.shifts.filter { $0.userId != profileModel.user?.uid }
        
        if searchViewModel.searchText.isEmpty {
            return baseShifts
        } else {
            return baseShifts.filter { shift in
                shift.land.localizedCaseInsensitiveContains(searchViewModel.searchText) ||
                shift.location.localizedCaseInsensitiveContains(searchViewModel.searchText) ||
                shift.userName.localizedCaseInsensitiveContains(searchViewModel.searchText)
            }
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Clear All button
            HStack {
                Spacer()
                if hasActiveFilters {
                    Button("Clear All") {
                        Task { await searchViewModel.clearFilters() }
                    }
                    .foregroundColor(.red)
                    .font(.caption)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            
            // Active filters tags
            if hasActiveFilters {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(activeFilterTags, id: \.self) { tag in
                            FilterTagView(text: tag)
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom, 8)
            }
            
            // Content states
            if searchViewModel.isLoading && searchViewModel.shifts.isEmpty {
                Spacer()
                ProgressView("Loading shifts...")
                Spacer()
            } else if let errorMessage = searchViewModel.errorMessage {
                Spacer()
                Text(errorMessage)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
                    .padding()
                Spacer()
            } else if filteredShifts.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 50))
                        .foregroundColor(.gray)
                    Text("No shifts found")
                        .font(.title2)
                        .foregroundColor(.gray)
                    Text("Try adjusting your filters")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                Spacer()
            } else {
                // Shifts list
                List {
                    ForEach(filteredShifts, id: \.id) { shift in
                        ShiftRowWithTradeInfo(
                            shift: shift,
                            searchViewModel: searchViewModel,
                            currentUserId: profileModel.user?.uid ?? ""
                        )
                        .listRowBackground(Color.white.opacity(0.1))
                        .swipeActions(edge: .trailing) {
                            Button {
                                selectedShift = shift
                            } label: {
                                Label("Request Trade", systemImage: "arrow.up.arrow.down")
                            }
                            .tint(.blue)
                        }
                        .onAppear {
                            if searchViewModel.shouldLoadMore(currentShift: shift) {
                                searchViewModel.loadMoreShifts()
                            }
                        }
                    }
                    
                    if searchViewModel.isLoadingMore {
                        HStack {
                            Spacer()
                            ProgressView()
                                .scaleEffect(0.8)
                            Text("Loading more shifts...")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                        }
                        .listRowBackground(Color.white.opacity(0.1))
                        .padding(.vertical, 8)
                    }
                    
                    if !searchViewModel.hasMoreShifts && searchViewModel.shifts.count > 0 {
                        HStack {
                            Spacer()
                            Text("No more shifts to load")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                        }
                        .listRowBackground(Color.white.opacity(0.1))
                        .padding(.vertical, 8)
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(Color.clear)
            }
        }
        .refreshable {
            searchViewModel.refreshData()
        }
        .searchable(text: $searchViewModel.searchText, prompt: "Search")
        .backgroundColour()
        .navigationTitle("Search Shifts")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showFilters.toggle()
                } label: {
                    HStack(spacing: 5) {
                        Text("Filter")
                        Image(systemName: "line.3.horizontal.decrease.circle")
                    }
                    .foregroundStyle(.white)
                }
            }
        }
        .onAppear {
            let userId = profileModel.user?.uid ?? ""
            Task {
                await searchViewModel.loadTradeOptions(for: userId)
            }
        }
        .sheet(isPresented: $showFilters) {
            NavigationStack {
                FilterView(viewModel: searchViewModel)
            }
        }
        .sheet(item: $selectedShift) { shift in
            NavigationStack {
                ShiftTradeView(searchViewModel: searchViewModel, tradedShift: shift)
                    .environmentObject(profileModel)
            }
        }
    }
    
    // MARK: - Helpers
    
    private var hasActiveFilters: Bool {
        searchViewModel.selectedLand != nil ||
        (searchViewModel.selectedLocation != nil && searchViewModel.selectedLocation != "All") ||
        searchViewModel.specificDate != nil ||
        searchViewModel.enableTimeFiltering
    }
    
    private var activeFilterTags: [String] {
        var tags: [String] = []
        if let selectedLand = searchViewModel.selectedLand {
            tags.append("Land: \(selectedLand.id.replacingOccurrences(of: "_", with: " "))")
        }
        if let selectedLocation = searchViewModel.selectedLocation, selectedLocation != "All" {
            tags.append("Location: \(selectedLocation)")
        }
        if let specificDate = searchViewModel.specificDate {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            tags.append("Date: \(formatter.string(from: specificDate))")
        }
        
        // NEW: Time filter tags
        if searchViewModel.enableTimeFiltering {
            let timeFormatter = DateFormatter()
            timeFormatter.timeStyle = .short
            
            var timeTag = "Time: "
            if let startTime = searchViewModel.startTime {
                timeTag += timeFormatter.string(from: startTime)
            } else {
                timeTag += "Any"
            }
            
            if let endTime = searchViewModel.endTime {
                timeTag += " - \(timeFormatter.string(from: endTime))"
            }
            
            tags.append(timeTag)
        }
        
        return tags
    }
}
