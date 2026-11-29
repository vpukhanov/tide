import CoreTransferable
import Foundation
import TideShared
import UniformTypeIdentifiers

struct JournalCSV: Transferable {
    private static let fileName = "Tide Journal.csv"
    let entries: [CheckIn]

    init(entries: [CheckIn], days: ClosedRange<TideDay>) {
        self.entries = entries.filter { days.contains($0.day) }.sorted { $0.day < $1.day }
    }

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .commaSeparatedText) { journal in
            SentTransferredFile(try journal.writeTemporaryFile())
        }
        .suggestedFileName(fileName)
    }

    var data: Data {
        var csv = "date,mood,energy,irritability,restedness,sleep_minutes\r\n"
        for entry in entries {
            let answers = [entry.mood, entry.energy, entry.irritability, entry.restedness, entry.sleep]
            let fields = [entry.day.key] + answers.map { $0.map(String.init) ?? "" }
            csv += fields.joined(separator: ",") + "\r\n"
        }
        return Data(csv.utf8)
    }

    private func writeTemporaryFile() throws -> URL {
        let manager = FileManager.default
        let root = manager.temporaryDirectory.appending(path: "TideJournalExports", directoryHint: .isDirectory)
        let previousExports = (try? manager.contentsOfDirectory(at: root, includingPropertiesForKeys: [.creationDateKey])) ?? []
        let cutoff = Date.now.addingTimeInterval(-24 * 60 * 60)
        for export in previousExports {
            if let created = try? export.resourceValues(forKeys: [.creationDateKey]).creationDate, created < cutoff {
                try? manager.removeItem(at: export)
            }
        }

        // A share destination may load the attachment later. Give each transfer its own snapshot.
        let directory = root.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try manager.createDirectory(at: directory, withIntermediateDirectories: true)
        let file = directory.appending(path: Self.fileName)
        do {
            try data.write(to: file, options: [.atomic, .completeFileProtection])
            return file
        } catch {
            try? manager.removeItem(at: directory)
            throw error
        }
    }
}
