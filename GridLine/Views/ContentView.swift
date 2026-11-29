//
//  ContentView.swift
//  GridLine
//
//  Created by Kenton & Ethan.
//

import SwiftUI
import CoreLocation

struct ContentView: View {

    @EnvironmentObject private var tracking: TrackingViewModel

    @Environment(\.dynamicTypeSize)
    private var dynamicTypeSize

    var body: some View {

        NavigationStack {

            ScrollView {

                VStack(spacing: 22) {

                    header

                    trackingStatusCard

                    // Main live values while the drive is running.
                    metrics

                    trackingButton
                    
                    // Sprint 4 - saved sessions stay available between app launches.
                    zeroToSixtyCard
                    
                    sessionHistoryLink
                    

                    // Sprint 3 - after Stop, give the user one clean place
                    // to review the important values from the drive.
                    if tracking.hasCompletedSession {
                        completedSessionSummary
                    }

                    // Sprint 3 - the route can update while tracking and
                    // remains visible after the session is completed.
                    if !tracking.routeSegments.isEmpty {
                        recordedRoute
                    }

                    locationDetails

                    if let errorMessage =
                        tracking.errorMessage {

                        errorCard(errorMessage)
                    }
                }
                .padding()
            }
            .background(
                Color(
                    .systemGroupedBackground
                )
            )
        }
    }

    // MARK: - Header

    private var header: some View {

        VStack(spacing: 10) {

            Image(
                systemName:
                    "location.north.circle.fill"
            )
            .font(
                .system(size: 58)
            )
            .symbolRenderingMode(
                .hierarchical
            )
            .foregroundStyle(.blue)

            Text("Gridline")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text(
                "Real-Time Vehicle Tracking"
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .padding(.top, 16)
    }

    // MARK: - Tracking Status

    private var trackingStatusCard: some View {

        VStack(
            alignment: .leading,
            spacing: 14
        ) {

            HStack {

                VStack(
                    alignment: .leading,
                    spacing: 5
                ) {

                    Text("TRACKING STATUS")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(
                            .secondary
                        )

                    Text(sessionStatusTitle)
                        .font(.title2)
                        .fontWeight(.semibold)
                }

                Spacer()

                Circle()
                    .fill(
                        sessionStatusColor
                    )
                    .frame(
                        width: 14,
                        height: 14
                    )
                    .accessibilityHidden(
                        true
                    )
            }

            // GPS quality matters while tracking, but once the session
            // is complete we do not need to show a live GPS state.
            if tracking.isTracking {
                gpsQualityRow
            }

            Divider()

            HStack {

                Image(
                    systemName:
                        authorizationIcon
                )

                Text(
                    authorizationDescription
                )

                Spacer()
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .padding()
        .background(.background)
        .clipShape(
            RoundedRectangle(
                cornerRadius: 20
            )
        )
    }

    private var gpsQualityRow: some View {

        VStack(
            alignment: .leading,
            spacing: 6
        ) {

            Label(
                tracking.gpsQuality.title,
                systemImage:
                    gpsQualityIcon
            )
            .font(.subheadline)
            .fontWeight(.semibold)
            .foregroundStyle(
                gpsQualityColor
            )

            if let guidance =
                tracking.gpsQuality.guidance {

                Text(guidance)
                    .font(.footnote)
                    .foregroundStyle(
                        .secondary
                    )
                    .fixedSize(
                        horizontal: false,
                        vertical: true
                    )
            }
        }
        .accessibilityElement(
            children: .combine
        )
        .accessibilityIdentifier("gpsQuality")
    }

    // MARK: - Live Metrics

    private var metricColumns: [GridItem] {

        // Larger accessibility text gets one card per row
        // so the values do not become cramped.
        let columnCount =
            dynamicTypeSize.isAccessibilitySize
            ? 1
            : 2

        return Array(
            repeating:
                GridItem(
                    .flexible(),
                    spacing: 12
                ),
            count: columnCount
        )
    }

    private var metrics: some View {

        LazyVGrid(
            columns: metricColumns,
            spacing: 12
        ) {

            metricCard(
                title: "Speed",
                value: speedText,
                unit: "MPH",
                icon: "speedometer"
            )

            metricCard(
                title: "Direction",
                value: courseText,
                unit:
                    tracking
                        .movement
                        .compassDirection
                    ?? "direction",
                icon:
                    "location.north.line"
            )

            metricCard(
                title: "Time",
                value:
                    formattedDuration(
                        tracking
                            .sessionMetrics
                            .elapsedSeconds
                    ),
                unit:
                    tracking.hasCompletedSession
                    ? "final"
                    : "elapsed",
                icon: "stopwatch"
            )

            metricCard(
                title: "Distance",
                value:
                    String(
                        format: "%.2f",
                        tracking
                            .sessionMetrics
                            .totalDistanceMiles
                    ),
                unit:
                    tracking.hasCompletedSession
                    ? "miles (final)"
                    : "miles",
                icon: "road.lanes"
            )

            metricCard(
                title: "Accuracy",
                value: accuracyText,
                unit: "meters (latest)",
                icon: "scope"
            )

            metricCard(
                title: "Samples",
                value:
                    "\(tracking.acceptedSamples.count) / \(tracking.samples.count)",
                unit:
                    "accepted / received",
                icon:
                    "dot.radiowaves.left.and.right"
            )
        }
    }

    private func metricCard(
        title: String,
        value: String,
        unit: String,
        icon: String
    ) -> some View {

        VStack(spacing: 8) {

            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.blue)
                .accessibilityHidden(true)

            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            Text(unit)
                .font(.caption)
                .foregroundStyle(
                    .secondary
                )
                .multilineTextAlignment(
                    .center
                )

            Text(title)
                .font(.caption2)
                .fontWeight(.medium)
        }
        .frame(
            maxWidth: .infinity
        )
        .padding(
            .vertical,
            18
        )
        .padding(
            .horizontal,
            8
        )
        .background(.background)
        .clipShape(
            RoundedRectangle(
                cornerRadius: 18
            )
        )
        .accessibilityElement(
            children: .ignore
        )
        .accessibilityLabel(title)
        .accessibilityValue(
            value == "--"
            ? "Unavailable"
            : "\(value) \(unit)"
        )
        .accessibilityIdentifier("metric.\(title)")
    }

    // MARK: - Tracking Button

    private var trackingButton: some View {

        Button {

            if tracking.isTracking {
                tracking.stopTracking()
            } else {
                tracking.startTracking()
            }

        } label: {

            HStack(spacing: 10) {

                Image(
                    systemName:
                        tracking.isTracking
                        ? "stop.fill"
                        : "location.fill"
                )

                Text(
                    tracking.isTracking
                    ? "Stop Tracking"
                    : "Start Tracking"
                )
                .fontWeight(.semibold)
            }
            .frame(
                maxWidth: .infinity
            )
            .padding()
        }
        .buttonStyle(
            .borderedProminent
        )
        .controlSize(.large)
        .tint(
            tracking.isTracking
            ? .red
            : .blue
        )
        .accessibilityIdentifier("trackingButton")
    }
    
    private var zeroToSixtyCard: some View {

        VStack(
            alignment: .leading,
            spacing: 14
        ) {

            HStack {

                Label(
                    "0–60 MPH",
                    systemImage:
                        "speedometer"
                )
                .font(.headline)

                Spacer()

                Text(
                    accelerationStatusText
                )
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(
                    accelerationStatusColor
                )
            }

            Divider()

            Text(
                accelerationDisplayText
            )
            .font(.system(
                size: 34,
                weight: .bold,
                design: .rounded
            ))
            .monospacedDigit()

            Text(
                accelerationGuidance
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .fixedSize(
                horizontal: false,
                vertical: true
            )

            Button {

                handleAccelerationButton()

            } label: {

                Label(
                    accelerationButtonTitle,
                    systemImage:
                        accelerationButtonIcon
                )
                .frame(
                    maxWidth: .infinity
                )
            }
            .buttonStyle(
                .borderedProminent
            )
            .disabled(
                !tracking.isTracking
            )

            Text(
                "Only use performance timing where it is safe and legal to do so."
            )
            .font(.caption2)
            .foregroundStyle(.secondary)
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
        .accessibilityIdentifier(
            "zeroToSixtyCard"
        )
    }
    
    // MARK: - Sprint 4 Session History

    private var sessionHistoryLink: some View {

        NavigationLink {

            SessionHistoryView()

        } label: {

            HStack(spacing: 12) {

                Image(
                    systemName:
                        "clock.arrow.circlepath"
                )
                .font(.title3)
                .foregroundStyle(.blue)

                VStack(
                    alignment: .leading,
                    spacing: 3
                ) {

                    Text("Session History")
                        .fontWeight(.semibold)

                    Text(historyCountText)
                        .font(.caption)
                        .foregroundStyle(
                            .secondary
                        )
                }

                Spacer()

                Image(
                    systemName:
                        "chevron.right"
                )
                .font(.caption)
                .foregroundStyle(.tertiary)
            }
            .padding()
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .background(.background)
            .clipShape(
                RoundedRectangle(
                    cornerRadius: 18
                )
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(
            "sessionHistoryLink"
        )
    }

    // MARK: - Sprint 3 Session Summary

    private var completedSessionSummary: some View {

        // Pull this out once so the code below stays easier to read.
        let statistics =
            tracking.sessionStatistics

        return VStack(
            alignment: .leading,
            spacing: 14
        ) {

            Label(
                "Session Summary",
                systemImage:
                    "checkered.flag"
            )
            .font(.headline)
            .accessibilityIdentifier("sessionSummary")

            Divider()

            summaryRow(
                title: "Elapsed Time",
                value:
                    formattedDuration(
                        statistics
                            .elapsedSeconds
                    )
            )

            summaryRow(
                title: "Distance",
                value:
                    String(
                        format: "%.2f miles",
                        statistics
                            .totalDistanceMiles
                    )
            )

            summaryRow(
                title: "Average Speed",
                value:
                    String(
                        format: "%.1f MPH",
                        statistics
                            .averageSpeedMPH
                    )
            )

            summaryRow(
                title: "Maximum Speed",
                value:
                    maximumSpeedText
            )
            
            if let result =
                tracking
                    .accelerationRun
                    .resultSeconds {

                summaryRow(
                    title: "0–60 MPH",
                    value:
                        String(
                            format:
                                "%.2f sec",
                            result
                        )
                )
            }
            
            summaryRow(
                title: "Accepted Samples",
                value:
                    "\(statistics.acceptedSampleCount)"
            )

            summaryRow(
                title: "Filtered Readings",
                value:
                    "\(statistics.rejectedSampleCount)"
            )
            
            Divider()

            Button {

                tracking.saveCompletedSession()

            } label: {

                Label(
                    tracking.isCurrentSessionSaved
                    ? "Session Saved"
                    : "Save Session",
                    systemImage:
                        tracking.isCurrentSessionSaved
                        ? "checkmark.circle.fill"
                        : "square.and.arrow.down"
                )
                .frame(
                    maxWidth: .infinity
                )
            }
            .buttonStyle(
                .borderedProminent
            )
            .disabled(
                tracking.isCurrentSessionSaved
            )
            .accessibilityIdentifier(
                "saveSessionButton"
            )

            if let historyError =
                tracking.sessionHistoryError {

                Text(historyError)
                    .font(.footnote)
                    .foregroundStyle(.red)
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

    // MARK: - Sprint 3 Recorded Route

    private var recordedRoute: some View {

        VStack(
            alignment: .leading,
            spacing: 14
        ) {

            Label(
                "Recorded Route",
                systemImage: "map"
            )
            .font(.headline)
            .accessibilityIdentifier("recordedRoute")

            // Small explanation so the user knows how much trusted
            // GPS data actually made it onto the map.
            Text(routeDescription)
                .font(.footnote)
                .foregroundStyle(
                    .secondary
                )
                .accessibilityIdentifier("route.description")

            RouteMapView(
                segments:
                    tracking.routeSegments
            )

            if tracking.routeSegments.count > 1 {

                // Multiple route sections mean GPS continuity was broken.
                // Instead of pretending we know the missing path, we show
                // the sections separately and explain why.
                Text(
                    "Separate route sections indicate a GPS interruption or recovery. Gridline does not draw distance across those gaps."
                )
                .font(.footnote)
                .foregroundStyle(
                    .secondary
                )
                .fixedSize(
                    horizontal: false,
                    vertical: true
                )
                .accessibilityIdentifier("route.gapNote")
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
                .accessibilityIdentifier("summary.\(title)")
        }
        .font(.subheadline)
    }

    // MARK: - Location Details

    private var locationDetails: some View {

        VStack(
            alignment: .leading,
            spacing: 14
        ) {

            Label(
                "Latest Accepted Location",
                systemImage:
                    "mappin.and.ellipse"
            )
            .font(.headline)

            Divider()

            if let sample =
                tracking.latestAcceptedSample {

                if tracking.isTracking &&
                    tracking.gpsQuality != .good {

                    // Keep showing the last trusted location instead of
                    // replacing it with an unreliable current reading.
                    Text(
                        "Last known location. Current GPS readings are not reliable."
                    )
                    .font(.footnote)
                    .foregroundStyle(
                        .orange
                    )
                    .fixedSize(
                        horizontal: false,
                        vertical: true
                    )
                }

                locationRow(
                    title: "Latitude",
                    value:
                        String(
                            format: "%.6f",
                            sample.latitude
                        )
                )

                locationRow(
                    title: "Longitude",
                    value:
                        String(
                            format: "%.6f",
                            sample.longitude
                        )
                )

                locationRow(
                    title: "Accuracy",
                    value:
                        String(
                            format: "%.1f meters",
                            sample
                                .horizontalAccuracy
                        )
                )

                if tracking.isTracking,
                   let age =
                    tracking
                        .secondsSinceLastAcceptedFix {

                    locationRow(
                        title: "Updated",
                        value:
                            freshnessText(age)
                    )
                }

                locationRow(
                    title:
                        "Filtered Readings",
                    value:
                        "\(tracking.rejectedSampleCount)"
                )

            } else {

                Text(
                    tracking.isTracking
                    ? "Waiting for a reliable location..."
                    : "Start a session to begin receiving location data."
                )
                .font(.subheadline)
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

    private func locationRow(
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
                .fontWeight(.medium)
                .monospacedDigit()
        }
        .font(.subheadline)
    }

    // MARK: - Error

    private func errorCard(
        _ message: String
    ) -> some View {

        Label(
            message,
            systemImage:
                "exclamationmark.triangle.fill"
        )
        .font(.subheadline)
        .foregroundStyle(.red)
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .padding()
        .background(
            Color.red.opacity(0.08)
        )
        .clipShape(
            RoundedRectangle(
                cornerRadius: 16
            )
        )
    }

    // MARK: - Display Helpers

    private var sessionStatusTitle: String {

        if tracking.isTracking {
            return "Session Active"
        }

        return tracking.hasCompletedSession
            ? "Session Complete"
            : "Ready"
    }

    private var sessionStatusColor: Color {

        guard tracking.isTracking else {
            return .gray
        }

        return tracking.gpsQuality == .good
            ? .green
            : .orange
    }

    private var gpsQualityIcon: String {

        switch tracking.gpsQuality {

        case .inactive:
            return "location.slash"

        case .acquiring:
            return
                "antenna.radiowaves.left.and.right"

        case .good:
            return
                "checkmark.circle.fill"

        case .poorAccuracy:
            return
                "exclamationmark.triangle.fill"

        case .temporarilyUnavailable:
            return
                "antenna.radiowaves.left.and.right.slash"

        case .permissionUnavailable:
            return
                "location.slash.fill"
        }
    }

    private var gpsQualityColor: Color {

        switch tracking.gpsQuality {

        case .inactive:
            return .secondary

        case .acquiring:
            return .blue

        case .good:
            return .green

        case .poorAccuracy,
             .temporarilyUnavailable:

            return .orange

        case .permissionUnavailable:
            return .red
        }
    }

    private var speedText: String {

        guard let speed =
                tracking.currentSpeedMPH else {
            return "--"
        }

        return String(
            format: "%.1f",
            speed
        )
    }

    private var courseText: String {

        guard let course =
                tracking
                    .movement
                    .courseDegrees else {
            return "--"
        }

        return String(
            format: "%.0f°",
            course
        )
    }

    private var accuracyText: String {

        guard let accuracy =
                tracking
                    .currentAccuracyMeters else {
            return "--"
        }

        return String(
            format: "%.1f",
            accuracy
        )
    }
    
    private var historyCountText: String {

        let count =
            tracking.savedSessions.count

        let word =
            count == 1
            ? "session"
            : "sessions"

        return "(count) saved (word)"
    }

    private var maximumSpeedText: String {

        // "--" and zero intentionally mean different things.
        // Zero can be a real stationary speed, while nil means the
        // session never had a trustworthy speed value.
        guard let speed =
                tracking
                    .sessionStatistics
                    .maximumSpeedMPH else {

            return "-- MPH"
        }

        return String(
            format: "%.1f MPH",
            speed
        )
    }

    private var routeDescription: String {

        // Count only accepted points that were actually placed
        // into one of our route sections.
        let sampleCount =
            tracking.routeSegments.reduce(0) {
                $0 + $1.samples.count
            }

        let segmentCount =
            tracking.routeSegments.count

        let segmentWord =
            segmentCount == 1
            ? "segment"
            : "segments"

        return
            "\(sampleCount) accepted route points across \(segmentCount) \(segmentWord)."
    }

    // mm:ss normally, then hh:mm:ss once the session passes one hour.
    private func formattedDuration(
        _ seconds: TimeInterval
    ) -> String {

        let totalSeconds =
            Int(
                max(0, seconds)
            )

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

    private func freshnessText(
        _ age: TimeInterval
    ) -> String {

        if age < 1 {
            return "Just now"
        }

        if age < 60 {
            return
                "\(Int(age)) sec ago"
        }

        return
            "\(formattedDuration(age)) ago"
    }
    
    // MARK: - Sprint 4 0-60 Helpers

    private var accelerationStatusText: String {

        switch tracking.accelerationRun.status {

        case .idle:
            return "Not Armed"

        case .waitingForStop:
            return "Waiting for Stop"

        case .ready:
            return "Ready"

        case .running:
            return "Running"

        case .completed:
            return "Complete"

        case .interrupted:
            return "Interrupted"
        }
    }


    private var accelerationStatusColor: Color {

        switch tracking.accelerationRun.status {

        case .idle:
            return .secondary

        case .waitingForStop:
            return .orange

        case .ready:
            return .green

        case .running:
            return .blue

        case .completed:
            return .green

        case .interrupted:
            return .red
        }
    }


    private var accelerationDisplayText: String {

        let run =
            tracking.accelerationRun

        switch run.status {

        case .ready:
            return "READY"

        case .running:
            return String(
                format: "%.2f sec",
                run.elapsedSeconds
            )

        case .completed:

            guard let result =
                    run.resultSeconds else {

                return "--"
            }

            return String(
                format: "%.2f sec",
                result
            )

        case .idle,
             .waitingForStop,
             .interrupted:

            return "--"
        }
    }


    private var accelerationGuidance: String {

        if !tracking.isTracking &&
            tracking.accelerationRun.status != .completed {

            return
                "Start a tracking session before arming the 0–60 timer."
        }

        switch tracking.accelerationRun.status {

        case .idle:

            return
                "Arm the timer when you are ready to begin a 0–60 attempt."

        case .waitingForStop:

            return
                "Slow to 2 MPH or less so Gridline can confirm the vehicle is stopped."

        case .ready:

            return
                "Ready. Gridline will begin timing when trusted speed starts increasing."

        case .running:

            return
                "Timing the run using trusted GPS speed readings."

        case .completed:

            return
                "The 60 MPH crossing was estimated between the final two trusted speed samples."

        case .interrupted:

            return
                "GPS continuity was lost during the attempt. Arm the timer again to retry."
        }
    }


    private var accelerationButtonTitle: String {

        switch tracking.accelerationRun.status {

        case .idle:
            return "Arm 0–60"

        case .waitingForStop,
             .ready,
             .running:

            return "Cancel Attempt"

        case .completed:
            return "New Attempt"

        case .interrupted:
            return "Retry"
        }
    }


    private var accelerationButtonIcon: String {

        switch tracking.accelerationRun.status {

        case .waitingForStop,
             .ready,
             .running:

            return "xmark"

        case .idle,
             .completed,
             .interrupted:

            return "flag.checkered"
        }
    }


    private func handleAccelerationButton() {

        switch tracking.accelerationRun.status {

        case .idle,
             .completed,
             .interrupted:

            tracking.armAccelerationRun()

        case .waitingForStop,
             .ready,
             .running:

            tracking.resetAccelerationRun()
        }
    }

    private var authorizationDescription: String {

        switch tracking.authorizationStatus {

        case .authorizedAlways:

            return
                "Location Access: Authorized"

        case .authorizedWhenInUse:

            return
                "Location Access: Authorized While Using App"

        case .denied:

            return
                "Location Access: Denied"

        case .restricted:

            return
                "Location Access: Restricted"

        case .notDetermined:

            return
                "Location Access: Not Requested"

        @unknown default:

            return
                "Location Access: Unknown"
        }
    }

    private var authorizationIcon: String {

        tracking.locationIsAuthorized
            ? "checkmark.circle.fill"
            : "location.slash"
    }
}

#Preview {

    ContentView()
        .environmentObject(
            TrackingViewModel()
        )
}
