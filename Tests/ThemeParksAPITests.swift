import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

@main
struct ThemeParksAPITests {
    private static let parkID = "test-park"
    private static let liveData = Data("""
        {"liveData":[{"id":"ride-1","name":"Test Coaster","entityType":"ATTRACTION",
        "parkId":"test-park","status":"OPERATING","queue":{"STANDBY":{"waitTime":15}}}]}
        """.utf8)
    private static let scheduleData = Data("""
        {"schedule":[{"date":"2026-12-07","openingTime":"2026-12-07T09:00:00-05:00",
        "closingTime":"2026-12-07T21:00:00-05:00","type":"OPERATING"}]}
        """.utf8)

    static func main() async throws {
        try await decodesLiveData()
        try await decodesSchedule()
        try await classifiesFailures()
        try await normalizesURLCancellation()
        try await cancelsInFlightFetch()
        try await preservesCallbackResult()
        print("ThemeParksAPI fixture tests passed")
    }

    private static func decodesLiveData() async throws {
        let response = try await liveAPI().fetchParkDetails(for: parkID)
        try checkLiveData(response)
    }

    private static func decodesSchedule() async throws {
        let api = ThemeParksAPI { url in
            try check(url.absoluteString == "https://api.themeparks.wiki/v1/entity/\(parkID)/schedule", "Unexpected schedule URL: \(url)")
            return (scheduleData, httpResponse(for: url))
        }
        let response = try await api.fetchParkSchedule(for: parkID)
        try check(response.schedule.count == 1, "Expected one schedule entry")
        let entry = response.schedule[0]
        try check(entry.date == "2026-12-07", "Incorrect schedule date")
        try check(entry.type == "OPERATING", "Incorrect schedule type")
        try check(entry.openingTime == "2026-12-07T09:00:00-05:00", "Incorrect opening time")
        try check(entry.closingTime == "2026-12-07T21:00:00-05:00", "Incorrect closing time")
    }

    private static func classifiesFailures() async throws {
        let badJSON = ThemeParksAPI { url in
            (Data("not JSON".utf8), httpResponse(for: url))
        }
        let decodingError = try await parkDetailsError(from: badJSON)
        guard case .decoding(let cause) = decodingError, cause is DecodingError else {
            throw FixtureFailure("Expected a decoding error for invalid JSON, got \(decodingError)")
        }

        let nonHTTP = ThemeParksAPI { url in
            let response = URLResponse(url: url, mimeType: nil, expectedContentLength: 0, textEncodingName: nil)
            return (liveData, response)
        }
        let responseError = try await parkDetailsError(from: nonHTTP)
        guard case .invalidResponse = responseError else {
            throw FixtureFailure("Expected an invalid response error, got \(responseError)")
        }

        for status in [204, 503] {
            let non200 = ThemeParksAPI { url in
                (Data("not JSON".utf8), httpResponse(for: url, status: status))
            }
            let statusError = try await parkDetailsError(from: non200)
            guard case .httpStatus(let receivedStatus) = statusError, receivedStatus == status else {
                throw FixtureFailure("Expected HTTP status \(status), got \(statusError)")
            }
        }

        let offline = ThemeParksAPI { _ in
            throw URLError(.notConnectedToInternet)
        }
        let transportError = try await parkDetailsError(from: offline)
        guard case .transport(let cause) = transportError, (cause as? URLError)?.code == .notConnectedToInternet else {
            throw FixtureFailure("Expected a transport error with the offline cause, got \(transportError)")
        }
    }

    private static func normalizesURLCancellation() async throws {
        let api = ThemeParksAPI { _ in
            throw URLError(.cancelled)
        }
        do {
            _ = try await api.fetchParkSchedule(for: parkID)
            throw FixtureFailure("Expected URL cancellation to fail the request")
        } catch is CancellationError {
            return
        }
    }

    private static func cancelsInFlightFetch() async throws {
        let gate = TransportGate()
        let api = ThemeParksAPI { url in
            await gate.markStarted()
            try await Task.sleep(nanoseconds: 10_000_000_000)
            return (liveData, httpResponse(for: url))
        }
        let fetch = Task { try await api.fetchParkDetails(for: parkID) }
        await gate.waitUntilStarted()
        fetch.cancel()

        do {
            _ = try await fetch.value
            throw FixtureFailure("Expected task cancellation to fail the in-flight request")
        } catch is CancellationError {
            return
        }
    }

    private static func preservesCallbackResult() async throws {
        let api = liveAPI()
        let response: ParkResponse = try await withCheckedThrowingContinuation { continuation in
            api.fetchParkDetails(for: parkID) { result in
                continuation.resume(with: result)
            }
        }
        try checkLiveData(response)
    }

    private static func liveAPI() -> ThemeParksAPI {
        ThemeParksAPI { url in
            try check(url.absoluteString == "https://api.themeparks.wiki/v1/entity/\(parkID)/live", "Unexpected live URL: \(url)")
            return (liveData, httpResponse(for: url))
        }
    }

    private static func checkLiveData(_ response: ParkResponse) throws {
        try check(response.liveData.count == 1, "Expected one ride")
        let ride = response.liveData[0]
        try check(ride.id == "ride-1", "Incorrect ride ID")
        try check(ride.name == "Test Coaster", "Incorrect ride name")
        try check(ride.entityType == "ATTRACTION", "Incorrect ride type")
        try check(ride.parkId == parkID, "Incorrect park ID")
        try check(ride.status == "OPERATING", "Incorrect ride status")
        try check(ride.queue?.STANDBY?.waitTime == 15, "Incorrect ride wait time")
    }

    private static func parkDetailsError(from api: ThemeParksAPI) async throws -> ThemeParksAPIError {
        do {
            _ = try await api.fetchParkDetails(for: parkID)
        } catch let error as ThemeParksAPIError {
            return error
        }
        throw FixtureFailure("Expected a ThemeParksAPIError")
    }

    private static func httpResponse(for url: URL, status: Int = 200) -> HTTPURLResponse {
        HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)!
    }

    private static func check(_ condition: @autoclosure () -> Bool, _ message: String) throws {
        guard condition() else { throw FixtureFailure(message) }
    }
}

private struct FixtureFailure: Error, CustomStringConvertible {
    let description: String

    init(_ description: String) {
        self.description = description
    }
}

private actor TransportGate {
    private var started = false
    private var waiter: CheckedContinuation<Void, Never>?

    func markStarted() {
        started = true
        waiter?.resume()
        waiter = nil
    }

    func waitUntilStarted() async {
        guard !started else { return }
        await withCheckedContinuation { continuation in
            waiter = continuation
        }
    }
}
