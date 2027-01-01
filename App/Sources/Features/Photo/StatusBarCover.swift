import DesignSystem
import SwiftUI

extension View {
    /// What scrolls up fades out just below the status bar, so no text is read behind the clock.
    func coversStatusBar() -> some View {
        overlay(alignment: .top) {
            LinearGradient(
                colors: [PratoColor.background, PratoColor.background.opacity(0)],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 12)
            .background(alignment: .top) {
                // No height of its own: it only fills the safe area above.
                PratoColor.background.ignoresSafeArea(edges: .top).frame(height: 0)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}
