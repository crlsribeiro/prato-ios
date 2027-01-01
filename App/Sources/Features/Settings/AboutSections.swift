import DesignSystem
import SwiftUI

/// "Sobre": the version, where the numbers come from, what happens to the photo and the licenses.
/// Only the links need the internet.
struct AboutSections: View {
    let info: SettingsInfo
    var version = AppVersion()
    var links = AboutLinks()

    var body: some View {
        Section {
            Text("about.version.full \(version.number) \(version.build)")
        }
        Section {
            Text("how.intro")
            Text(info.sendsPhotos ? "about.numbers.photo" : "about.numbers")
            if info.skipWeightEnabled { Text("settings.about.photo") }
        } header: {
            Text("about.numbers.title")
        }
        Section {
            ForEach(FoodSourceCitation.used(sendsPhotos: info.sendsPhotos), content: source)
        } header: {
            Text("about.sources.title")
        }
        if info.sendsPhotos || links.privacyPolicy != nil {
            Section {
                if info.sendsPhotos { Text("photo.permission.body") }
                if let policy = links.privacyPolicy { link("about.privacy.policy", to: policy) }
            } header: {
                Text("about.privacy.title")
            }
        }
        if let contact = links.contact {
            Section {
                link("about.contact", to: contact)
            }
        }
        Section {
            Text("about.licenses.body")
        } header: {
            Text("about.licenses.title")
        }
    }

    private func source(_ source: FoodSourceCitation) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: source.citation)
            Text(LocalizedStringKey(source.termsKey))
                .foregroundStyle(PratoColor.textSecondary)
            if let page = source.page {
                Link(destination: page) {
                    Text(verbatim: page.host() ?? "")
                        .underline()
                        .foregroundStyle(PratoColor.accent)
                        .multilineTextAlignment(.leading)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                // Each link has its own touch, and not the whole row.
                .buttonStyle(.borderless)
            }
        }
    }

    private func link(_ title: LocalizedStringKey, to url: URL) -> some View {
        Link(destination: url) { Text(title).foregroundStyle(PratoColor.accent) }
    }
}

#if DEBUG
#Preview("About") {
    Form { AboutSections(info: SettingsInfo(catalogVersion: "preview", sendsPhotos: true)) }
        .preferredColorScheme(.dark)
}

#Preview("About, AX5") {
    Form { AboutSections(info: SettingsInfo(catalogVersion: "preview", sendsPhotos: true)) }
        .preferredColorScheme(.dark)
        .dynamicTypeSize(.accessibility5)
}
#endif
