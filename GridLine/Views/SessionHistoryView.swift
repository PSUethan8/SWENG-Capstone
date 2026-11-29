//
//  SessionHistoryView.swift
//  GridLine
//
//  Created by Kenton & Ethan.
//

import SwiftUI

struct SessionHistoryView: View {

    @EnvironmentObject
    private var tracking:
        TrackingViewModel

    var body: some View {

        Group {

            if tracking
                .savedSessions
                .isEmpty {

                emptyState

            } else {

                historyList
            }
        }
        .navigationTitle(
            "Session History"
        )
        .navigationBarTitleDisplayMode(
            .inline
        )
    }

    private var emptyState: some View {

        ContentUnavailableView(
            "No Saved Sessions",
            systemImage:
                "clock.arrow.circlepath",
            description:
                Text(
                    "Complete a tracking session and choose Save Session to keep it here."
                )
        )
    }

    private var historyList: some View {

        List {

            if let historyError =
                tracking.sessionHistoryError {

                Text(historyError)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }

            ForEach(
                tracking.savedSessions
            ) { session in

                NavigationLink {

                    SavedSessionDetailView(
                        session: session
                    )

                } label: {

                    historyRow(session: session)
                }
            }
            .onDelete(
                perform:
                    tracking.deleteSavedSessions
            )
        }
        .listStyle(.insetGrouped)
    }

    private func historyRow(
         session: SavedSession
    ) -> some View {

        VStack(
            alignment: .leading,
            spacing: 7
        ) {

            Text(
                session.startedAt.formatted(
                    date: .abbreviated,
                    time: .shortened
                )
            )
            .font(.headline)

            HStack(spacing: 14) {

                Label(
                    String(
                        format: "%.2f mi",
                        session
                            .totalDistanceMiles
                    ),
                    systemImage:
                        "road.lanes"
                )

                Label(
                    formattedDuration(
                        seconds: session.elapsedSeconds
                    ),
                    systemImage:
                        "stopwatch"
                )
            }
            .font(.subheadline)
            .foregroundStyle(
                .secondary
            )
        }
        .padding(
            .vertical,
            4
        )
    }

    private func formattedDuration(
         seconds: TimeInterval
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
            format: "%02d:%02d",
            minutes,
            remainingSeconds
        )
    }
}
