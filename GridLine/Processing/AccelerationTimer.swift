//
//  AccelerationTimer.swift
//  GridLine
//
//  Created by Kenton & Ethan.
//

import Foundation

// Handles the actual 0-60 timing logic.
//
// The timer only receives movement values that already passed our
// normal GPS validation/filtering. This keeps questionable GPS data
// from starting or finishing an acceleration run.
struct AccelerationTimer {

    private struct Observation {

        let timestamp: Date
        let speedMetersPerSecond: Double
    }

    // We treat anything at or below 2 MPH as basically stopped.
    // GPS speed can move around slightly even when the vehicle is stationary.
    let stationaryThresholdMPH: Double

    let targetSpeedMPH: Double

    private(set) var run:
        AccelerationRun = .idle

    private var previousObservation:
        Observation?

    init(
        stationaryThresholdMPH: Double = 2,
        targetSpeedMPH: Double = 60
    ) {

        self.stationaryThresholdMPH =
            stationaryThresholdMPH

        self.targetSpeedMPH =
            targetSpeedMPH
    }

    // MARK: - Attempt Control

    mutating func reset() {

        run = .idle

        previousObservation = nil
    }

    mutating func arm() {

        // Once armed, the driver still has to be confirmed
        // near zero before we allow the timer to start.
        run =
            AccelerationRun(
                status: .waitingForStop,
                elapsedSeconds: 0,
                resultSeconds: nil,
                startedAt: nil,
                completedAt: nil
            )

        previousObservation = nil
    }

    mutating func interrupt() {

        // A GPS interruption makes an active attempt unreliable.
        switch run.status {

        case .waitingForStop,
             .ready,
             .running:

            run =
                AccelerationRun(
                    status: .interrupted,
                    elapsedSeconds:
                        run.elapsedSeconds,
                    resultSeconds: nil,
                    startedAt:
                        run.startedAt,
                    completedAt: nil
                )

        case .idle,
             .completed,
             .interrupted:

            break
        }

        previousObservation = nil
    }

    mutating func endSession() {

        // Keep a completed result available after Stop.
        // If the session ends halfway through a run, mark it interrupted.
        switch run.status {

        case .running:

            interrupt()
            return

        case .waitingForStop,
             .ready:

            run = .idle

        case .idle,
             .completed,
             .interrupted:

            break
        }

        previousObservation = nil
    }

    // MARK: - Speed Processing

    mutating func record(
        movement: MovementMetrics,
        timestamp: Date
    ) -> AccelerationRun {

        guard let speed =
                movement.speedMetersPerSecond,
              speed.isFinite,
              speed >= 0 else {

            return run
        }

        let observation =
            Observation(
                timestamp: timestamp,
                speedMetersPerSecond:
                    speed
            )

        // Ignore an older/duplicate timestamp.
        if let previousObservation,
           timestamp <=
            previousObservation.timestamp {

            return run
        }

        defer {

            previousObservation =
                observation
        }

        let speedMPH =
            speed
            * MovementMetrics
                .metersPerSecondToMPH

        switch run.status {

        case .idle,
             .completed,
             .interrupted:

            return run


        case .waitingForStop:

            // The timer cannot become ready until we
            // actually observe a near-stationary speed.
            if speedMPH <=
                stationaryThresholdMPH {

                run =
                    AccelerationRun(
                        status: .ready,
                        elapsedSeconds: 0,
                        resultSeconds: nil,
                        startedAt: nil,
                        completedAt: nil
                    )
            }


        case .ready:

            // Stay ready while the vehicle is still stopped.
            guard speedMPH >
                    stationaryThresholdMPH else {

                return run
            }

            // We need a trusted stationary observation immediately
            // before movement begins.
            guard let previousObservation,
                  previousObservation
                    .speedMetersPerSecond
                    * MovementMetrics
                        .metersPerSecondToMPH
                    <= stationaryThresholdMPH else {

                run =
                    AccelerationRun(
                        status:
                            .waitingForStop,
                        elapsedSeconds: 0,
                        resultSeconds: nil,
                        startedAt: nil,
                        completedAt: nil
                    )

                return run
            }

            // Use the last confirmed near-stop sample as the launch point.
            let startTime =
                previousObservation.timestamp

            let elapsed =
                max(
                    0,
                    timestamp
                        .timeIntervalSince(
                            startTime
                        )
                )

            run =
                AccelerationRun(
                    status: .running,
                    elapsedSeconds:
                        elapsed,
                    resultSeconds: nil,
                    startedAt:
                        startTime,
                    completedAt: nil
                )

            // Normally we will get several readings before 60,
            // but this also handles a very large sampling jump.
            if speedMPH >=
                targetSpeedMPH {

                completeRun(
                    previous:
                        previousObservation,
                    current:
                        observation,
                    startTime:
                        startTime
                )
            }


        case .running:

            guard let startTime =
                    run.startedAt else {

                reset()

                return run
            }

            // If the vehicle returns to near zero before 60,
            // treat the attempt as aborted and become ready again.
            if speedMPH <=
                stationaryThresholdMPH {

                run =
                    AccelerationRun(
                        status: .ready,
                        elapsedSeconds: 0,
                        resultSeconds: nil,
                        startedAt: nil,
                        completedAt: nil
                    )

                return run
            }

            if speedMPH >=
                targetSpeedMPH,
               let previousObservation {

                completeRun(
                    previous:
                        previousObservation,
                    current:
                        observation,
                    startTime:
                        startTime
                )

            } else {

                run =
                    AccelerationRun(
                        status: .running,
                        elapsedSeconds:
                            max(
                                0,
                                timestamp
                                    .timeIntervalSince(
                                        startTime
                                    )
                            ),
                        resultSeconds: nil,
                        startedAt:
                            startTime,
                        completedAt: nil
                    )
            }
        }

        return run
    }

    // MARK: - Completion

    private mutating func completeRun(
        previous: Observation,
        current: Observation,
        startTime: Date
    ) {

        let targetSpeedMetersPerSecond =
            targetSpeedMPH
            / MovementMetrics
                .metersPerSecondToMPH

        // GPS probably will not give us a sample at exactly 60.000 MPH.
        // Estimate where 60 occurred between the last two trusted samples.
        let completedAt =
            interpolatedCrossingTime(
                previous:
                    previous,
                current:
                    current,
                targetSpeedMetersPerSecond:
                    targetSpeedMetersPerSecond
            )

        let result =
            max(
                0,
                completedAt
                    .timeIntervalSince(
                        startTime
                    )
            )

        run =
            AccelerationRun(
                status: .completed,
                elapsedSeconds:
                    result,
                resultSeconds:
                    result,
                startedAt:
                    startTime,
                completedAt:
                    completedAt
            )
    }

    private func interpolatedCrossingTime(
        previous: Observation,
        current: Observation,
        targetSpeedMetersPerSecond: Double
    ) -> Date {

        let speedChange =
            current.speedMetersPerSecond
            - previous.speedMetersPerSecond

        let timeChange =
            current.timestamp
                .timeIntervalSince(
                    previous.timestamp
                )

        guard speedChange > 0,
              timeChange > 0,
              previous.speedMetersPerSecond
                < targetSpeedMetersPerSecond else {

            return current.timestamp
        }

        let fraction =
            (
                targetSpeedMetersPerSecond
                - previous.speedMetersPerSecond
            )
            / speedChange

        let clampedFraction =
            min(
                max(fraction, 0),
                1
            )

        return previous.timestamp
            .addingTimeInterval(
                timeChange
                * clampedFraction
            )
    }
}
