import DesignSystem
import SwiftUI

/// Gives or takes back the permission to send meal photos. The text is the same one that asked for it.
struct PhotoSendSection: View {
    @AppStorage(PhotoConsent.entry) private var isAllowed = false

    var body: some View {
        Section {
            Toggle("settings.photo.send", isOn: $isAllowed)
                .tint(PratoColor.accent)
        } footer: {
            Text("photo.permission.body")
        }
    }
}
