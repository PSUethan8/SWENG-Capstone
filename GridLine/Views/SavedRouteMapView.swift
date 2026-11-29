//
//  SavedRouteMapView.swift
//  GridLine
//
//  Created by Kenton & Ethan.
//

import SwiftUI
import MapKit
import CoreLocation

// Same idea as RouteMapView, but reads the lightweight route points
// stored with a completed session instead of live LocationSample objects.
struct SavedRouteMapView: View {

    let segments: [SavedRouteSegment]

    @State private var position:
        MapCameraPosition = .automatic

    var body: some View {

        Map(position: $position) {

            ForEach(segments) { segment in

                if segment.coordinates.count >= 2 {

                    MapPolyline(
                        coordinates:
                            segment.coordinates
                    )
                    .stroke(
                        .blue,
                        lineWidth: 4
                    )
                }
            }

            if let startCoordinate {

                Marker(
                    "Start",
                    coordinate:
                        startCoordinate
                )
            }

            if routePointCount > 1,
               let endCoordinate {

                Marker(
                    "End",
                    coordinate:
                        endCoordinate
                )
            }
        }
        .mapControls {

            MapCompass()

            MapScaleView()
        }
        .frame(height: 280)
        .clipShape(
            RoundedRectangle(
                cornerRadius: 18
            )
        )
        .onAppear {
            position = .automatic
        }
    }

    private var startCoordinate:
        CLLocationCoordinate2D? {

        segments
            .first?
            .points
            .first?
            .coordinate
    }

    private var endCoordinate:
        CLLocationCoordinate2D? {

        segments
            .last?
            .points
            .last?
            .coordinate
    }

    private var routePointCount: Int {

        segments.reduce(0) {
            $0 + $1.points.count
        }
    }
}
