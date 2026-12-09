import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

struct ParkResponse: Codable {
    let liveData: [Ride]
}

struct Ride: Codable {
    let id: String
    let name: String
    let entityType: String
    let parkId: String?
    let queue: Queue?
    let status: String?
    let showtimes: [ShowSchedule]?
    let operatingHours: [OperatingHour]?
}
struct OperatingHour: Codable {
        let startTime: String?
        let endTime: String?
        let type: String?
}

struct ShowSchedule: Codable {
    let endTime: String?
    let startTime: String?
    let type: String
}

struct Queue: Codable {
    let STANDBY: Standby?
}

struct Standby: Codable {
    let waitTime: Int?
}

struct ScheduleResponse: Codable {
    let schedule: [Schedule]

    func operatingHours(on date: Date = Date()) -> Schedule? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "America/New_York")
        formatter.dateFormat = "yyyy-MM-dd"
        let parkDate = formatter.string(from: date)

        return schedule.first { $0.date == parkDate && $0.type == "OPERATING" }
    }
}

struct Schedule: Codable {
    let date: String
    let openingTime: String
    let closingTime: String
    let type: String
}

enum ThemeParksAPIError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpStatus(Int)
    case transport(Error)
    case decoding(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid park data URL."
        case .invalidResponse:
            return "Invalid response from ThemeParks.wiki."
        case .httpStatus(let status):
            return "ThemeParks.wiki returned HTTP \(status)."
        case .transport:
            return "Couldn’t connect to ThemeParks.wiki."
        case .decoding:
            return "Couldn’t read the park data."
        }
    }
}

final class ThemeParksAPI {
    typealias Transport = (URL) async throws -> (Data, URLResponse)

    static let shared = ThemeParksAPI()

    private let baseURL = "https://api.themeparks.wiki/v1/entity"
    private let transport: Transport

    init(transport: @escaping Transport = { url in try await URLSession.shared.data(from: url) }) {
        self.transport = transport
    }

    func fetchParkDetails(for parkId: String) async throws -> ParkResponse {
        try await request(parkId: parkId, endpoint: "live")
    }

    func fetchParkSchedule(for parkId: String) async throws -> ScheduleResponse {
        try await request(parkId: parkId, endpoint: "schedule")
    }

    func fetchParkDetails(for parkId: String, completion: @escaping (Result<ParkResponse, Error>) -> Void) {
        complete({ try await self.fetchParkDetails(for: parkId) }, completion: completion)
    }

    func fetchParkSchedule(for parkId: String, completion: @escaping (Result<ScheduleResponse, Error>) -> Void) {
        complete({ try await self.fetchParkSchedule(for: parkId) }, completion: completion)
    }

    private func request<Response: Decodable>(parkId: String, endpoint: String) async throws -> Response {
        try Task.checkCancellation()

        guard let url = URL(string: "\(baseURL)/\(parkId)/\(endpoint)") else {
            throw ThemeParksAPIError.invalidURL
        }

        let result: (Data, URLResponse)
        do {
            result = try await transport(url)
        } catch {
            if error is CancellationError || (error as? URLError)?.code == .cancelled {
                throw CancellationError()
            }
            try Task.checkCancellation()
            throw ThemeParksAPIError.transport(error)
        }

        try Task.checkCancellation()

        let (data, response) = result
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ThemeParksAPIError.invalidResponse
        }
        guard httpResponse.statusCode == 200 else {
            throw ThemeParksAPIError.httpStatus(httpResponse.statusCode)
        }

        let decoded: Response
        do {
            decoded = try JSONDecoder().decode(Response.self, from: data)
        } catch {
            try Task.checkCancellation()
            throw ThemeParksAPIError.decoding(error)
        }
        try Task.checkCancellation()
        return decoded
    }

    // Keep the existing view-model callbacks on the same request path.
    private func complete<Response>(
        _ operation: @escaping () async throws -> Response,
        completion: @escaping (Result<Response, Error>) -> Void
    ) {
        Task {
            do {
                completion(.success(try await operation()))
            } catch {
                completion(.failure(error))
            }
        }
    }
}
