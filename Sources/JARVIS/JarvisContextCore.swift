import Foundation
import SwiftUI

enum JarvisVisionTool:
    String,
    CaseIterable,
    Identifiable,
    Codable {

    case imageAnalysis = "IMAGE ANALYSIS"
    case screenVision = "SCREEN VISION"
    case textRecognition = "TEXT RECOGNITION"
    case visualQA = "VISUAL Q&A"
    case liveScreen = "LIVE SCREEN"
    case cameraVision = "CAMERA VISION"
    case webVision = "WEB VISION"

    var id: String {
        rawValue
    }
}


@MainActor
final class JarvisContextCore:
    ObservableObject {

    static let shared =
        JarvisContextCore()

    // MARK: - MODULE STATE

    @Published private(set) var openModules:
        Set<JarvisModule> = []

    @Published var focusedModule:
        JarvisModule?

    // MARK: - VISION STATE

    @Published var activeVisionTool:
        JarvisVisionTool = .imageAnalysis

    @Published var activeVisualSourceTitle:
        String = ""

    @Published var activeVisualSummary:
        String = ""

    @Published var activeVisualRecognizedText:
        String = ""

    @Published var activeVisualLabels:
        [String] = []

    @Published var activeImageURL:
        URL?

    // MARK: - DOCUMENT STATE

    @Published var activeDocumentName:
        String = ""

    @Published var activeDocumentURL:
        URL?

    @Published var activeDocumentText:
        String = ""

    // MARK: - SCREEN STATE

    @Published var liveScreenEnabled:
        Bool = false

    @Published var liveScreenSummary:
        String = ""

    // MARK: - INIT

    private init() {}

    // MARK: - MODULE ROUTER

    func moduleOpened(
        _ module: JarvisModule
    ) {

        openModules.insert(
            module
        )

        focusedModule =
            module
    }

    func moduleClosed(
        _ module: JarvisModule
    ) {

        openModules.remove(
            module
        )

        if focusedModule == module {

            focusedModule =
                openModules.first
        }
    }

    func moduleFocused(
        _ module: JarvisModule
    ) {

        guard openModules.contains(
            module
        )
        else {
            return
        }

        focusedModule =
            module
    }

    func isModuleOpen(
        _ module: JarvisModule
    ) -> Bool {

        openModules.contains(
            module
        )
    }

    // MARK: - VISION CONTEXT

    func setVisualContext(
        sourceTitle: String,
        summary: String,
        recognizedText: String = "",
        labels: [String] = [],
        imageURL: URL? = nil
    ) {

        activeVisualSourceTitle =
            sourceTitle

        activeVisualSummary =
            summary

        activeVisualRecognizedText =
            recognizedText

        activeVisualLabels =
            labels

        activeImageURL =
            imageURL
    }

    func clearVisualContext() {

        activeVisualSourceTitle =
            ""

        activeVisualSummary =
            ""

        activeVisualRecognizedText =
            ""

        activeVisualLabels =
            []

        activeImageURL =
            nil
    }

    // MARK: - DOCUMENT CONTEXT

    func setDocumentContext(
        name: String,
        url: URL? = nil,
        text: String
    ) {

        activeDocumentName =
            name

        activeDocumentURL =
            url

        activeDocumentText =
            text
    }

    func clearDocumentContext() {

        activeDocumentName =
            ""

        activeDocumentURL =
            nil

        activeDocumentText =
            ""
    }

    // MARK: - SCREEN CONTEXT

    func setLiveScreen(
        enabled: Bool,
        summary: String? = nil
    ) {

        liveScreenEnabled =
            enabled

        if let summary {
            liveScreenSummary =
                summary
        }

        if !enabled {
            liveScreenSummary =
                ""
        }
    }

    // MARK: - AI CONTEXT SNAPSHOT

    func contextSnapshot()
        -> String {

        var parts:
            [String] = []

        if !openModules.isEmpty {

            let modules =
                openModules
                    .map(\.rawValue)
                    .sorted()
                    .joined(
                        separator: ", "
                    )

            parts.append(
                """
                [OPEN MODULES]
                \(modules)
                """
            )
        }

        if let focusedModule {

            parts.append(
                """
                [FOCUSED MODULE]
                \(focusedModule.rawValue)
                """
            )
        }

        if !activeVisualSummary
            .trimmingCharacters(
                in:
                    .whitespacesAndNewlines
            )
            .isEmpty {

            var vision =
                """
                [ACTIVE VISUAL CONTEXT]
                TOOL: \(activeVisionTool.rawValue)
                SOURCE: \(activeVisualSourceTitle.isEmpty ? "UNKNOWN" : activeVisualSourceTitle)
                SUMMARY:
                \(activeVisualSummary)
                """

            if !activeVisualRecognizedText
                .trimmingCharacters(
                    in:
                        .whitespacesAndNewlines
                )
                .isEmpty {

                vision +=
                    """

                    RECOGNIZED TEXT:
                    \(activeVisualRecognizedText)
                    """
            }

            if !activeVisualLabels
                .isEmpty {

                vision +=
                    """

                    DETECTED LABELS:
                    \(activeVisualLabels.joined(separator: ", "))
                    """
            }

            parts.append(
                vision
            )
        }

        if !activeDocumentText
            .trimmingCharacters(
                in:
                    .whitespacesAndNewlines
            )
            .isEmpty {

            parts.append(
                """
                [ACTIVE DOCUMENT]
                NAME: \(activeDocumentName.isEmpty ? "UNTITLED" : activeDocumentName)
                TEXT:
                \(activeDocumentText)
                """
            )
        }

        if liveScreenEnabled,
           !liveScreenSummary
            .trimmingCharacters(
                in:
                    .whitespacesAndNewlines
            )
            .isEmpty {

            parts.append(
                """
                [LIVE SCREEN]
                \(liveScreenSummary)
                """
            )
        }

        return parts
            .joined(
                separator:
                    "\n\n"
            )
    }
}
