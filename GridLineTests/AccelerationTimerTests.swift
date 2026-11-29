//
//  AccelerationTimerTests.swift
//  GridLineTests
//
//  Created by Kenton & Ethan.
//

import Foundation
import Testing
@testable import GridLine

@Suite("Sprint 4 - FR-15 0-60 Performance Tests")
@MainActor
struct AccelerationTimerTests {

    // MARK: - Arming and Readiness

    @Test("TC-67 arming waits for the vehicle to stop")
    func armingWaitsForStop() {

        var timer =
            AccelerationTimer()

        timer.arm()

        #expect(
            timer.run.status ==
            .waitingForStop
        )

        #expect(
            timer.run.resultSeconds == nil
        )
    }


    @Test("TC-68 timer does not become ready until speed is near zero")
    func timerRequiresStationaryReading() {

        var timer =
            AccelerationTimer()

        let start =
            Date(
                timeIntervalSince1970:
                    2_000_000_000
            )

        timer.arm()

        timer.record(
            movement:
                makeMovement(
                    mph: 12
                ),
            timestamp:
                start
        )

        #expect(
            timer.run.status ==
            .waitingForStop
        )

        timer.record(
            movement:
                makeMovement(
                    mph: 1
                ),
            timestamp:
                start
                    .addingTimeInterval(1)
        )

        #expect(
            timer.run.status ==
            .ready
        )
    }


    // MARK: - Run Start

    @Test("TC-69 acceleration begins after leaving the stationary threshold")
    func accelerationBeginsAfterLaunch() throws {

        var timer =
            AccelerationTimer()

        let start =
            Date(
                timeIntervalSince1970:
                    2_000_000_000
            )

        timer.arm()

        timer.record(
            movement:
                makeMovement(
                    mph: 0
                ),
            timestamp:
                start
        )

        #expect(
            timer.run.status ==
            .ready
        )

        timer.record(
            movement:
                makeMovement(
                    mph: 10
                ),
            timestamp:
                start
                    .addingTimeInterval(0.5)
        )

        #expect(
            timer.run.status ==
            .running
        )

        let startedAt =
            try #require(
                timer.run.startedAt
            )

        #expect(
            startedAt == start
        )

        #expect(
            abs(
                timer.run.elapsedSeconds
                - 0.5
            ) < 0.0001
        )
    }


    @Test("TC-70 running attempt updates elapsed time below 60 MPH")
    func runningAttemptUpdatesElapsedTime() {

        var timer =
            AccelerationTimer()

        let start =
            Date(
                timeIntervalSince1970:
                    2_000_000_000
            )

        timer.arm()

        timer.record(
            movement:
                makeMovement(
                    mph: 0
                ),
            timestamp:
                start
        )

        timer.record(
            movement:
                makeMovement(
                    mph: 10
                ),
            timestamp:
                start
                    .addingTimeInterval(1)
        )

        timer.record(
            movement:
                makeMovement(
                    mph: 45
                ),
            timestamp:
                start
                    .addingTimeInterval(4)
        )

        #expect(
            timer.run.status ==
            .running
        )

        #expect(
            abs(
                timer.run.elapsedSeconds
                - 4
            ) < 0.0001
        )

        #expect(
            timer.run.resultSeconds == nil
        )
    }


    // MARK: - 60 MPH Completion

    @Test("TC-71 reaching 60 MPH completes the run using interpolation")
    func reachingSixtyUsesInterpolation() throws {

        var timer =
            AccelerationTimer()

        let start =
            Date(
                timeIntervalSince1970:
                    2_000_000_000
            )

        timer.arm()

        // Confirm stationary.
        timer.record(
            movement:
                makeMovement(
                    mph: 0
                ),
            timestamp:
                start
        )

        // Begin acceleration.
        timer.record(
            movement:
                makeMovement(
                    mph: 10
                ),
            timestamp:
                start
                    .addingTimeInterval(1)
        )

        // Last reading below 60 MPH.
        timer.record(
            movement:
                makeMovement(
                    mph: 58
                ),
            timestamp:
                start
                    .addingTimeInterval(5)
        )

        // First reading above 60 MPH.
        timer.record(
            movement:
                makeMovement(
                    mph: 62
                ),
            timestamp:
                start
                    .addingTimeInterval(5.4)
        )

        #expect(
            timer.run.status ==
            .completed
        )

        let result =
            try #require(
                timer.run.resultSeconds
            )

        // 60 MPH is exactly halfway between
        // 58 and 62 MPH, so the estimated
        // crossing occurs at 5.2 seconds.
        #expect(
            abs(
                result - 5.2
            ) < 0.01
        )

        #expect(
            abs(
                timer.run.elapsedSeconds
                - 5.2
            ) < 0.01
        )
    }


    // MARK: - Aborted and Interrupted Runs

    @Test("TC-72 returning to a stop before 60 resets the attempt to ready")
    func abortedRunReturnsToReady() {

        var timer =
            AccelerationTimer()

        let start =
            Date(
                timeIntervalSince1970:
                    2_000_000_000
            )

        timer.arm()

        timer.record(
            movement:
                makeMovement(
                    mph: 0
                ),
            timestamp:
                start
        )

        timer.record(
            movement:
                makeMovement(
                    mph: 20
                ),
            timestamp:
                start
                    .addingTimeInterval(1)
        )

        #expect(
            timer.run.status ==
            .running
        )

        timer.record(
            movement:
                makeMovement(
                    mph: 1
                ),
            timestamp:
                start
                    .addingTimeInterval(3)
        )

        #expect(
            timer.run.status ==
            .ready
        )

        #expect(
            timer.run.resultSeconds == nil
        )

        #expect(
            timer.run.startedAt == nil
        )
    }


    @Test("TC-73 GPS interruption invalidates an active attempt")
    func interruptionInvalidatesAttempt() {

        var timer =
            AccelerationTimer()

        let start =
            Date(
                timeIntervalSince1970:
                    2_000_000_000
            )

        timer.arm()

        timer.record(
            movement:
                makeMovement(
                    mph: 0
                ),
            timestamp:
                start
        )

        timer.record(
            movement:
                makeMovement(
                    mph: 30
                ),
            timestamp:
                start
                    .addingTimeInterval(2)
        )

        #expect(
            timer.run.status ==
            .running
        )

        timer.interrupt()

        #expect(
            timer.run.status ==
            .interrupted
        )

        #expect(
            timer.run.resultSeconds == nil
        )
    }


    // MARK: - Session Completion and Reset

    @Test("TC-74 stopping the session preserves a completed 0-60 result")
    func completedResultSurvivesSessionEnd() throws {

        var timer =
            AccelerationTimer()

        let start =
            Date(
                timeIntervalSince1970:
                    2_000_000_000
            )

        timer.arm()

        timer.record(
            movement:
                makeMovement(
                    mph: 0
                ),
            timestamp:
                start
        )

        timer.record(
            movement:
                makeMovement(
                    mph: 30
                ),
            timestamp:
                start
                    .addingTimeInterval(2)
        )

        timer.record(
            movement:
                makeMovement(
                    mph: 60
                ),
            timestamp:
                start
                    .addingTimeInterval(5)
        )

        let resultBeforeStop =
            try #require(
                timer.run.resultSeconds
            )

        timer.endSession()

        #expect(
            timer.run.status ==
            .completed
        )

        let resultAfterStop =
            try #require(
                timer.run.resultSeconds
            )

        #expect(
            abs(
                resultBeforeStop
                - resultAfterStop
            ) < 0.0001
        )
    }


    @Test("TC-75 reset clears a previous 0-60 result")
    func resetClearsCompletedResult() {

        var timer =
            AccelerationTimer()

        let start =
            Date(
                timeIntervalSince1970:
                    2_000_000_000
            )

        timer.arm()

        timer.record(
            movement:
                makeMovement(
                    mph: 0
                ),
            timestamp:
                start
        )

        timer.record(
            movement:
                makeMovement(
                    mph: 65
                ),
            timestamp:
                start
                    .addingTimeInterval(5)
        )

        #expect(
            timer.run.status ==
            .completed
        )

        #expect(
            timer.run.resultSeconds != nil
        )

        timer.reset()

        #expect(
            timer.run.status ==
            .idle
        )

        #expect(
            timer.run.resultSeconds == nil
        )

        #expect(
            timer.run.startedAt == nil
        )

        #expect(
            timer.run.completedAt == nil
        )

        #expect(
            timer.run.elapsedSeconds == 0
        )
    }


    // MARK: - Helpers

    private func makeMovement(
        mph: Double
    ) -> MovementMetrics {

        var movement =
            MovementMetrics()

        movement.speedMetersPerSecond =
            mph
            / MovementMetrics
                .metersPerSecondToMPH

        movement.speedSource =
            .sensor

        return movement
    }
}
