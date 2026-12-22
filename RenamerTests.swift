import XCTest
@testable import RenameCore

final class RenamerTests: XCTestCase {
    func fixture(_ body: (URL) throws -> Void) throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let folder = root.appendingPathComponent("Tatil")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        try body(folder)
    }
    func put(_ name: String, in folder: URL, content: String = "data") throws {
        try Data(content.utf8).write(to: folder.appendingPathComponent(name))
    }
    func testRenameAndUndoPreservesContents() throws {
        try fixture { folder in
            try put("a.jpg", in: folder, content: "first")
            try put("b.png", in: folder, content: "second")
            let plan = try Renamer.plan(folder: folder)
            XCTAssertEqual(plan.map { $0.destination.lastPathComponent }, ["Tatil_001.jpg", "Tatil_002.png"])
            try Renamer.apply(plan)
            XCTAssertEqual(try String(contentsOf: folder.appendingPathComponent("Tatil_001.jpg")), "first")
            try Renamer.apply(Renamer.reversed(plan))
            XCTAssertEqual(try String(contentsOf: folder.appendingPathComponent("b.png")), "second")
        }
    }
    func testSingleExtensionlessAndSkippedEntries() throws {
        try fixture { folder in
            try put("README", in: folder)
            try put(".hidden", in: folder)
            try FileManager.default.createDirectory(at: folder.appendingPathComponent("Sub"), withIntermediateDirectories: false)
            try FileManager.default.createSymbolicLink(at: folder.appendingPathComponent("link"), withDestinationURL: folder.appendingPathComponent("README"))
            let plan = try Renamer.plan(folder: folder)
            XCTAssertEqual(plan.count, 1)
            XCTAssertEqual(plan.first?.destination.lastPathComponent, "Tatil")
        }
    }
    func testCollisionDoesNotChangeSources() throws {
        try fixture { folder in
            try put("a.txt", in: folder)
            let plan = try Renamer.plan(folder: folder)
            try put("Tatil.txt", in: folder, content: "existing")
            XCTAssertThrowsError(try Renamer.apply(plan))
            XCTAssertTrue(FileManager.default.fileExists(atPath: folder.appendingPathComponent("a.txt").path))
            XCTAssertEqual(try String(contentsOf: folder.appendingPathComponent("Tatil.txt")), "existing")
        }
    }
    func testSwapUsesStaging() throws {
        try fixture { folder in
            try put("a", in: folder, content: "A")
            try put("b", in: folder, content: "B")
            let a = folder.appendingPathComponent("a"), b = folder.appendingPathComponent("b")
            try Renamer.apply([Rename(source: a, destination: b), Rename(source: b, destination: a)])
            XCTAssertEqual(try String(contentsOf: a), "B")
            XCTAssertEqual(try String(contentsOf: b), "A")
        }
    }
}
