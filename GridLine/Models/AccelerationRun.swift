//
//  AccelerationRun.swift
//  GridLine
//
//  Created by Kenton & Ethan.
//

import Foundation

// Current state of the 0-60 feature.
// Keeping this separate makes the UI pretty easy to understand.
enum AccelerationRunStatus: String, Equatable {

    case idle
    case waitingForStop
    case ready
    case running
    case completed
    case interrupted
}


// Everything the UI needs to know about the current 0-60 attempt.
struct AccelerationRun: Equatable {

    let status: AccelerationRunStatus

    let elapsedSeconds: TimeInterval
    let resultSeconds: TimeInterval?

    let startedAt: Date?
    let completedAt: Date?

    static let idle =
        AccelerationRun(
            status: .idle,
            elapsedSeconds: 0,
            resultSeconds: nil,
            startedAt: nil,
            completedAt: nil
        )
}
