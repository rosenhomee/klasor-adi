import Foundation

public struct Rename: Identifiable {
    public let id = UUID()
    public let source: URL
    public let destination: URL
}

public enum Renamer {
    /// Only regular, visible files immediately inside the selected folder.
    public static func plan(folder: URL) throws -> [Rename] {
        let fm = FileManager.default
        let files = try fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey], options: [.skipsHiddenFiles]).filter {
            let values = try $0.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
            return values.isRegularFile == true && values.isSymbolicLink != true
        }.sorted { $0.lastPathComponent.compare($1.lastPathComponent, options: [.numeric, .literal]) == .orderedAscending }
        let base = folder.lastPathComponent
        guard !base.isEmpty, base != "/" else { throw failure("Bu klasörün adı kullanılamıyor.") }
        return files.enumerated().map { index, file in
            let suffix = files.count == 1 ? "" : "_\(String(format: "%03d", index + 1))"
            let ext = file.pathExtension.isEmpty ? "" : "." + file.pathExtension
            return Rename(source: file, destination: folder.appendingPathComponent(base + suffix + ext))
        }
    }

    public static func apply(_ plan: [Rename]) throws {
        let fm = FileManager.default
        let changes = plan.filter { $0.source.path != $0.destination.path }
        let sources = Set(changes.map { $0.source.standardizedFileURL.path })
        for item in changes {
            guard fm.fileExists(atPath: item.source.path) else { throw failure("Dosya artık mevcut değil: \(item.source.lastPathComponent). Önizlemeyi yenileyin.") }
            if fm.fileExists(atPath: item.destination.path) && !sources.contains(item.destination.standardizedFileURL.path) {
                throw failure("Hedef zaten mevcut: \(item.destination.lastPathComponent). Hiçbir dosya değiştirilmedi.")
            }
        }
        // Stage every source first, so swaps and overlapping names never overwrite files.
        var staged: [(Rename, URL)] = []
        var completed = 0
        do {
            for item in changes {
                let temp = item.source.deletingLastPathComponent().appendingPathComponent(".klasoradi-" + UUID().uuidString)
                try fm.moveItem(at: item.source, to: temp)
                staged.append((item, temp))
            }
            for (item, temp) in staged {
                try fm.moveItem(at: temp, to: item.destination)
                completed += 1
            }
        } catch {
            let original = error
            var rollbackErrors: [String] = []
            // Move completed destinations back to staging before restoring original names.
            for (item, temp) in staged.prefix(completed).reversed() {
                do { try fm.moveItem(at: item.destination, to: temp) }
                catch { rollbackErrors.append("\(item.destination.path): \(error.localizedDescription)") }
            }
            for (item, temp) in staged.reversed() where fm.fileExists(atPath: temp.path) {
                do { try fm.moveItem(at: temp, to: item.source) }
                catch { rollbackErrors.append("\(temp.path): \(error.localizedDescription)") }
            }
            if !rollbackErrors.isEmpty {
                throw failure("\(original.localizedDescription)\nBazı dosyalar geri alınamadı; gizli .klasoradi- dosyalarını kontrol edin:\n" + rollbackErrors.joined(separator: "\n"))
            }
            throw original
        }
    }

    public static func reversed(_ plan: [Rename]) -> [Rename] {
        plan.map { Rename(source: $0.destination, destination: $0.source) }
    }
    private static func failure(_ message: String) -> NSError {
        NSError(domain: "KlasorAdi", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }
}
