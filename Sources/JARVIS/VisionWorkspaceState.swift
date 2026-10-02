import Foundation
import Combine

enum VisionWorkspacePage {
    case overview
    case textRecognition
    case visualQA
    case liveScreen
}

@MainActor
final class VisionWorkspaceState: ObservableObject {

    static let shared =
        VisionWorkspaceState()

    @Published var page:
        VisionWorkspacePage = .overview {
        didSet {
            syncActiveToolToCore()
        }
    }

    @Published var selectedImageURL:
        URL? {
        didSet {
            JarvisContextCore
                .shared
                .activeImageURL =
                    selectedImageURL
        }
    }

    @Published var ocrText = "" {
        didSet {
            syncOCRToCore()
        }
    }

    @Published var previousOCRText:
        String?

    @Published var ocrStatus =
        "READY"

    @Published var ocrAIResult =
        ""

    @Published var ocrCustomCommand =
        ""

    @Published var visualQAQuestion =
        ""

    @Published var visualQAHistory:
        [VisionQAMessage] = []

    @Published var visualQAContextSummary =
        "" {
        didSet {
            syncVisualQAToCore()
        }
    }

    @Published var visualQARecognizedText =
        "" {
        didSet {
            syncVisualQAToCore()
        }
    }

    @Published var visualQADetectedLabels:
        [String] = [] {
        didSet {
            syncVisualQAToCore()
        }
    }

    @Published var visualQASourceTitle =
        "" {
        didSet {
            syncVisualQAToCore()
        }
    }

    @Published var visualQAIsThinking =
        false

    private init() {
        syncActiveToolToCore()
    }

    // MARK: - CORE SYNC

    private func syncActiveToolToCore() {

        let tool:
            JarvisVisionTool

        switch page {

        case .overview:
            tool =
                .imageAnalysis

        case .textRecognition:
            tool =
                .textRecognition

        case .visualQA:
            tool =
                .visualQA

        case .liveScreen:
            tool =
                .liveScreen
        }

        JarvisContextCore
            .shared
            .activeVisionTool =
                tool

        if page == .textRecognition {
            syncOCRToCore()
        }

        if page == .visualQA {
            syncVisualQAToCore()
        }
    }

    private func syncOCRToCore() {

        guard page == .textRecognition else {
            return
        }

        let text =
            ocrText
                .trimmingCharacters(
                    in:
                        .whitespacesAndNewlines
                )

        let sourceTitle =
            selectedImageURL?
                .lastPathComponent
            ?? "OCR WORKSPACE"

        JarvisContextCore
            .shared
            .setVisualContext(
                sourceTitle:
                    sourceTitle,
                summary:
                    text.isEmpty
                    ? "Text recognition workspace is active."
                    : "Text was recognized from the active visual source.",
                recognizedText:
                    ocrText,
                labels: [],
                imageURL:
                    selectedImageURL
            )
    }

    private func syncVisualQAToCore() {

        guard page == .visualQA else {
            return
        }

        let sourceTitle =
            visualQASourceTitle
                .trimmingCharacters(
                    in:
                        .whitespacesAndNewlines
                )

        let summary =
            visualQAContextSummary
                .trimmingCharacters(
                    in:
                        .whitespacesAndNewlines
                )

        guard
            !summary.isEmpty
            || !visualQARecognizedText
                .trimmingCharacters(
                    in:
                        .whitespacesAndNewlines
                )
                .isEmpty
            || !visualQADetectedLabels
                .isEmpty
        else {
            return
        }

        JarvisContextCore
            .shared
            .setVisualContext(
                sourceTitle:
                    sourceTitle.isEmpty
                    ? "VISUAL Q&A"
                    : sourceTitle,
                summary:
                    summary.isEmpty
                    ? "Visual Q&A context is active."
                    : summary,
                recognizedText:
                    visualQARecognizedText,
                labels:
                    visualQADetectedLabels,
                imageURL:
                    selectedImageURL
            )
    }
}


struct VisionQAMessage:
    Identifiable,
    Equatable {

    let id =
        UUID()

    let role:
        VisionQARole

    let text:
        String
}


enum VisionQARole:
    Equatable {

    case user
    case jarvis
}
