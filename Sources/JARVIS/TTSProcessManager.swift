import Foundation

@MainActor
final class TTSProcessManager {

    static let shared =
        TTSProcessManager()

    private var process:
        Process?

    private var startupTask:
        Task<Void, Never>?

    private init() {}

    func start() {

        guard startupTask == nil else {
            return
        }

        startupTask =
            Task { @MainActor [weak self] in

                guard let self else {
                    return
                }

                defer {
                    self.startupTask =
                        nil
                }

                if await self
                    .isTTSServerReachable() {

                    print(
                        "JARVIS: Kokoro TTS server already running — reusing port 8765"
                    )

                    return
                }

                self.launchServer()
            }
    }

    func stop() {

        startupTask?.cancel()
        startupTask =
            nil

        guard let process else {
            return
        }

        if process.isRunning {
            process.terminate()
        }

        self.process =
            nil

        print(
            "JARVIS: Kokoro TTS process stopped"
        )
    }

    private func isTTSServerReachable()
        async -> Bool {

        guard let url =
                URL(
                    string:
                        "http://127.0.0.1:8765/"
                )
        else {
            return false
        }

        var request =
            URLRequest(
                url: url
            )

        request.timeoutInterval =
            0.65

        do {
            _ =
                try await URLSession
                    .shared
                    .data(
                        for: request
                    )

            return true

        } catch {
            return false
        }
    }

    private func launchServer() {

        if let process,
           process.isRunning {

            print(
                "JARVIS: Kokoro TTS process already owned by this instance"
            )

            return
        }

        let fileManager =
            FileManager.default

        let projectRoot =
            URL(
                fileURLWithPath:
                    fileManager
                        .currentDirectoryPath,
                isDirectory:
                    true
            )

        let pythonURL =
            projectRoot
                .appendingPathComponent(
                    ".venv-tts/bin/python"
                )

        let serverURL =
            projectRoot
                .appendingPathComponent(
                    "tts_server.py"
                )

        guard fileManager
            .fileExists(
                atPath:
                    pythonURL.path
            )
        else {
            print(
                "JARVIS TTS ERROR: Python venv not found at",
                pythonURL.path
            )

            return
        }

        guard fileManager
            .fileExists(
                atPath:
                    serverURL.path
            )
        else {
            print(
                "JARVIS TTS ERROR: tts_server.py not found at",
                serverURL.path
            )

            return
        }

        let process =
            Process()

        process.executableURL =
            pythonURL

        process.arguments = [
            serverURL.path
        ]

        process.currentDirectoryURL =
            projectRoot

        process.standardOutput =
            FileHandle.standardOutput

        process.standardError =
            FileHandle.standardError

        do {
            try process.run()

            self.process =
                process

            print(
                "JARVIS: Kokoro TTS process started"
            )

        } catch {
            print(
                "JARVIS TTS PROCESS ERROR:",
                error.localizedDescription
            )
        }
    }
}
