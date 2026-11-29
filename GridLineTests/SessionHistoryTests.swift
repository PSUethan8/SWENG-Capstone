//
//  SessionHistoryTests.swift
//  GridLineTests
//
//  Created by Kenton & Ethan.
//

import CoreLocation
import Foundation
import Testing
@testable import GridLine

@Suite("Sprint 4 - FR-14 Session History Tests")
@MainActor
struct SessionHistoryTests {

    // MARK: - Saved Session Model

    @Test("TC-58 saved session preserves statistics and route segments")
    func savedSessionPreservesSessionData() throws {

        let start =
            Date(timeIntervalSince1970: 2_000_000_000)

        let end =
            start.addingTimeInterval(120)

        let firstSample =
            makeSample(
                latitude: 40.8000,
                longitude: -77.8600,
                timestamp: start
            )

        let secondSample =
            makeSample(
                latitude: 40.8010,
                longitude: -77.8610,
                timestamp:
                    start.addingTimeInterval(10)
            )

        var routeSegment =
            RouteSegment(
                anchor: firstSample
            )

        routeSegment.append(
            secondSample
        )

        let statistics =
            SessionStatistics(
                elapsedSeconds: 120,
                totalDistanceMeters: 1_609.344,
                averageSpeedMetersPerSecond: 13.4112,
                maximumSpeedMetersPerSecond: 20,
                acceptedSampleCount: 2,
                rejectedSampleCount: 1
            )

        let savedSession =
            SavedSession(
                startedAt: start,
                endedAt: end,
                statistics: statistics,
                routeSegments: [
                    routeSegment
                ]
            )

        #expect(savedSession.startedAt == start)
        #expect(savedSession.endedAt == end)

        #expect(
            savedSession.elapsedSeconds == 120
        )

        #expect(
            abs(
                savedSession.totalDistanceMiles - 1
            ) < 0.0001
        )

        #expect(
            savedSession.acceptedSampleCount == 2
        )

        #expect(
            savedSession.rejectedSampleCount == 1
        )

        #expect(
            savedSession.routeSegments.count == 1
        )

        #expect(
            savedSession.routePointCount == 2
        )

        let savedSegment =
            try #require(
                savedSession.routeSegments.first
            )

        #expect(
            savedSegment.points.count == 2
        )

        #expect(
            savedSegment.points[0].latitude
            == firstSample.latitude
        )

        #expect(
            savedSegment.points[1].longitude
            == secondSample.longitude
        )
    }


    // MARK: - Local Persistence

    @Test("TC-59 session history saves and reloads from JSON")
    func sessionHistoryRoundTrip() throws {

        let fileURL =
            makeTemporaryHistoryURL()

        defer {
            try? FileManager.default
                .removeItem(
                    at:
                        fileURL
                            .deletingLastPathComponent()
                )
        }

        let firstStore =
            SessionHistoryStore(
                fileURL: fileURL
            )

        let session =
            makeSavedSession(
                startedAt:
                    Date(
                        timeIntervalSince1970:
                            2_000_000_000
                    ),
                endedAt:
                    Date(
                        timeIntervalSince1970:
                            2_000_000_060
                    )
            )

        try firstStore.saveSessions(
            sessions: [session]
        )

        // Use a fresh store instance to simulate
        // the application being closed and reopened.
        let secondStore =
            SessionHistoryStore(
                fileURL: fileURL
            )

        let loadedSessions =
            try secondStore.loadSessions()

        #expect(
            loadedSessions.count == 1
        )

        let loaded =
            try #require(
                loadedSessions.first
            )

        #expect(
            loaded.id == session.id
        )

        #expect(
            loaded.startedAt
            == session.startedAt
        )

        #expect(
            loaded.endedAt
            == session.endedAt
        )

        #expect(
            loaded.elapsedSeconds
            == session.elapsedSeconds
        )

        #expect(
            loaded.routePointCount
            == session.routePointCount
        )
    }


    @Test("TC-60 missing history file loads as an empty history")
    func missingHistoryLoadsEmpty() throws {

        let fileURL =
            makeTemporaryHistoryURL()

        let store =
            SessionHistoryStore(
                fileURL: fileURL
            )

        let sessions =
            try store.loadSessions()

        #expect(
            sessions.isEmpty
        )
    }


    // MARK: - ViewModel Integration

    @Test("TC-61 view model loads saved sessions newest first")
    func viewModelLoadsHistoryNewestFirst() throws {

        let older =
            makeSavedSession(
                startedAt:
                    Date(
                        timeIntervalSince1970:
                            2_000_000_000
                    ),
                endedAt:
                    Date(
                        timeIntervalSince1970:
                            2_000_000_060
                    )
            )

        let newer =
            makeSavedSession(
                startedAt:
                    Date(
                        timeIntervalSince1970:
                            2_000_001_000
                    ),
                endedAt:
                    Date(
                        timeIntervalSince1970:
                            2_000_001_060
                    )
            )

        let historyStore =
            TestSessionHistoryStore(
                sessions: [
                    older,
                    newer
                ]
            )

        let locationService =
            HistoryMockLocationService(
                authorizationStatus:
                    .authorizedWhenInUse
            )

        let viewModel =
            TrackingViewModel(
                locationService:
                    locationService,
                sessionHistoryStore:
                    historyStore
            )

        #expect(
            viewModel.savedSessions.count
            == 2
        )

        #expect(
            viewModel.savedSessions[0].id
            == newer.id
        )

        #expect(
            viewModel.savedSessions[1].id
            == older.id
        )
    }


    @Test("TC-62 completed session can be saved to history")
    func completedSessionCanBeSaved() {

        var currentTime =
            Date(
                timeIntervalSince1970:
                    2_000_000_000
            )

        let locationService =
            HistoryMockLocationService(
                authorizationStatus:
                    .authorizedWhenInUse
            )

        let historyStore =
            TestSessionHistoryStore()

        let viewModel =
            TrackingViewModel(
                locationService:
                    locationService,
                sessionHistoryStore:
                    historyStore,
                now: {
                    currentTime
                }
            )

        viewModel.startTracking()

        currentTime =
            currentTime
                .addingTimeInterval(30)

        viewModel.refreshClock()

        viewModel.stopTracking()

        #expect(
            viewModel.hasCompletedSession
        )

        viewModel.saveCompletedSession()

        #expect(
            viewModel.savedSessions.count
            == 1
        )

        #expect(
            historyStore.sessions.count
            == 1
        )

        #expect(
            viewModel.isCurrentSessionSaved
        )

        #expect(
            historyStore.saveCallCount
            == 1
        )
    }


    @Test("TC-63 completed session cannot be saved twice")
    func duplicateSaveIsIgnored() {

        var currentTime =
            Date(
                timeIntervalSince1970:
                    2_000_000_000
            )

        let locationService =
            HistoryMockLocationService(
                authorizationStatus:
                    .authorizedWhenInUse
            )

        let historyStore =
            TestSessionHistoryStore()

        let viewModel =
            TrackingViewModel(
                locationService:
                    locationService,
                sessionHistoryStore:
                    historyStore,
                now: {
                    currentTime
                }
            )

        viewModel.startTracking()

        currentTime =
            currentTime
                .addingTimeInterval(10)

        viewModel.stopTracking()

        viewModel.saveCompletedSession()
        viewModel.saveCompletedSession()

        #expect(
            viewModel.savedSessions.count
            == 1
        )

        #expect(
            historyStore.sessions.count
            == 1
        )

        #expect(
            historyStore.saveCallCount
            == 1
        )
    }


    @Test("TC-64 deleting a saved session updates memory and persistence")
    func deletingSavedSessionUpdatesStore() {

        let first =
            makeSavedSession(
                startedAt:
                    Date(
                        timeIntervalSince1970:
                            2_000_000_000
                    ),
                endedAt:
                    Date(
                        timeIntervalSince1970:
                            2_000_000_100
                    )
            )

        let second =
            makeSavedSession(
                startedAt:
                    Date(
                        timeIntervalSince1970:
                            2_000_001_000
                    ),
                endedAt:
                    Date(
                        timeIntervalSince1970:
                            2_000_001_100
                    )
            )

        let historyStore =
            TestSessionHistoryStore(
                sessions: [
                    first,
                    second
                ]
            )

        let locationService =
            HistoryMockLocationService(
                authorizationStatus:
                    .authorizedWhenInUse
            )

        let viewModel =
            TrackingViewModel(
                locationService:
                    locationService,
                sessionHistoryStore:
                    historyStore
            )

        #expect(
            viewModel.savedSessions.count
            == 2
        )

        // ViewModel sorts newest first, so index 0
        // should remove the second/newer session.
        viewModel.deleteSavedSessions(
            at: IndexSet(integer: 0)
        )

        #expect(
            viewModel.savedSessions.count
            == 1
        )

        #expect(
            historyStore.sessions.count
            == 1
        )

        #expect(
            viewModel.savedSessions[0].id
            == first.id
        )

        #expect(
            historyStore.sessions[0].id
            == first.id
        )

        #expect(
            historyStore.saveCallCount
            == 1
        )
    }


    // MARK: - Helpers

    private func makeSample(
        latitude: Double,
        longitude: Double,
        timestamp: Date
    ) -> LocationSample {

        let location =
            CLLocation(
                coordinate:
                    CLLocationCoordinate2D(
                        latitude: latitude,
                        longitude: longitude
                    ),
                altitude: 0,
                horizontalAccuracy: 5,
                verticalAccuracy: 5,
                course: -1,
                speed: -1,
                timestamp: timestamp
            )

        return LocationSample(
            location: location
        )
    }


    private func makeSavedSession(
        startedAt: Date,
        endedAt: Date
    ) -> SavedSession {

        let statistics =
            SessionStatistics(
                elapsedSeconds:
                    endedAt
                        .timeIntervalSince(
                            startedAt
                        ),
                totalDistanceMeters:
                    1_000,
                averageSpeedMetersPerSecond:
                    10,
                maximumSpeedMetersPerSecond:
                    15,
                acceptedSampleCount:
                    10,
                rejectedSampleCount:
                    2
            )

        return SavedSession(
            startedAt:
                startedAt,
            endedAt:
                endedAt,
            statistics:
                statistics,
            routeSegments: []
        )
    }


    private func makeTemporaryHistoryURL() -> URL {

        let directory =
            FileManager.default
                .temporaryDirectory
                .appendingPathComponent(
                    UUID().uuidString,
                    isDirectory: true
                )

        return directory
            .appendingPathComponent(
                "session-history.json"
            )
    }
}


// MARK: - Test Session Store

@MainActor
private final class TestSessionHistoryStore:
    SessionHistoryStoring {

    var sessions: [SavedSession]

    private(set)
    var loadCallCount = 0

    private(set)
    var saveCallCount = 0

    init(
        sessions: [SavedSession] = []
    ) {

        self.sessions = sessions
    }

    func loadSessions() throws
        -> [SavedSession] {

        loadCallCount += 1

        return sessions
    }

    func saveSessions(
        sessions: [SavedSession]
    ) throws {

        saveCallCount += 1

        self.sessions =
            sessions
    }
}


// MARK: - Test Location Service

@MainActor
private final class HistoryMockLocationService:
    LocationProviding {

    private(set)
    var authorizationStatus:
        CLAuthorizationStatus

    var onAuthorizationChange:
        ((CLAuthorizationStatus) -> Void)?

    var onLocationUpdate:
        ((CLLocation) -> Void)?

    var onError:
        ((Error) -> Void)?

    init(
        authorizationStatus:
            CLAuthorizationStatus
    ) {

        self.authorizationStatus =
            authorizationStatus
    }

    func requestAuthorization() {
        // Not needed for these tests.
    }

    func startUpdatingLocation() {
        // Not needed for these tests.
    }

    func stopUpdatingLocation() {
        // Not needed for these tests.
    }
}
