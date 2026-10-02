import Foundation
import AppKit
import PDFKit

@MainActor
final class ChatArtifactManager {

    static let shared = ChatArtifactManager()

    private init() {}

    struct ParsedArtifact {
        let fileName: String
        let content: String
    }

    struct ValidationResult {
        let success: Bool
        let output: String
    }

    func chooseDocument() -> (
        name: String,
        path: String,
        text: String
    )? {
        let panel = NSOpenPanel()

        panel.title = "Attach Document to JARVIS"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false

        guard panel.runModal() == .OK,
              let url = panel.url else {
            return nil
        }

        guard let text = readText(from: url) else {
            return nil
        }

        return (
            url.lastPathComponent,
            url.path,
            text
        )
    }

    func readText(
        from url: URL
    ) -> String? {
        if url.pathExtension.lowercased() == "pdf" {
            guard let pdf = PDFDocument(url: url) else {
                return nil
            }

            var result = ""

            for index in 0..<pdf.pageCount {
                if let pageText =
                    pdf.page(at: index)?.string {
                    result += pageText
                    result += "\n\n"
                }
            }

            return result
        }

        if let text = try? String(
            contentsOf: url,
            encoding: .utf8
        ) {
            return text
        }

        if let data = try? Data(contentsOf: url),
           let text = String(
                data: data,
                encoding: .utf16
           ) {
            return text
        }

        return nil
    }

    func parseStructuredArtifact(
        from answer: String,
        fallbackRequest: String
    ) -> ParsedArtifact? {

        let name =
            extractLine(
                prefix: "FILE_NAME:",
                from: answer
            )
            ?? extractRequestedFileName(
                from: fallbackRequest
            )
            ?? defaultFileName(
                from: fallbackRequest
            )

        guard let content =
                extractBetweenMarkers(
                    start: "FILE_CONTENT_START",
                    end: "FILE_CONTENT_END",
                    from: answer
                )
                ?? extractFirstCodeFence(
                    from: answer
                )
        else {
            return nil
        }

        return ParsedArtifact(
            fileName: sanitize(name),
            content: content
                .trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
                + "\n"
        )
    }

    func save(
        artifact: ParsedArtifact
    ) throws -> URL {
        let fileManager =
            FileManager.default

        let desktop =
            fileManager.urls(
                for: .desktopDirectory,
                in: .userDomainMask
            ).first
            ?? fileManager
                .homeDirectoryForCurrentUser
                .appendingPathComponent(
                    "Desktop",
                    isDirectory: true
                )

        let folder =
            desktop
                .appendingPathComponent(
                    "JARVIS Generated",
                    isDirectory: true
                )

        try fileManager.createDirectory(
            at: folder,
            withIntermediateDirectories: true
        )

        let destination =
            uniqueURL(
                folder: folder,
                fileName:
                    artifact.fileName
            )

        try artifact.content.write(
            to: destination,
            atomically: true,
            encoding: .utf8
        )

        return destination
    }

    func validate(
        artifact: ParsedArtifact
    ) async -> ValidationResult {

        let ext =
            URL(
                fileURLWithPath:
                    artifact.fileName
            )
            .pathExtension
            .lowercased()

        guard ext == "swift" else {
            return ValidationResult(
                success: true,
                output:
                    "Validation not required for .\(ext)"
            )
        }

        let tempURL =
            FileManager.default
                .temporaryDirectory
                .appendingPathComponent(
                    "jarvis-\(UUID().uuidString).swift"
                )

        do {
            try artifact.content.write(
                to: tempURL,
                atomically: true,
                encoding: .utf8
            )
        } catch {
            return ValidationResult(
                success: false,
                output:
                    error.localizedDescription
            )
        }

        defer {
            try? FileManager.default
                .removeItem(
                    at: tempURL
                )
        }

        return await withCheckedContinuation {
            continuation in

            DispatchQueue.global(
                qos: .userInitiated
            ).async {

                let process =
                    Process()

                let pipe =
                    Pipe()

                process.executableURL =
                    URL(
                        fileURLWithPath:
                            "/usr/bin/xcrun"
                    )

                process.arguments = [
                    "swiftc",
                    "-typecheck",
                    tempURL.path
                ]

                process.standardOutput =
                    pipe

                process.standardError =
                    pipe

                do {
                    try process.run()
                    process.waitUntilExit()

                    let data =
                        pipe
                            .fileHandleForReading
                            .readDataToEndOfFile()

                    let output =
                        String(
                            data: data,
                            encoding: .utf8
                        )
                        ?? ""

                    continuation.resume(
                        returning:
                            ValidationResult(
                                success:
                                    process
                                        .terminationStatus
                                    == 0,
                                output:
                                    output
                            )
                    )

                } catch {
                    continuation.resume(
                        returning:
                            ValidationResult(
                                success: false,
                                output:
                                    error
                                        .localizedDescription
                            )
                    )
                }
            }
        }
    }

    func revealInFinder(
        path: String
    ) {
        NSWorkspace.shared
            .activateFileViewerSelecting(
                [
                    URL(
                        fileURLWithPath:
                            path
                    )
                ]
            )
    }

    func open(
        path: String
    ) {
        NSWorkspace.shared.open(
            URL(
                fileURLWithPath:
                    path
            )
        )
    }

    private func extractLine(
        prefix: String,
        from text: String
    ) -> String? {
        for line in text.components(
            separatedBy: .newlines
        ) {
            let trimmed =
                line.trimmingCharacters(
                    in:
                        .whitespacesAndNewlines
                )

            if trimmed.hasPrefix(prefix) {
                let value =
                    trimmed
                        .dropFirst(
                            prefix.count
                        )
                        .trimmingCharacters(
                            in:
                                .whitespacesAndNewlines
                        )

                return value.isEmpty
                    ? nil
                    : value
            }
        }

        return nil
    }

    private func extractBetweenMarkers(
        start: String,
        end: String,
        from text: String
    ) -> String? {
        guard let startRange =
                text.range(of: start),
              let endRange =
                text.range(
                    of: end,
                    range:
                        startRange.upperBound
                        ..<
                        text.endIndex
                )
        else {
            return nil
        }

        var content =
            String(
                text[
                    startRange.upperBound
                    ..<
                    endRange.lowerBound
                ]
            )

        content =
            content
                .trimmingCharacters(
                    in:
                        .whitespacesAndNewlines
                )

        if content.hasPrefix("```"),
           let firstNewline =
                content.firstIndex(
                    of: "\n"
                ) {
            content =
                String(
                    content[
                        content.index(
                            after:
                                firstNewline
                        )...
                    ]
                )

            if content.hasSuffix("```") {
                content.removeLast(3)
            }
        }

        return content
            .trimmingCharacters(
                in:
                    .whitespacesAndNewlines
            )
    }

    private func extractFirstCodeFence(
        from answer: String
    ) -> String? {
        guard let start =
                answer.range(
                    of: "```"
                )
        else {
            return nil
        }

        let afterFence =
            answer[
                start.upperBound...
            ]

        guard let newline =
                afterFence
                    .firstIndex(
                        of: "\n"
                    )
        else {
            return nil
        }

        let contentStart =
            afterFence.index(
                after: newline
            )

        let remaining =
            afterFence[
                contentStart...
            ]

        guard let end =
                remaining.range(
                    of: "```"
                )
        else {
            return nil
        }

        return String(
            remaining[
                ..<end.lowerBound
            ]
        )
    }

    private func extractRequestedFileName(
        from request: String
    ) -> String? {
        let pattern =
            #"[A-Za-z0-9_\- ]+\.(swift|py|js|ts|html|css|json|md|txt|sh|yaml|yml|xml|csv)"#

        guard let range =
                request.range(
                    of: pattern,
                    options:
                        .regularExpression
                )
        else {
            return nil
        }

        return String(
            request[range]
        )
        .trimmingCharacters(
            in:
                .whitespacesAndNewlines
        )
    }

    private func defaultFileName(
        from request: String
    ) -> String {
        let lower =
            request.lowercased()

        if lower.contains("swift") {
            return "jarvis-output.swift"
        }

        if lower.contains("python") {
            return "jarvis-output.py"
        }

        if lower.contains("javascript") {
            return "jarvis-output.js"
        }

        if lower.contains("typescript") {
            return "jarvis-output.ts"
        }

        if lower.contains("html") {
            return "jarvis-output.html"
        }

        if lower.contains("json") {
            return "jarvis-output.json"
        }

        if lower.contains("markdown") {
            return "jarvis-output.md"
        }

        return "jarvis-output.txt"
    }

    private func sanitize(
        _ fileName: String
    ) -> String {
        let invalid =
            CharacterSet(
                charactersIn:
                    "/:\\?%*|\"<>"
            )

        let parts =
            fileName.components(
                separatedBy:
                    invalid
            )

        let cleaned =
            parts
                .joined(
                    separator: "_"
                )
                .trimmingCharacters(
                    in:
                        .whitespacesAndNewlines
                )

        return cleaned.isEmpty
            ? "jarvis-output.txt"
            : cleaned
    }

    private func uniqueURL(
        folder: URL,
        fileName: String
    ) -> URL {
        let baseURL =
            folder
                .appendingPathComponent(
                    fileName
                )

        if !FileManager.default
            .fileExists(
                atPath:
                    baseURL.path
            ) {
            return baseURL
        }

        let ext =
            baseURL.pathExtension

        let stem =
            baseURL
                .deletingPathExtension()
                .lastPathComponent

        var counter = 2

        while true {
            let candidateName: String

            if ext.isEmpty {
                candidateName =
                    "\(stem)-\(counter)"
            } else {
                candidateName =
                    "\(stem)-\(counter).\(ext)"
            }

            let candidate =
                folder
                    .appendingPathComponent(
                        candidateName
                    )

            if !FileManager.default
                .fileExists(
                    atPath:
                        candidate.path
                ) {
                return candidate
            }

            counter += 1
        }
    }
}
