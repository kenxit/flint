import Foundation
import AppKit
import Vision

struct JarvisVisionAnalysis: Equatable {
    let summary: String
    let detectedLabels: [String]
    let recognizedText: String
}

@MainActor
final class VisionManager: ObservableObject {

    static let shared = VisionManager()

    @Published private(set) var isAnalyzing = false
    @Published private(set) var status = "READY"
    @Published private(set) var lastAnalysis: JarvisVisionAnalysis?
    @Published private(set) var liveScreenVisionEnabled = false
    @Published private(set) var liveScreenSummary = ""
    @Published private(set) var liveScreenIsThinking = false
    @Published private(set) var liveScreenError: String?

    private var liveScreenTask: Task<Void, Never>?
    private var lastLiveVisualSignature = ""

    private init() {}

    func analyzeImage(
        at url: URL
    ) async {

        guard !isAnalyzing else {
            return
        }

        isAnalyzing = true
        status = "ANALYZING"

        defer {
            isAnalyzing = false
        }

        guard
            let image = NSImage(contentsOf: url),
            let cgImage = image.cgImage(
                forProposedRect: nil,
                context: nil,
                hints: nil
            )
        else {
            status = "INVALID IMAGE"
            lastAnalysis = nil
            return
        }

        do {
            let result =
                try await Self.performLocalAnalysis(
                    cgImage: cgImage
                )

            lastAnalysis = result
            status = "READY"

            JarvisContextCore
                .shared
                .activeVisionTool =
                    .imageAnalysis

            JarvisContextCore
                .shared
                .setVisualContext(
                    sourceTitle:
                        url.lastPathComponent,
                    summary:
                        result.summary,
                    recognizedText:
                        result.recognizedText,
                    labels:
                        result.detectedLabels,
                    imageURL:
                        url
                )

        } catch {

            print(
                "JARVIS VISION ERROR:",
                error.localizedDescription
            )

            status = "VISION ERROR"
            lastAnalysis = nil
        }
    }

    func analyzeCurrentScreen(
        asLiveScreen: Bool = false
    ) async {

        guard !isAnalyzing else {
            return
        }

        isAnalyzing = true
        status = "CAPTURING SCREEN"

        defer {
            isAnalyzing = false
        }

        guard
            let cgImage =
                await captureScreenWithoutJarvis()
        else {
            status = "SCREEN ACCESS REQUIRED"
            lastAnalysis = nil
            return
        }

        do {

            let result =
                try await Self.performLocalAnalysis(
                    cgImage: cgImage
                )

            lastAnalysis = result
            status = "READY"

            JarvisContextCore
                .shared
                .activeVisionTool =
                    asLiveScreen
                    ? .liveScreen
                    : .screenVision

            JarvisContextCore
                .shared
                .setVisualContext(
                    sourceTitle:
                        asLiveScreen
                        ? "LIVE SCREEN"
                        : "CURRENT SCREEN",
                    summary:
                        result.summary,
                    recognizedText:
                        result.recognizedText,
                    labels:
                        result.detectedLabels,
                    imageURL:
                        nil
                )

        } catch {

            print(
                "JARVIS SCREEN VISION ERROR:",
                error.localizedDescription
            )

            status = "VISION ERROR"
            lastAnalysis = nil
        }
    }

    private func captureScreenWithoutJarvis() async -> CGImage? {

        /*
         IMPORTANT:
         Do NOT orderOut()/close JARVIS windows here.

         orderOut caused SwiftUI/AppKit panels to disappear permanently
         after Screen Vision. Instead, keep every JARVIS window alive
         and only make it fully transparent for the few milliseconds
         needed to capture what is underneath.
        */

        let jarvisWindows =
            NSApp.windows.filter {
                $0.isVisible
                && !$0.isMiniaturized
                && $0.windowNumber > 0
            }

        let previousAlphaValues:
            [(window: NSWindow, alpha: CGFloat)] =
                jarvisWindows.map {
                    ($0, $0.alphaValue)
                }

        // Hide visually without removing any window from AppKit.
        for item in previousAlphaValues {
            item.window.alphaValue = 0.0
        }

        // Let WindowServer redraw the desktop/app underneath.
        try? await Task.sleep(
            for: .milliseconds(55)
        )

        let image =
            CGWindowListCreateImage(
                .infinite,
                .optionOnScreenOnly,
                kCGNullWindowID,
                [.bestResolution]
            )

        // Restore the exact opacity each window had before capture.
        for item in previousAlphaValues {
            item.window.alphaValue =
                item.alpha
        }

        return image
    }


    func startLiveScreenVision(
        intervalSeconds: Double = 5.0
    ) {

        guard !liveScreenVisionEnabled else {
            return
        }

        liveScreenVisionEnabled = true
        liveScreenError = nil

        JarvisContextCore
            .shared
            .activeVisionTool =
                .liveScreen

        JarvisContextCore
            .shared
            .setLiveScreen(
                enabled: true
            )

        LiveVisionFloatingWindow.shared.show()

        liveScreenTask =
            Task { @MainActor [weak self] in

                guard let self else {
                    return
                }

                while
                    !Task.isCancelled
                    && self.liveScreenVisionEnabled
                {

                    await self.analyzeCurrentScreen(
                        asLiveScreen: true
                    )

                    guard
                        self.liveScreenVisionEnabled
                    else {
                        break
                    }

                    if
                        let analysis =
                            self.lastAnalysis
                    {
                        let signature =
                            Self.liveVisualSignature(
                                from: analysis
                            )

                        if
                            !signature.isEmpty
                            && signature ==
                                self.lastLiveVisualSignature
                        {
                            do {
                                try await Task.sleep(
                                    for:
                                        .seconds(
                                            intervalSeconds
                                        )
                                )
                            } catch {
                                break
                            }

                            continue
                        }

                        self.lastLiveVisualSignature =
                            signature

                        self.liveScreenIsThinking = true

                        let prompt = """
                        You are JARVIS Vision running in LIVE SCREEN AWARENESS mode.

                        Based ONLY on the visual information extracted from the user's current Mac screen, briefly describe what matters right now.

                        IMPORTANT IDENTITY CONTEXT:
                        You are looking at the user's Mac, and the green JARVIS interface is YOUR OWN interface.

                        YOUR HUD HAS THIS FIXED STRUCTURE:
                        - Center: holographic globe / JARVIS GLOBAL COMMAND INTERFACE.
                        - Left modules: VOICE, VISION, CHAT, STUDY, FILES, CALENDAR.
                        - Right modules: REMINDERS, SYSTEM, BATTERY, WORLD, INBOX, COMMANDS.
                        - VISION contains IMAGE ANALYSIS, SCREEN VISION, TEXT RECOGNITION, VISUAL Q&A, CAMERA VISION and WEB VISION.
                        - A small VISION // LIVE box is also part of your own HUD and only displays your latest live-screen summary.
                        - ONLINE/OFFLINE is your network status.
                        - Green tactical panels, labels and status indicators belonging to JARVIS are not separate apps or new user content.

                        SELF-RECOGNITION RULE:
                        If the extracted visual information mainly describes the JARVIS HUD above, identify it consistently as your own HUD. Do not invent a different purpose for it on every scan. Describe the fixed structure consistently and only mention a change when the supplied visual information actually supports a change.

                        Do not dump OCR.
                        Do not list confidence percentages.
                        Do not mention labels, OCR, classifiers, screenshots, or technical analysis.
                        Keep it concise: 1-3 short sentences.
                        Answer in Polish.
                        Only describe details supported by the supplied information.

                        VISUAL DATA:
                        \(analysis.summary)
                        """

                        do {

                            let answer =
                                try await AIManager.shared.ask(
                                    prompt,
                                    includeSharedContext:
                                        false
                                )

                            guard
                                self.liveScreenVisionEnabled
                            else {
                                break
                            }

                            self.liveScreenSummary =
                                answer.trimmingCharacters(
                                    in: .whitespacesAndNewlines
                                )

                            JarvisContextCore
                                .shared
                                .activeVisionTool =
                                    .liveScreen

                            JarvisContextCore
                                .shared
                                .setLiveScreen(
                                    enabled: true,
                                    summary:
                                        self.liveScreenSummary
                                )

                            if let latestAnalysis =
                                self.lastAnalysis
                            {
                                JarvisContextCore
                                    .shared
                                    .setVisualContext(
                                        sourceTitle:
                                            "LIVE SCREEN",
                                        summary:
                                            self.liveScreenSummary,
                                        recognizedText:
                                            latestAnalysis.recognizedText,
                                        labels:
                                            latestAnalysis.detectedLabels,
                                        imageURL:
                                            nil
                                    )
                            }

                            self.liveScreenError = nil

                        } catch {

                            if self.liveScreenVisionEnabled {

                                print(
                                    "JARVIS LIVE SCREEN VISION AI ERROR:",
                                    error.localizedDescription
                                )

                                self.liveScreenError =
                                    "Live screen reasoning unavailable."
                            }
                        }

                        self.liveScreenIsThinking = false
                    }

                    do {
                        try await Task.sleep(
                            for:
                                .seconds(
                                    intervalSeconds
                                )
                        )
                    } catch {
                        break
                    }
                }

                self.liveScreenIsThinking = false
            }
    }

    func stopLiveScreenVision() {

        liveScreenVisionEnabled = false
        liveScreenIsThinking = false

        JarvisContextCore
            .shared
            .setLiveScreen(
                enabled: false
            )

        LiveVisionFloatingWindow.shared.hide()

        liveScreenTask?.cancel()
        liveScreenTask = nil
        lastLiveVisualSignature = ""

        status = "READY"
    }

    func clear() {
        lastAnalysis = nil
        status = "READY"

        JarvisContextCore
            .shared
            .clearVisualContext()
    }

    nonisolated
    private static func liveVisualSignature(
        from analysis: JarvisVisionAnalysis
    ) -> String {

        let normalizedText =
            analysis.recognizedText
                .lowercased()
                .replacingOccurrences(
                    of: #"\s+"#,
                    with: " ",
                    options: .regularExpression
                )
                .trimmingCharacters(
                    in: .whitespacesAndNewlines
                )

        let normalizedLabels =
            analysis.detectedLabels
                .map { label in
                    label.replacingOccurrences(
                        of: #"\s*\(\d+%\)$"#,
                        with: "",
                        options: .regularExpression
                    )
                    .lowercased()
                }
                .joined(separator: "|")

        return String(
            (
                normalizedText
                + "||"
                + normalizedLabels
            )
            .prefix(4000)
        )
    }

    nonisolated
    private static func performLocalAnalysis(
        cgImage: CGImage
    ) async throws -> JarvisVisionAnalysis {

        try await withCheckedThrowingContinuation {
            continuation in

            DispatchQueue.global(
                qos: .userInitiated
            ).async {

                do {
                    let labels =
                        try classifyImage(
                            cgImage: cgImage
                        )

                    let text =
                        try recognizeText(
                            cgImage: cgImage
                        )

                    let summary =
                        makeSummary(
                            labels: labels,
                            text: text
                        )

                    continuation.resume(
                        returning:
                            JarvisVisionAnalysis(
                                summary: summary,
                                detectedLabels: labels,
                                recognizedText: text
                            )
                    )

                } catch {

                    continuation.resume(
                        throwing: error
                    )
                }
            }
        }
    }

    nonisolated
    private static func classifyImage(
        cgImage: CGImage
    ) throws -> [String] {

        let request =
            VNClassifyImageRequest()

        let handler =
            VNImageRequestHandler(
                cgImage: cgImage,
                options: [:]
            )

        try handler.perform([
            request
        ])

        let observations =
            request.results ?? []

        return observations
            .filter {
                $0.confidence >= 0.15
            }
            .prefix(8)
            .map {
                "\($0.identifier) (\(Int($0.confidence * 100))%)"
            }
    }

    nonisolated
    private static func recognizeText(
        cgImage: CGImage
    ) throws -> String {

        let request =
            VNRecognizeTextRequest()

        request.recognitionLevel =
            .accurate

        request.usesLanguageCorrection =
            true

        let supportedLanguages =
            try request.supportedRecognitionLanguages()

        var preferredLanguages: [String] = []

        if supportedLanguages.contains(
            "en-US"
        ) {
            preferredLanguages.append(
                "en-US"
            )
        }

        if supportedLanguages.contains(
            "pl-PL"
        ) {
            preferredLanguages.append(
                "pl-PL"
            )
        }

        if !preferredLanguages.isEmpty {
            request.recognitionLanguages =
                preferredLanguages
        }

        let handler =
            VNImageRequestHandler(
                cgImage: cgImage,
                options: [:]
            )

        try handler.perform([
            request
        ])

        let observations =
            request.results ?? []

        return observations
            .compactMap {
                $0.topCandidates(1)
                    .first?
                    .string
            }
            .joined(
                separator: "\n"
            )
    }

    nonisolated
    private static func makeSummary(
        labels: [String],
        text: String
    ) -> String {

        let cleanText =
            text.trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        let labelText =
            labels.isEmpty
            ? "No confident visual labels detected."
            : "Detected: " +
                labels.joined(
                    separator: ", "
                )

        if cleanText.isEmpty {
            return labelText
        }

        let preview =
            String(
                cleanText.prefix(500)
            )

        return """
        \(labelText)

        Visible text:
        \(preview)
        """
    }
}
