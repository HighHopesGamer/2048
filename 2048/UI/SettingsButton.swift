import SwiftUI

/// Small gear button that opens a translucent settings popover.
struct SettingsButton: View {
    @State private var isPresented = false
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        Button {
            isPresented = true
        } label: {
            Image(systemName: "gearshape")
                .font(.system(size: horizontalSizeClass == .regular ? 21 : 17, weight: .medium))
                .foregroundStyle(Theme.ink)
                .frame(width: horizontalSizeClass == .regular ? 46 : 38, height: horizontalSizeClass == .regular ? 46 : 38)
                .background(Theme.card, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Settings"))
        .popover(isPresented: $isPresented, arrowEdge: .top) {
            SettingsPopover()
                .presentationCompactAdaptation(.popover)
                .presentationBackground(.ultraThinMaterial)
        }
        #if DEBUG
        // `-demoSettings` opens the popover at launch, for App Store screenshots.
        .task {
            guard ProcessInfo.processInfo.arguments.contains("-demoSettings") else { return }
            try? await Task.sleep(for: .milliseconds(600))
            isPresented = true
        }
        #endif
    }
}

private struct SettingsPopover: View {
    @AppStorage(AppearanceMode.storageKey) private var appearance: AppearanceMode = .automatic

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Appearance")
                .textCase(.uppercase)
                .font(.system(.caption2, design: .rounded, weight: .medium))
                .tracking(1)
                .foregroundStyle(Theme.inkSecondary)
                .padding(.horizontal, 10)

            VStack(spacing: 2) {
                ForEach(AppearanceMode.allCases) { mode in
                    Button {
                        appearance = mode
                        // Apply right away: after the first interface style change, the
                        // App-level `onChange` no longer reliably observes this value.
                        mode.apply()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: mode.symbolName)
                                .frame(width: 22)
                            Text(mode.title)
                            Spacer(minLength: 16)
                            Image(systemName: "checkmark")
                                .font(.system(.footnote, weight: .semibold))
                                .opacity(appearance == mode ? 1 : 0)
                        }
                        .font(.system(.body, design: .rounded))
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 9)
                        .background(
                            appearance == mode ? Theme.card.opacity(0.7) : .clear,
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(appearance == mode ? .isSelected : [])
                }
            }

            Divider()
                .padding(.horizontal, 6)

            Link(destination: AppLinks.privacyPolicy) {
                HStack(spacing: 12) {
                    Image(systemName: "hand.raised")
                        .frame(width: 22)
                    Text("Privacy Policy")
                    Spacer(minLength: 16)
                    Image(systemName: "arrow.up.right")
                        .font(.system(.footnote, weight: .semibold))
                        .foregroundStyle(Theme.inkSecondary)
                }
                .font(.system(.body, design: .rounded))
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // Credit to the original game; this app is an independent implementation.
            Text("Based on 2048 by Gabriele Cirulli.")
                .font(.system(.caption2, design: .rounded))
                .foregroundStyle(Theme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 10)
                .padding(.top, 2)
        }
        // Generous insets: the popover has large rounded corners, and on small iPhones
        // tight padding lets text run into its edges.
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 20)
        .frame(minWidth: 230, maxWidth: 300)
    }
}
