//
//  SavedSession.swift
//  GridLine
//
//  Created by Kenton & Ethan.
//

import Foundation
import CoreLocation

// A lightweight version of an accepted route point.
// We only save what we need later to redraw the route.
struct SavedRoutePoint: Codable, Equatable {

    let latitude: Double
    let longitude: Double

    init(sample: LocationSample) {

        latitude = sample.latitude
        longitude = sample.longitude
    }

    var coordinate: CLLocationCoordinate2D {

        return CLLocationCoordinate2D(
            latitude: latitude,
            longitude: longitude
        )
    }
}


// One continuous trusted section of a saved drive.
// Keeping segments separate prevents us from drawing through GPS gaps.
struct SavedRouteSegment: Identifiable, Codable, Equatable {

    let id: UUID
    let points: [SavedRoutePoint]

    init(segment: RouteSegment) {

        id = segment.id

        var savedPoints: [SavedRoutePoint] = []

        for sample in segment.samples {

            let savedPoint = SavedRoutePoint(
                sample: sample
            )

            savedPoints.append(savedPoint)
        }

        points = savedPoints
    }

    var coordinates: [CLLocationCoordinate2D] {

        var result: [CLLocationCoordinate2D] = []

        for point in points {

            let coordinate = CLLocationCoordinate2D(
                latitude: point.latitude,
                longitude: point.longitude
            )

            result.append(coordinate)
        }

        return result
    }
}


// Everything needed to display a completed session again
// after the app has been closed and reopened.
struct SavedSession: Identifiable, Codable, Equatable {

    let id: UUID

    let startedAt: Date
    let endedAt: Date

    let elapsedSeconds: TimeInterval
    let totalDistanceMeters: Double

    let averageSpeedMetersPerSecond: Double
    let maximumSpeedMetersPerSecond: Double?
    let zeroToSixtySeconds: TimeInterval?

    let acceptedSampleCount: Int
    let rejectedSampleCount: Int

    let routeSegments: [SavedRouteSegment]

    init(
        id: UUID = UUID(),
        startedAt: Date,
        endedAt: Date,
        statistics: SessionStatistics,
        routeSegments: [RouteSegment],
        zeroToSixtySeconds: TimeInterval? = nil
    ){

        self.zeroToSixtySeconds =
            zeroToSixtySeconds
        self.id = id

        self.startedAt = startedAt
        self.endedAt = endedAt

        elapsedSeconds =
            statistics.elapsedSeconds

        totalDistanceMeters =
            statistics.totalDistanceMeters

        averageSpeedMetersPerSecond =
            statistics.averageSpeedMetersPerSecond

        maximumSpeedMetersPerSecond =
            statistics.maximumSpeedMetersPerSecond

        acceptedSampleCount =
            statistics.acceptedSampleCount

        rejectedSampleCount =
            statistics.rejectedSampleCount

        var savedSegments: [SavedRouteSegment] = []

        for segment in routeSegments {

            let savedSegment = SavedRouteSegment(
                segment: segment
            )

            savedSegments.append(savedSegment)
        }

        self.routeSegments = savedSegments
    }

    // MARK: - Display Values

    var totalDistanceMiles: Double {

        return totalDistanceMeters
            / SessionMetrics.metersPerMile
    }

    var averageSpeedMPH: Double {

        return averageSpeedMetersPerSecond
            
MovementMetrics.metersPerSecondToMPH}

    var maximumSpeedMPH: Double? {

        guard let maximumSpeedMetersPerSecond else {
            return nil
        }

        return maximumSpeedMetersPerSecond
            
MovementMetrics.metersPerSecondToMPH}

    var routePointCount: Int {

        var total = 0

        for segment in routeSegments {

            total += segment.points.count
        }

        return total
    }
}
