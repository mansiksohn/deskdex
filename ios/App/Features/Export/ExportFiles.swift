import Foundation
import DeskDexKit

/// 공유 시트에 넘길 임시 파일. 종류별 폴더를 매번 비우고 다시 써서 이전 내용이 섞이지 않는다.
enum ExportFiles {
    static func write(png: Data) throws -> URL {
        let url = try emptyFolder("grid").appendingPathComponent("책상도감.png")
        try png.write(to: url, options: .atomic)
        return url
    }

    static func write(_ files: [MarkdownFile]) throws -> [URL] {
        let folder = try emptyFolder("markdown")
        return try files.map { file in
            let url = folder.appendingPathComponent(file.name)
            try Data(file.contents.utf8).write(to: url, options: .atomic)
            return url
        }
    }

    private static func emptyFolder(_ name: String) throws -> URL {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("deskdex-export", isDirectory: true)
            .appendingPathComponent(name, isDirectory: true)
        if FileManager.default.fileExists(atPath: folder.path) {
            try FileManager.default.removeItem(at: folder)
        }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }
}
