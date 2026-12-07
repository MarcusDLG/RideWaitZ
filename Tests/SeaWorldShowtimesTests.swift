import Foundation

@main
struct SeaWorldShowtimesTests {
    static func main() throws {
        // July in Orlando is UTC−4. Keep the device zone different from the park.
        NSTimeZone.default = TimeZone(secondsFromGMT: 0)!
        let now = try date("2026-07-18T16:00:00Z")

        let concertDay = try decode(concertDayJSON)
        let concert = try show(named: "Summer Concert Series", in: concertDay)
        let regularShow = try show(named: "Orca Encounter", in: concertDay)

        try expect(
            RideStatusHelper.getNextShowtime(for: concert, now: now),
            parkTime(try date("2026-07-18T21:15:00Z")),
            "Concert uses the earliest upcoming start, including fractional seconds"
        )
        try expect(
            RideStatusHelper.getNextShowtime(for: regularShow, now: now),
            parkTime(try date("2026-07-18T17:30:00Z")),
            "Regular SeaWorld show uses Orlando local time"
        )

        let nonConcertDay = try decode(nonConcertDayJSON)
        guard nonConcertDay.liveData.allSatisfy({ $0.name != concert.name }) else {
            throw TestFailure("The non-concert fixture must omit the concert")
        }
        let orca = try show(named: "Orca Encounter", in: nonConcertDay)
        try expect(
            RideStatusHelper.getNextShowtime(for: orca, now: now),
            parkTime(try date("2026-07-18T17:30:00Z")),
            "Regular shows still have showtimes on days without concerts"
        )
        for name in ["Dolphin Adventures", "Sea Lion & Otter Spotlight"] {
            let show = try show(named: name, in: nonConcertDay)
            try expect(
                RideStatusHelper.getNextShowtime(for: show, now: now),
                nil,
                "\(name) has no usable showtime"
            )
        }

        let schedule = try JSONDecoder().decode(ScheduleResponse.self, from: Data(scheduleJSON.utf8))
        let lateEvening = try date("2026-07-19T02:00:00Z")
        try expect(schedule.operatingHours(on: lateEvening)?.date, "2026-07-18", "Hours use the Orlando date")
        let afterMidnight = try date("2026-07-19T05:00:00Z")
        try expect(schedule.operatingHours(on: afterMidnight)?.date, nil, "Missing hours do not show a different day")

        print("SeaWorld showtime and park hours fixture checks passed.")
    }

    private static func decode(_ json: String) throws -> ParkResponse {
        try JSONDecoder().decode(ParkResponse.self, from: Data(json.utf8))
    }

    private static func show(named name: String, in response: ParkResponse) throws -> Ride {
        guard let show = response.liveData.first(where: { $0.entityType == "SHOW" && $0.name == name }) else {
            throw TestFailure("Missing show \(name)")
        }
        return show
    }

    private static func date(_ value: String) throws -> Date {
        guard let date = ISO8601DateFormatter().date(from: value) else {
            throw TestFailure("Invalid fixture date \(value)")
        }
        return date
    }

    private static func parkTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = TimeZone(identifier: "America/New_York")
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private static func expect(_ actual: String?, _ expected: String?, _ message: String) throws {
        guard actual == expected else {
            throw TestFailure("\(message). Expected \(expected ?? "nil"), got \(actual ?? "nil")")
        }
    }

    private struct TestFailure: Error, CustomStringConvertible {
        let description: String

        init(_ description: String) {
            self.description = description
        }
    }

    private static let concertDayJSON = """
    {
      "liveData": [
        {
          "id": "concert", "name": "Summer Concert Series", "entityType": "SHOW",
          "status": "OPERATING",
          "showtimes": [
            {"startTime": "2026-07-18T19:30:00-04:00", "endTime": null, "type": "PERFORMANCE"},
            {"startTime": null, "endTime": null, "type": "PERFORMANCE"},
            {"startTime": "2026-07-18T11:30:00-04:00", "type": "PERFORMANCE"},
            {"startTime": "2026-07-18T17:15:00.250-04:00", "type": "PERFORMANCE"}
          ]
        },
        {
          "id": "orca", "name": "Orca Encounter", "entityType": "SHOW",
          "status": "OPERATING",
          "showtimes": [
            {"startTime": "2026-07-18T13:30:00-04:00", "endTime": "2026-07-18T14:00:00-04:00", "type": "PERFORMANCE"}
          ]
        }
      ]
    }
    """

    private static let nonConcertDayJSON = """
    {
      "liveData": [
        {
          "id": "orca", "name": "Orca Encounter", "entityType": "SHOW",
          "showtimes": [{"startTime": "2026-07-18T13:30:00-04:00", "type": "PERFORMANCE"}]
        },
        {"id": "dolphin", "name": "Dolphin Adventures", "entityType": "SHOW"},
        {
          "id": "sea-lion", "name": "Sea Lion & Otter Spotlight", "entityType": "SHOW",
          "showtimes": [
            {"startTime": "unavailable", "type": "PERFORMANCE"},
            {"endTime": null, "type": "PERFORMANCE"},
            {"startTime": "2026-07-18T12:00:00-04:00", "type": "PERFORMANCE"}
          ]
        }
      ]
    }
    """

    private static let scheduleJSON = """
    {
      "schedule": [
        {"date": "2026-07-17", "openingTime": "2026-07-17T09:00:00-04:00", "closingTime": "2026-07-17T21:00:00-04:00", "type": "OPERATING"},
        {"date": "2026-07-18", "openingTime": "2026-07-18T10:00:00-04:00", "closingTime": "2026-07-18T22:00:00-04:00", "type": "OPERATING"}
      ]
    }
    """
}
