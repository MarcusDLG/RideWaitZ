import SwiftUI

@MainActor
struct ParkDetailView: View {
    let parkId: String
    let parkName: String
    @StateObject private var viewModel = ParkDetailViewModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack {
            if viewModel.hasLoadedLiveData {
                List {
                    if viewModel.liveLoadFailed || viewModel.scheduleLoadFailed {
                        Section {
                            if viewModel.liveLoadFailed {
                                Text("Couldn’t refresh rides and shows.")
                            }
                            if viewModel.scheduleLoadFailed {
                                Text("Couldn’t refresh park hours.")
                            }
                            Button("Retry", action: viewModel.retryParkData)
                        }
                    }
                    Section(header: Text("Rides Wait Times").foregroundColor(.accentColor)) {
                        ForEach(viewModel.sortedRides, id: \.id) { ride in
                            RideRowView(ride: ride)
                        }
                    }
                    Section(header: Text("Show Times").foregroundColor(.accentColor)) {
                        ForEach(viewModel.filteredShows, id: \.id) { show in
                            ShowRowView(show: show)
                        }
                    }
                    if let hours = viewModel.parkHours {
                        Section(header: Text("Park Hours").foregroundColor(.accentColor)) {
                            Text("Opening: \(viewModel.formatTime(hours.openingTime))")
                            Text("Closing: \(viewModel.formatTime(hours.closingTime))")
                        }
                    }
                }
            } else if viewModel.liveLoadFailed {
                Text("Couldn’t load rides and shows.")
                    .multilineTextAlignment(.center)
                Button("Retry", action: viewModel.retryParkData)
            } else {
                ProgressView()
            }
        }
        .onAppear {
            viewModel.loadParkData(parkId: parkId)
        }
        .onChange(of: scenePhase) {
            if scenePhase == .active {
                viewModel.loadParkData(parkId: parkId)
            }
        }
        .navigationTitle(parkName)
    }
}
