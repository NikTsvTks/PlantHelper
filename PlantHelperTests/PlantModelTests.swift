import Foundation
import Testing
@testable import PlantHelper

struct PlantModelTests {
    @Test func encodedIDSurvivesLegacyShapeAndRoundTrip() throws {
        let plant = Plant(name: "Фикус", species: "Ficus")
        let encoded = try JSONEncoder().encode(plant)
        let decoded = try JSONDecoder().decode(Plant.self, from: encoded)
        #expect(decoded == plant)
        #expect(decoded.id == plant.id)
    }

    @Test func readsIdentityFromPreviousCacheFormat() throws {
        let data = Data("""
        [{
          "id": "629B5412-F3A8-4F6F-A0C3-5EE76E72C2DC",
          "serverId": "fern",
          "name": "Папоротник",
          "species": "Nephrolepis",
          "dateAdded": 0,
          "wateringFrequency": "Еженедельно",
          "notes": "",
          "isHealthy": true,
          "isWatered": false,
          "location": ""
        }]
        """.utf8)
        let plant = try #require(JSONDecoder().decode([Plant].self, from: data).first)
        #expect(plant.id.uuidString == "629B5412-F3A8-4F6F-A0C3-5EE76E72C2DC")
        #expect(plant.serverId == "fern")
    }

    @Test func nextWateringUsesCalendarDaysAcrossDaylightSaving() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/New_York"))
        let beforeDST = try APIDate.parse("2024-03-09T22:00:00Z")
        let nextMorning = try APIDate.parse("2024-03-10T12:00:00Z")
        let previousDay = try APIDate.parse("2024-03-08T22:00:00Z")
        var plant = Plant(name: "Папоротник", species: "Nephrolepis", wateringFrequency: .daily)
        #expect(plant.daysUntilNextWatering(on: nextMorning, calendar: calendar) == 0)
        plant.lastWatered = beforeDST
        #expect(plant.daysUntilNextWatering(on: beforeDST, calendar: calendar) == 1)
        #expect(plant.daysUntilNextWatering(on: nextMorning, calendar: calendar) == 0)
        #expect(plant.daysUntilNextWatering(on: previousDay, calendar: calendar) == 2)
        #expect(plant.nextWateringDate(relativeTo: beforeDST, calendar: calendar) == calendar.startOfDay(for: nextMorning))
    }

    @Test func datesAcceptOffsetsAndFractionsAndRejectMalformedValues() throws {
        #expect(try APIDate.parse("2024-03-09T15:00:00Z") == APIDate.parse("2024-03-09T18:00:00.000+03:00"))
        #expect(throws: AppError.data) {
            _ = try PlantAdapter(namespace: "test").plant(from: makeDTO(date: "invalid"))
        }
        let record = try PlantAdapter(namespace: "test").plant(from: makeDTO())
        #expect(record.lastWatered == nil)
    }
}
