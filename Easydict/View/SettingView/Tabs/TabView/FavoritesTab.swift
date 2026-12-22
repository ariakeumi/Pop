//
//  FavoritesTab.swift
//  Easydict
//
//  Created by Copilot on 2025/11/19.
//  Copyright © 2025 izual. All rights reserved.
//

import AppKit
import Defaults
import SFSafeSymbols
import SwiftUI
import UniformTypeIdentifiers

// MARK: - FavoritesTab

struct FavoritesTab: View {
    // MARK: Internal

    let selectedSection: FavoritesSection

    var body: some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                Text(headerTitleKey)
                    .font(.headline)
                Spacer()
                HStack(spacing: 8) {
                    Button {
                        confirmClear = true
                    } label: {
                        Label("common.delete", systemSymbol: .trash)
                            .labelStyle(.iconOnly)
                    }
                    .disabled(currentRecords.isEmpty)

                    Button {
                        exporting = true
                    } label: {
                        Label("common.export", systemSymbol: .squareAndArrowUp)
                            .labelStyle(.iconOnly)
                    }
                    .disabled(currentRecords.isEmpty)
                    .frame(maxWidth: 60)
                }
            }
            .padding(.horizontal)

            if currentRecords.isEmpty {
                // Empty state
                VStack(spacing: 12) {
                    Image(systemSymbol: emptyStateSymbol)
                        .font(.system(size: 48))
                        .foregroundStyle(.secondary)
                    Text(emptyStateTitleKey)
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                // List of records
                List {
                    ForEach(currentRecords) { record in
                        QueryRecordRow(record: record, onDelete: {
                            removeRecord(record)
                        })
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                removeRecord(record)
                            } label: {
                                Label("common.delete", systemSymbol: .trash)
                            }
                        }
                    }
                }
            }
        }
        .fileExporter(
            isPresented: $exporting,
            document: exporting ? RecordCSV(contents: makeCSV(for: currentRecords)) : nil,
            contentType: .commaSeparatedText,
            defaultFilename: suggestedExportFileName(for: selectedSection == .favorites ? .favorites : .history)
        ) { result in
            if case let .failure(error) = result { logError("Export records failed: \(error)") }
        }
        .alert("clear_all", isPresented: $confirmClear) {
            Button("common.delete", role: .destructive) {
                QueryRecordManager.shared.clearAllRecords(for: selectedSection == .favorites ? .favorites : .history)
                loadRecords()
            }
            Button("cancel", role: .cancel) {}
        } message: {
            Text(selectedSection == .favorites ? "favorites.clear_confirm" : "history.clear_confirm")
        }
        .padding(16)
        .onReceive(
            Defaults.publisher(.favorites)
                .receive(on: DispatchQueue.main)
        ) { change in
            favorites = change.newValue
        }
        .onReceive(
            Defaults.publisher(.queryHistory)
                .receive(on: DispatchQueue.main)
        ) { change in
            history = change.newValue
        }
        .onAppear {
            loadRecords()
        }
    }

    // MARK: Private

    /// Formats export file names.
    private static let exportFileNameFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH-mm-ss"
        return formatter
    }()

    /// Formats export timestamps in a stable format.
    private static let exportTimestampFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    @State private var confirmClear = false
    @State private var favorites: [QueryRecord] = []
    @State private var history: [QueryRecord] = []

    @State private var exporting = false

    private var currentRecords: [QueryRecord] {
        selectedSection == .favorites ? favorites : history
    }

    private var headerTitleKey: LocalizedStringKey {
        selectedSection == .favorites ? "favorites.title" : "history.title"
    }

    private var emptyStateTitleKey: LocalizedStringKey {
        selectedSection == .favorites ? "favorites.empty" : "history.empty"
    }

    private var emptyStateSymbol: SFSymbol {
        selectedSection == .favorites ? .starSlash : .clockBadgeXmark
    }

    /// Removes a record from the currently selected section.
    private func removeRecord(_ record: QueryRecord) {
        switch selectedSection {
        case .favorites:
            QueryRecordManager.shared.removeRecord(id: record.id, from: .favorites)
        case .history:
            QueryRecordManager.shared.removeRecord(id: record.id, from: .history)
        }
    }

    /// Loads the favorites and history data for display.
    private func loadRecords() {
        favorites = QueryRecordManager.shared.getAllRecords(for: .favorites)
        history = QueryRecordManager.shared.getAllRecords(for: .history)
    }

    /// Builds a suggested export filename with a timestamp.
    private func suggestedExportFileName(for type: QueryRecordManager.RecordType) -> String {
        let typeName: String = type == .favorites ? "Favorites" : "History"
        let dateString = Self.exportFileNameFormatter.string(from: Date())
        return "Pop \(typeName) \(dateString).csv"
    }

    /// Converts records to a CSV string.
    private func makeCSV(for records: [QueryRecord]) -> String {
        var rows = ["queryText,queryFromLanguage,queryToLanguage,translatedResult,timestamp"]
        rows.reserveCapacity(records.count + 1)
        for record in records {
            let timestamp = Self.exportTimestampFormatter.string(from: record.timestamp)
            let values = [
                record.queryText,
                record.queryFromLanguage.localizedName,
                record.queryToLanguage.localizedName,
                record.translatedResult ?? "",
                timestamp,
            ]
            rows.append(values.map(csvEscaped).joined(separator: ","))
        }
        return rows.joined(separator: "\n")
    }

    /// Escapes a value for CSV output.
    private func csvEscaped(_ value: String) -> String {
        let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
        if value.contains("\"")
            || value.contains(",")
            || value.contains("\n")
            || value.contains("\r") {
            return "\"\(escaped)\""
        }
        return escaped
    }
}

// MARK: - FavoritesSection

/// Represents the section shown in the favorites tab.
enum FavoritesSection: String, CaseIterable, Identifiable {
    case favorites
    case history

    // MARK: Internal

    var id: String { rawValue }
}

// MARK: - QueryRecordRow

/// Displays a query record with quick actions.
struct QueryRecordRow: View {
    // MARK: Internal

    let record: QueryRecord
    let onDelete: () -> ()

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(record.queryText)
                    .font(.body)
                    .lineLimit(1)
                if let translatedResult = record.translatedResult,
                   !translatedResult.isEmpty {
                    Text(translatedResult)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                Text(Self.timestampFormatter.string(from: record.timestamp))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(spacing: 12) {
                Button {
                    performQuery()
                } label: {
                    Label("common.query", systemSymbol: .magnifyingglass)
                        .labelStyle(.titleAndIcon)
                }

                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Label("common.delete", systemSymbol: .trash)
                        .labelStyle(.iconOnly)
                }
                .buttonStyle(.borderless)
            }
        }
        .padding(.vertical, 4)
    }

    // MARK: Private

    /// Formats timestamps without relative updates.
    private static let timestampFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    /// Replays the query stored in this record.
    private func performQuery() {
        // Trigger a new query with the stored text and languages
        let windowManager = QueryWindowManager.shared
        windowManager.showFloating(queryText: record.queryText, autoQuery: true, actionType: .inputQuery)
    }
}

// MARK: - RecordCSV

private struct RecordCSV: FileDocument {
    // MARK: Lifecycle

    init(contents: String) {
        self.contents = contents
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        guard let text = String(data: data, encoding: .utf8) else { throw CocoaError(.fileReadCorruptFile) }
        self.contents = text
    }

    // MARK: Internal

    static let readableContentTypes: [UTType] = [.commaSeparatedText]

    let contents: String

    func fileWrapper(configuration _: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(contents.utf8))
    }
}
