import DesignSystem
import SwiftUI

/// 2a. The authorization before the first measure (RN4).
struct ConsentStep: View {
    let model: QuestionnaireModel

    var body: some View {
        QuestionnairePage(step: 2, title: Text("goal.consent.title"), systemImage: "lock") {
            VStack(alignment: .leading, spacing: 16) {
                Text("goal.consent.body")
                Text("goal.consent.local")
                QuestionnaireFootnote(text: Text("goal.consent.optional"))
            }
            .font(.body)
            .foregroundStyle(PratoColor.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
        } actions: {
            PrimaryActionButton("goal.consent.accept", action: model.acceptConsent)
            Button(action: model.declineConsent) {
                Text("goal.consent.decline")
                    .font(.headline)
                    .foregroundStyle(PratoColor.accent)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}
