import Foundation

@main
@MainActor
struct ParkDetailRefreshTests {
    static func main() async throws {
        try await retriesOnlyFailedEndpoints()
        try await retainsDataThroughFailedRefresh()
        try await ignoresSupersededParks()
        print("Park detail refresh checks passed.")
    }

    private static func retriesOnlyFailedEndpoints() async throws {
        let api = FakeParkAPI()
        let model = ParkDetailViewModel(api: api)

        model.loadParkData(parkId: "A")
        model.loadParkData(parkId: "A")
        try expect(api.liveParkIDs == ["A"] && api.scheduleParkIDs == ["A"], "Duplicate initial loads should coalesce")

        api.liveRequests[0].complete(.failure(FixtureError.unavailable))
        await drainMainQueue()
        try expect(model.liveLoadFailed && !model.hasLoadedLiveData, "An initial live failure should show the retry state")
        try expect(!model.scheduleLoadFailed, "A pending schedule request should not report failure")

        model.loadParkData(parkId: "A")
        try expect(api.liveParkIDs == ["A"] && api.scheduleParkIDs == ["A"], "Automatic refresh should coalesce while schedule is pending")
        model.retryParkData()
        model.retryParkData()
        try expect(api.liveParkIDs == ["A", "A"] && api.scheduleParkIDs == ["A"], "Retry should start one live request without restarting the pending schedule")

        api.liveRequests[1].complete(.success(liveResponse("first")))
        await drainMainQueue()
        try expect(model.hasLoadedLiveData && !model.liveLoadFailed, "Successful live retry should clear the error")
        try expect(model.sortedRides.map(\.id) == ["first-ride"] && model.filteredShows.map(\.id) == ["first-show"], "Ride and show rows should appear while hours are loading")

        api.scheduleRequests[0].complete(.failure(FixtureError.unavailable))
        await drainMainQueue()
        try expect(model.scheduleLoadFailed && !model.liveLoadFailed, "A schedule failure should be distinct from a live-data failure")
        try expect(model.hasLoadedLiveData && model.sortedRides.count == 1 && model.filteredShows.count == 1, "Schedule failure should preserve the list")

        model.retryParkData()
        try expect(api.liveParkIDs == ["A", "A"] && api.scheduleParkIDs == ["A", "A"], "Retry should refresh only failed schedule data")
        api.scheduleRequests[1].complete(.success(scheduleResponse(openingHour: "09")))
        await drainMainQueue()
        try expect(model.parkHours?.openingTime.hasSuffix("T09:00:00Z") == true && !model.scheduleLoadFailed, "Successful schedule retry should restore hours and clear its error")
    }

    private static func retainsDataThroughFailedRefresh() async throws {
        let api = FakeParkAPI()
        let model = ParkDetailViewModel(api: api)

        model.loadParkData(parkId: "A")
        try expect(api.liveParkIDs == ["A"] && api.scheduleParkIDs == ["A"], "Initial load should request both endpoints")
        api.scheduleRequests[0].complete(.success(scheduleResponse(openingHour: "09")))
        api.liveRequests[0].complete(.success(liveResponse("cached")))
        await drainMainQueue()

        model.loadParkData(parkId: "A")
        try expect(api.liveParkIDs == ["A", "A"] && api.scheduleParkIDs == ["A", "A"], "A later refresh should request fresh data")
        try expect(model.hasLoadedLiveData && model.sortedRides.map(\.id) == ["cached-ride"] && model.parkHours != nil, "Refreshing should keep the existing data visible")

        api.scheduleRequests[1].complete(.failure(FixtureError.unavailable))
        await drainMainQueue()
        try expect(model.scheduleLoadFailed && !model.liveLoadFailed, "A failed schedule refresh should surface on its own")
        api.liveRequests[1].complete(.failure(FixtureError.unavailable))
        await drainMainQueue()
        try expect(model.hasLoadedLiveData && model.liveLoadFailed && model.scheduleLoadFailed, "Refresh failures should be visible above existing data")
        try expect(model.sortedRides.map(\.id) == ["cached-ride"] && model.filteredShows.map(\.id) == ["cached-show"], "Failed refresh should keep existing rides and shows")
        try expect(model.parkHours?.openingTime.hasSuffix("T09:00:00Z") == true, "Failed schedule refresh should keep existing hours")

        model.retryParkData()
        try expect(api.liveParkIDs.count == 3 && api.scheduleParkIDs.count == 3, "Retry should restart both endpoints when both failed")
        api.liveRequests[2].complete(.success(ParkResponse(liveData: [])))
        api.scheduleRequests[2].complete(.success(scheduleResponse(openingHour: "10")))
        await drainMainQueue()
        try expect(!model.liveLoadFailed && !model.scheduleLoadFailed, "Successful retries should clear both errors")
        try expect(model.hasLoadedLiveData && model.sortedRides.isEmpty && model.filteredShows.isEmpty, "An empty live response is a successful load and replaces stale rows")
        try expect(model.parkHours?.openingTime.hasSuffix("T10:00:00Z") == true, "New hours should replace stale hours")
    }

    private static func ignoresSupersededParks() async throws {
        let api = FakeParkAPI()
        let model = ParkDetailViewModel(api: api)

        model.loadParkData(parkId: "A")
        try expect(api.liveParkIDs == ["A"] && api.scheduleParkIDs == ["A"], "Initial load should request park A")
        api.liveRequests[0].complete(.success(liveResponse("cached")))
        api.scheduleRequests[0].complete(.success(scheduleResponse(openingHour: "09")))
        await drainMainQueue()

        model.loadParkData(parkId: "A")
        model.loadParkData(parkId: "B")
        try expect(!model.hasLoadedLiveData && model.sortedRides.isEmpty && model.filteredShows.isEmpty && model.parkHours == nil, "Changing parks should clear prior data")
        try expect(!model.liveLoadFailed && !model.scheduleLoadFailed, "Changing parks should clear prior error state")
        model.loadParkData(parkId: "A")
        try expect(api.liveParkIDs == ["A", "A", "B", "A"] && api.scheduleParkIDs == ["A", "A", "B", "A"], "Returning to A should start a new pair of requests")

        api.liveRequests[1].complete(.success(liveResponse("stale-A")))
        api.scheduleRequests[1].complete(.failure(FixtureError.unavailable))
        await drainMainQueue()
        try expect(!model.hasLoadedLiveData && model.parkHours == nil && !model.scheduleLoadFailed, "A previous visit to the same park must not publish superseded results")
        model.loadParkData(parkId: "A")
        try expect(api.liveParkIDs.count == 4 && api.scheduleParkIDs.count == 4, "Superseded responses must not clear the new refresh's in-flight state")

        api.liveRequests[3].complete(.success(liveResponse("current-A")))
        api.scheduleRequests[3].complete(.success(scheduleResponse(openingHour: "10")))
        await drainMainQueue()
        api.liveRequests[2].complete(.failure(FixtureError.unavailable))
        api.scheduleRequests[2].complete(.success(scheduleResponse(openingHour: "11")))
        await drainMainQueue()
        try expect(model.sortedRides.map(\.id) == ["current-A-ride"] && !model.liveLoadFailed, "Late responses for another park must not overwrite current live state")
        try expect(model.parkHours?.openingTime.hasSuffix("T10:00:00Z") == true && !model.scheduleLoadFailed, "Late responses for another park must not overwrite current hours")
    }

    private static func drainMainQueue() async {
        await withCheckedContinuation { continuation in
            DispatchQueue.main.async { continuation.resume() }
        }
    }

    private static func liveResponse(_ name: String) -> ParkResponse {
        ParkResponse(liveData: [ride("\(name)-ride", type: "ATTRACTION"), ride("\(name)-show", type: "SHOW")])
    }

    private static func ride(_ id: String, type: String) -> Ride {
        Ride(id: id, name: id, entityType: type, parkId: nil, queue: nil, status: "OPERATING", showtimes: nil, operatingHours: nil)
    }

    private static func scheduleResponse(openingHour: String) -> ScheduleResponse {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "America/New_York")
        formatter.dateFormat = "yyyy-MM-dd"
        let now = Date()
        // Adjacent days keep this fixture valid across an Orlando midnight.
        let days = [-86_400.0, 0, 86_400].map { formatter.string(from: now.addingTimeInterval($0)) }
        return ScheduleResponse(schedule: days.map { date in
            Schedule(date: date, openingTime: "\(date)T\(openingHour):00:00Z", closingTime: "\(date)T22:00:00Z", type: "OPERATING")
        })
    }

    private static func expect(_ condition: Bool, _ message: String) throws {
        guard condition else { throw TestFailure(description: message) }
    }
}

private enum FixtureError: Error {
    case unavailable
}

private struct TestFailure: Error, CustomStringConvertible {
    let description: String
}

private final class FakeParkAPI: ParkDataFetching {
    struct Request<Response> {
        let parkId: String
        let complete: (Result<Response, Error>) -> Void
    }

    private(set) var liveRequests: [Request<ParkResponse>] = []
    private(set) var scheduleRequests: [Request<ScheduleResponse>] = []

    var liveParkIDs: [String] { liveRequests.map(\.parkId) }
    var scheduleParkIDs: [String] { scheduleRequests.map(\.parkId) }

    func fetchParkDetails(for parkId: String, completion: @escaping (Result<ParkResponse, Error>) -> Void) {
        liveRequests.append(Request(parkId: parkId, complete: completion))
    }

    func fetchParkSchedule(for parkId: String, completion: @escaping (Result<ScheduleResponse, Error>) -> Void) {
        scheduleRequests.append(Request(parkId: parkId, complete: completion))
    }
}
