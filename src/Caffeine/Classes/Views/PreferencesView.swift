//
//  PreferencesView.swift
//  Caffeine
//
//  Created by Dominic Rodemer on 11.11.25.
//

import SwiftUI

struct PreferencesView: View {
    @ObservedObject var viewModel: CaffeineViewModel
    @AppStorage(PreferenceKeys.defaultDuration) private var defaultDuration = 0
    @AppStorage(PreferenceKeys.activateAtLaunch) private var activateAtLaunch = false
    @AppStorage(PreferenceKeys.suppressLaunchMessage) private var suppressLaunchMessage = false
    @AppStorage(PreferenceKeys.deactivateOnManualSleep) private var deactivateOnManualSleep = false
    @AppStorage(PreferenceKeys.keepAppsActive) private var keepAppsActive = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Icon and description
            HStack(alignment: .center, spacing: 16) {
                // App icon with background
                ZStack {
                    Image(nsImage: NSImage(named: NSImage.applicationIconName) ?? NSImage())
                        .resizable()
                        .frame(width: 140, height: 140)
                        .accessibilityHidden(true)
                }

                // Description text
                VStack(alignment: .leading, spacing: 16) {
                    Text(
                        "Caffeine is now running. You can find its icon in the right side of your menu bar. Click it to disable automatic sleep, click it again to enable automatic sleep.",
                        comment: "Introduction text in the settings window"
                    )
                    .font(.system(size: 13))
                    .fixedSize(horizontal: false, vertical: true)

                    Text(
                        "Right-click (or ⌃-click) the menu bar icon to show the Caffeine menu.",
                        comment: "Hint in the settings window on how to open the Caffeine menu"
                    )
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.top, 20)
            .padding(.bottom, 30)

            // Default duration
            HStack(spacing: 8) {
                Text("Default duration:", comment: "Label of the default duration picker in the settings window")
                    .font(.system(size: 13))

                Picker("", selection: self.$defaultDuration) {
                    Text("5 minutes", comment: "Activation duration option").tag(5)
                    Text("10 minutes", comment: "Activation duration option").tag(10)
                    Text("15 minutes", comment: "Activation duration option").tag(15)
                    Text("30 minutes", comment: "Activation duration option").tag(30)
                    Text("1 hour", comment: "Activation duration option").tag(60)
                    Text("2 hours", comment: "Activation duration option").tag(120)
                    Text("5 hours", comment: "Activation duration option").tag(300)
                    Text("Indefinitely", comment: "Activation duration option").tag(0)
                }
                .pickerStyle(.menu)
                .frame(width: 180)
                .accessibilityIdentifier("PreferencesView.defaultDurationPicker")

                Spacer()
            }
            .padding(.bottom, 16)

            // Checkboxes
            VStack(alignment: .leading, spacing: 8) {
                Toggle(isOn: self.$activateAtLaunch) {
                    Text("Activate when starting Caffeine", comment: "Checkbox in the settings window")
                }
                .font(.system(size: 13))
                .accessibilityIdentifier("PreferencesView.activateAtLaunchToggle")

                Toggle(isOn: self.$deactivateOnManualSleep) {
                    Text("Deactivate when device goes to sleep manually", comment: "Checkbox in the settings window")
                }
                .font(.system(size: 13))
                .accessibilityIdentifier("PreferencesView.deactivateOnManualSleepToggle")

                Toggle(isOn: Binding(
                    get: { !self.suppressLaunchMessage },
                    set: { self.suppressLaunchMessage = !$0 }
                )) {
                    Text(
                        "Show this window when starting Caffeine",
                        comment: "Checkbox in the settings window that shows this window at every launch"
                    )
                }
                .font(.system(size: 13))
                .accessibilityIdentifier("PreferencesView.showLaunchMessageToggle")

                Divider()
                    .padding(.vertical, 4)
                    .accessibilityHidden(true)

                Toggle(isOn: Binding(
                    get: { self.keepAppsActive },
                    set: { newValue in
                        self.keepAppsActive = newValue
                        self.viewModel.updateActivitySimulation(enabled: newValue)
                    }
                )) {
                    Text("Keep apps active", comment: "Checkbox in the settings window")
                }
                .font(.system(size: 13))
                .accessibilityIdentifier("PreferencesView.keepAppsActiveToggle")

                Text(
                    "Prevents apps from becoming inactive and the screen saver from starting.",
                    comment: "Description of the Keep apps active checkbox in the settings window"
                )
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .padding(.leading, 20)
            }

            Spacer()
                .frame(height: 30)

            // Footer buttons
            HStack {
                Button(String(localized: "Quit", comment: "Menu item and button that quit Caffeine")) {
                    NSApp.terminate(nil)
                }
                .controlSize(.large)
                .accessibilityIdentifier("PreferencesView.quitButton")

                Spacer()

                Button(String(localized: "Close", comment: "Button that closes the settings window")) {
                    NSApp.keyWindow?.close()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
                .accessibilityIdentifier("PreferencesView.closeButton")
            }
            .padding(.bottom, 20)
        }
        .padding(.horizontal, 20)
        .frame(width: 640)
        .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview {
    PreferencesView(viewModel: CaffeineViewModel())
        .environment(\.locale, .init(identifier: "en"))
}
