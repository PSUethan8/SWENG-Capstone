//
//  SessionHistoryStore.swift
//  GridLine
//
//  Created by Kenton & Ethan.
//

import Foundation

// Small protocol so persistence can be replaced with an
// in-memory version when we write our Sprint 4 tests.
protocol SessionHistoryStoring {

    func loadSessions() throws
        -> [SavedSession]

    func saveSessions(
         sessions: [SavedSession]
    ) throws
}

// Stores completed sessions as one JSON file in Application Support.
// This keeps FR-14 local to the phone and avoids needing a backend or account.
struct SessionHistoryStore:
    SessionHistoryStoring {

    private let fileManager: FileManager
    private let fileURL: URL

    init(
        fileManager: FileManager = .default,
        fileURL: URL? = nil
    ) {

        self.fileManager = fileManager

        if let fileURL {
            self.fileURL = fileURL
            return
        }

        let baseURL =
            fileManager.urls(
                for: .applicationSupportDirectory,
                in: .userDomainMask
            ).first
            ?? fileManager.temporaryDirectory

        self.fileURL =
            baseURL
                .appendingPathComponent(
                    "Gridline",
                    isDirectory: true
                )
                .appendingPathComponent(
                    "session-history.json"
                )
    }

    func loadSessions() throws
        -> [SavedSession] {

        guard fileManager.fileExists(
            atPath: fileURL.path
        ) else {
            return []
        }

        let data =
            try Data(
                contentsOf: fileURL
            )

        let decoder = JSONDecoder()

        decoder.dateDecodingStrategy =
            .iso8601

        return try decoder.decode(
            [SavedSession].self,
            from: data
        )
    }

    func saveSessions(
         sessions: [SavedSession]
    ) throws {

        let directoryURL =
            fileURL.deletingLastPathComponent()

        try fileManager.createDirectory(
            at: directoryURL,
            withIntermediateDirectories: true
        )

        let encoder = JSONEncoder()

        encoder.dateEncodingStrategy =
            .iso8601

        encoder.outputFormatting = [
            .prettyPrinted,
            .sortedKeys
        ]

        let data =
            try encoder.encode(
                sessions
            )

        try data.write(
            to: fileURL,
            options: .atomic
        )
    }
}
