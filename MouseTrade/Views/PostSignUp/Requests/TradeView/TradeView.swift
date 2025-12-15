import SwiftUI



struct TradeView: View {
    @StateObject var viewModel = TradeViewModel()
    @EnvironmentObject var profileModel: ProfileModel
    
    var body: some View {
        VStack(spacing: 0) {
            if viewModel.isLoading {
                Spacer()
                ProgressView("Loading trade requests...")
                Spacer()
            } else if let errorMessage = viewModel.errorMessage {
                Spacer()
                Text(errorMessage)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
                    .padding()
                Spacer()
            } else if viewModel.incomingTradeRequests.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "arrow.up.arrow.down.circle")
                        .font(.system(size: 50))
                        .foregroundColor(.gray)
                    Text("No trade requests")
                        .font(.title2)
                        .foregroundColor(.gray)
                    Text("Trade requests will appear here")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                Spacer()
            } else {
                List {
                    Section(header: Text("Incoming Requests")) {
                        ForEach(viewModel.incomingTradeRequests, id: \.id) { trade in
                            IncomingTradeRequestRow(viewModel: viewModel, trade: trade)
                                .swipeActions(edge: .leading) {
                                    Button {
                                        viewModel.showAcceptTradeAlert(for: trade)
                                    } label: {
                                        Label("Accept", systemImage: "checkmark")
                                    }
                                    .tint(.green)
                                }
                                .swipeActions(edge: .trailing) {
                                    Button {
                                        viewModel.showDeclineTradeAlert(for: trade)
                                    } label: {
                                        Label("Decline", systemImage: "xmark")
                                    }
                                    .tint(.red)
                                }
                        }
                        .listRowBackground(Color.white.opacity(0.1))
                    }
                }
                .listStyle(.insetGrouped)               // Rounded grouped style
                .scrollContentBackground(.hidden)       // Hide default gray background
                .background(Color.clear)                // Let .backgroundColour() show
            }
        }
        .refreshable {
            viewModel.refreshData()
        }
        .backgroundColour()
        .navigationTitle("Trade Requests")
        .alert(viewModel.alertTitle, isPresented: $viewModel.showingAlert) {
            Button("Cancel", role: .cancel) {
                viewModel.pendingTradeAction = nil
            }
            Button("Confirm") {
                viewModel.pendingTradeAction?()
                viewModel.pendingTradeAction = nil
                viewModel.refreshData()
            }
        } message: {
            Text(viewModel.alertMessage)
        }
    }
}
