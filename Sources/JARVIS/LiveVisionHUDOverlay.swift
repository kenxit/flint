import SwiftUI

struct LiveVisionHUDOverlay: View {

    @ObservedObject private var vision =
        VisionManager.shared

    @ObservedObject private var floatingWindow =
        LiveVisionFloatingWindow.shared

    var body: some View {

        VStack(spacing: 7) {

            HStack(spacing: 7) {

                Circle()
                    .fill(
                        vision.liveScreenIsThinking
                        ? Color.yellow
                        : Color.green
                    )
                    .frame(
                        width: 6,
                        height: 6
                    )
                    .shadow(
                        color:
                            vision.liveScreenIsThinking
                            ? .yellow
                            : .green,
                        radius: 5
                    )

                Text(
                    vision.liveScreenIsThinking
                    ? "VISION // PROCESSING"
                    : "VISION // LIVE"
                )
                .font(
                    .system(
                        size: 8,
                        weight: .bold,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    Color.green.opacity(0.95)
                )

                Spacer()

                Text("DOUBLE TAP → VISION")
                    .font(
                        .system(
                            size: 6,
                            weight: .medium,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green.opacity(0.34)
                    )

                Button {

                    LiveVisionFloatingWindow
                        .shared
                        .makeSmaller()

                } label: {

                    Image(
                        systemName: "minus"
                    )
                    .font(
                        .system(
                            size: 8,
                            weight: .bold
                        )
                    )
                    .frame(
                        width: 18,
                        height: 18
                    )
                }
                .buttonStyle(.plain)
                .foregroundStyle(
                    Color.green.opacity(0.75)
                )

                Button {

                    LiveVisionFloatingWindow
                        .shared
                        .makeLarger()

                } label: {

                    Image(
                        systemName: "plus"
                    )
                    .font(
                        .system(
                            size: 8,
                            weight: .bold
                        )
                    )
                    .frame(
                        width: 18,
                        height: 18
                    )
                }
                .buttonStyle(.plain)
                .foregroundStyle(
                    Color.green.opacity(0.75)
                )
            }

            ScrollView {

                Text(displayText)
                    .font(
                        .system(
                            size: 10,
                            weight: .medium,
                            design: .monospaced
                        )
                    )
                    .foregroundStyle(
                        Color.green.opacity(0.95)
                    )
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )
                    .textSelection(.enabled)
            }
        }
        .padding(12)
        .frame(
            width:
                max(
                    floatingWindow.panelWidth - 20,
                    280
                ),
            height:
                max(
                    floatingWindow.panelHeight - 20,
                    60
                )
        )
        .background(
            RoundedRectangle(
                cornerRadius: 10
            )
            .fill(
                Color.black.opacity(0.93)
            )
        )
        .overlay(
            RoundedRectangle(
                cornerRadius: 10
            )
            .stroke(
                Color.green.opacity(0.55),
                lineWidth: 1
            )
        )
        .shadow(
            color:
                Color.green.opacity(0.20),
            radius: 14
        )
        .contentShape(
            Rectangle()
        )
        .onTapGesture(count: 2) {

            LiveVisionFloatingWindow
                .shared
                .openVisionModule()
        }
    }

    private var displayText: String {

        if let error =
            vision.liveScreenError
        {
            return error
        }

        if
            vision.liveScreenSummary
                .isEmpty
        {
            return
                "Live screen awareness active."
        }

        return
            vision.liveScreenSummary
    }
}
