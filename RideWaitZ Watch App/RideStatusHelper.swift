import Foundation

struct RideStatusHelper {
    static func rideStatus(for ride: Ride) -> String {
        
        // Add helper status for rides that have showtimes
        
        if let waitTime = ride.queue?.STANDBY?.waitTime {
            return "\(waitTime) min"
        }   else if ride.status == "DOWN" {
            return "Down"
        } else if ride.status == "OPERATING" {
            return "Open"
        } else if ride.status == "REFURBISHMENT" {
            return "Refurb."
        } else if ride.status == "CLOSED" {
            return "Closed"
        } else {
            return "N/A"
        }
    }

    static func showStatus(for show: Ride, withinParkHours: Bool) -> String {
        if !withinParkHours {
            return "Closed"
        } else if let nextShowtime = getNextShowtime(for: show) {
            return nextShowtime
        } else if let waitTime = show.queue?.STANDBY?.waitTime {
            return "\(waitTime) min"
        } else if show.status == "OPERATING" && show.showtimes?.isEmpty == true {
            return "Open - No Showtimes"
        } else {
            return "N/A"
        }
    }

    static func getNextShowtime(for show: Ride, now: Date = Date()) -> String? {
        let formatter = ISO8601DateFormatter()
        let fractionalFormatter = ISO8601DateFormatter()
        fractionalFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        let nextShowtime = show.showtimes?
            .compactMap(\.startTime)
            .compactMap { formatter.date(from: $0) ?? fractionalFormatter.date(from: $0) }
            .filter { $0 > now }
            .min()

        guard let nextShowtime else { return nil }

        // Every supported park is in the Orlando area.
        let displayFormatter = DateFormatter()
        displayFormatter.timeZone = TimeZone(identifier: "America/New_York")
        displayFormatter.timeStyle = .short
        return displayFormatter.string(from: nextShowtime)
    }
}
