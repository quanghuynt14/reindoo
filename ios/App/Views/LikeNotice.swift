import SwiftUI

/// Ce que le cœur vient de faire, dit en une phrase, puis parti. Un cœur nu
/// ressemble à un favori ; ici il change le reel, et rien ne le disait.
struct LikeNotice: ViewModifier {
    @Binding var text: String?

    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            if let text {
                Text(text)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.regularMaterial, in: .rect(cornerRadius: 16))
                    .shadow(color: .black.opacity(0.12), radius: 8, y: 2)
                    .padding(.horizontal, Theme.margin)
                    .padding(.top, 14)
                    .transition(.opacity)
                    .allowsHitTesting(false)
                    .accessibilityIdentifier("like.notice")
                    // Un nouveau toucher relance le temps.
                    .task(id: text) {
                        AccessibilityNotification.Announcement(text).post()
                        try? await Task.sleep(for: .seconds(2.6))
                        guard !Task.isCancelled else { return }
                        self.text = nil
                    }
            }
        }
        .animation(.easeOut(duration: 0.2), value: text)
    }
}

extension View {
    func likeNotice(_ text: Binding<String?>) -> some View { modifier(LikeNotice(text: text)) }
}
