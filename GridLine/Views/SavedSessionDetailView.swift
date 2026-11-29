//
//  SavedSessionDetailView.swift
//  GridLine
//
//  Created by Kenton & Ethan.
//

import SwiftUI

struct SavedSessionDetailView: View {

    let session: SavedSession

    var body: some View {

        ScrollView {

            VStack(spacing: 18) {

                summaryCard

                if !session
                    .routeSegments
                    .isEmpty {

                    routeCard
                }
            }
            .padding()
        }
        .background(
            Color(
                .systemGroupedBackground
            )
        )
        .navigationTitle(
            "Session Details"
        )
        .navigationBarTitleDisplayMode(
            .inline
        )
    }

    private var summaryCard: some View {

        VStack(
            alignment: .leading,
            spacing: 14
        ) {

            Label(
                "Saved Session",
                systemImage:
                    "checkered.flag"
            )
            .font(.headline)

            Text(
                session.startedAt.formatted(
                    date: .abbreviated,
                    time: .shortened
                )
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)

            Divider()

            summaryRow(
                title: "Elapsed Time",
                value:
                    formattedDuration(
                        session.elapsedSeconds
                    )
            )

            summaryRow(
                title: "Distance",
                value:
                    String(
                        format: "%.2f miles",
                        session
                            .totalDistanceMiles
                    )
            )

            summaryRow(
                title: "Average Speed",
                value:
                    String(
                        format: "%.1f MPH",
                        session
                            .averageSpeedMPH
                    )
            )

            summaryRow(
                title: "Maximum Speed",
                value:
                    maximumSpeedText
            )
            
            if let zeroToSixty =
                session.zeroToSixtySeconds {

                summaryRow(
                    title: "0–60 MPH",
                    value:
                        String(
                            format:
                                "%.2f sec",
                            zeroToSixty
                        )
                )
            }

            summaryRow(
                title: "Accepted Samples",
                value:
                    "\(session.acceptedSampleCount)"
            )

            summaryRow(
                title: "Filtered Readings",
                value:
                    "\(session.rejectedSampleCount)"
            )
        }
        .padding()
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(.background)
        .clipShape(
            RoundedRectangle(
                cornerRadius: 20
            )
        )
    }

    private var routeCard: some View {

        VStack(
            alignment: .leading,
            spacing: 12
        ) {

            Label(
                "Recorded Route",
                systemImage: "map"
            )
            .font(.headline)

            Text(routeDescription)
                .font(.footnote)
                .foregroundStyle(
                    .secondary
                )

            SavedRouteMapView(
                segments:
                    session.routeSegments
            )

            if session
                .routeSegments
                .count > 1 {

                Text(
                    "Separate route sections indicate a GPS interruption or recovery. Gridline does not connect the missing section."
                )
                .font(.footnote)
                .foregroundStyle(
                    .secondary
                )
            }
        }
        .padding()
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(.background)
        .clipShape(
            RoundedRectangle(
                cornerRadius: 20
            )
        )
    }

    private func summaryRow(
        title: String,
        value: String
    ) -> some View {

        HStack {

            Text(title)
                .foregroundStyle(
                    .secondary
                )

            Spacer()

            Text(value)
                .fontWeight(.semibold)
                .monospacedDigit()
        }
        .font(.subheadline)
    }

    private var maximumSpeedText: String {

        guard let speed =
                session.maximumSpeedMPH else {

            return "-- MPH"
        }

        return String(
            format: "%.1f MPH",
            speed
        )
    }

    private var routeDescription: String {

        let pointWord =
            session.routePointCount == 1
            ? "point"
            : "points"

        let segmentWord =
            session.routeSegments.count == 1
            ? "segment"
            : "segments"

        return
            "\(session.routePointCount) accepted route \(pointWord) across \(session.routeSegments.count) \(segmentWord)."
    }

    private func formattedDuration(
        _ seconds: TimeInterval
    ) -> String {

        let totalSeconds =
            Int(max(0, seconds))

        let hours =
            totalSeconds / 3600

        let minutes =
            (totalSeconds % 3600) / 60

        let remainingSeconds =
            totalSeconds % 60

        if hours > 0 {

            return String(
                format:
                    "%02d:%02d:%02d",
                hours,
                minutes,
                remainingSeconds
            )
        }

        return String(
            format:
                "%02d:%02d",
            minutes,
            remainingSeconds
        )
    }
}
