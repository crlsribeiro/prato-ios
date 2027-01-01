import DesignSystem
import SwiftUI

/// Gives or takes back the permission to send meal photos. Without "Sobre", the footer is the text that asked for it.
struct PhotoSendSection: View {
    let footer: LocalizedStringKey

    @AppStorage(PhotoConsent.entry) private var isAllowed = false

    var body: some View {
        Section {
            Toggle("settings.photo.send", isOn: $isAllowed)
                .tint(PratoColor.accent)
        } footer: {
            Text(footer)
        }
    }
}
