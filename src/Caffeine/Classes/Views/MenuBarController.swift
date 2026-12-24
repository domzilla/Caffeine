//
//  MenuBarController.swift
//  Caffeine
//
//  Created by Dominic Rodemer on 11.11.25.
//

import Cocoa
import Combine
import Sparkle
import SwiftUI

@MainActor
class MenuBarController: NSObject {
    private var statusItem: NSStatusItem?
    private var viewModel: CaffeineViewModel
    private var preferencesWindow: NSWindow?
    private var cancellables = Set<AnyCancellable>()
    private let updaterController: SPUStandardUpdaterController

    init(updaterController: SPUStandardUpdaterController) {
        self.updaterController = updaterController
        self.viewModel = CaffeineViewModel()
        super.init()
        self.setupMenuBar()
        self.setupObservers()

        // Ensure icon reflects the current state after full initialization
        // This is important because ViewModel.init() might activate if "activate at launch" is enabled
        self.updateIcon()
    }

    func cleanup() {
        self.viewModel.deactivate()
        if let statusItem {
            NSStatusBar.system.removeStatusItem(statusItem)
        }
    }

    private func setupMenuBar() {
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        guard let button = statusItem?.button else { return }

        // Set up button actions (icon will be set after observers are configured)
        button.imagePosition = .imageOnly
        button.action = #selector(self.statusItemClicked(_:))
        button.target = self
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])

        button.setAccessibilityLabel("Caffeine")
        button.setAccessibilityIdentifier("MenuBarController.statusItem.button")
    }

    private func setupObservers() {
        self.viewModel.$isActive
            .sink { [weak self] _ in
                guard let self else { return }
                DispatchQueue.main.async {
                    self.updateIcon()
                }
            }
            .store(in: &self.cancellables)

        self.viewModel.$showPreferences
            .sink { [weak self] show in
                if show {
                    self?.showPreferencesWindow()
                }
            }
            .store(in: &self.cancellables)
    }

    private func updateIcon() {
        guard let button = statusItem?.button else { return }

        let imageName = self.viewModel.isActive ? "active" : "inactive"
        if let image = NSImage(named: NSImage.Name(imageName)) {
            button.image = image
        }

        if self.viewModel.isActive {
            button.setAccessibilityValue(NSLocalizedString(
                "Active, sleep prevented",
                tableName: "Accessibility",
                comment: "Accessibility value announced when Caffeine is preventing sleep"
            ))
        } else {
            button.setAccessibilityValue(NSLocalizedString(
                "Inactive, sleep allowed",
                tableName: "Accessibility",
                comment: "Accessibility value announced when Caffeine is not preventing sleep"
            ))
        }
    }

    @objc
    private func statusItemClicked(_: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }

        if event.type == .rightMouseUp || (event.type == .leftMouseUp && event.modifierFlags.contains(.control)) {
            self.showContextMenu()
        } else {
            self.viewModel.toggleActive()
        }
    }

    private func showContextMenu() {
        let menu = NSMenu()

        // Status info (only show if active)
        if self.viewModel.isActive, let timeString = viewModel.formattedTimeRemaining() {
            let infoItem = NSMenuItem(title: timeString, action: nil, keyEquivalent: "")
            infoItem.isEnabled = false
            infoItem.setAccessibilityIdentifier("MenuBarController.statusMenuItem")
            menu.addItem(infoItem)
            menu.addItem(NSMenuItem.separator())
        }

        // Duration options in submenu
        let activateForItem = NSMenuItem(
            title: String(localized: "Activate for", comment: "Menu item with a submenu of activation durations"),
            action: nil,
            keyEquivalent: ""
        )
        activateForItem.setAccessibilityIdentifier("MenuBarController.activateForMenuItem")
        let submenu = NSMenu()

        var durations: [(String, Int)] = [
            (String(localized: "Indefinitely", comment: "Activation duration option"), 0),
            (String(localized: "5 minutes", comment: "Activation duration option"), 5),
            (String(localized: "10 minutes", comment: "Activation duration option"), 10),
            (String(localized: "15 minutes", comment: "Activation duration option"), 15),
            (String(localized: "30 minutes", comment: "Activation duration option"), 30),
            (String(localized: "1 hour", comment: "Activation duration option"), 60),
            (String(localized: "2 hours", comment: "Activation duration option"), 120),
            (String(localized: "5 hours", comment: "Activation duration option"), 300),
        ]

        #if DEBUG
        durations.insert(
            (String(localized: "1 minute", comment: "Activation duration option (debug builds only)"), 1),
            at: 1
        )
        #endif

        for (title, minutes) in durations {
            let item = NSMenuItem(
                title: title,
                action: #selector(activateWithDuration(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.tag = minutes
            item.setAccessibilityLabel(String(
                format: NSLocalizedString(
                    "Activate: %@",
                    tableName: "Accessibility",
                    comment: "Accessibility label for a duration menu item, %@ is the duration"
                ),
                title
            ))
            item.setAccessibilityIdentifier("MenuBarController.durationMenuItem.\(minutes)")
            submenu.addItem(item)
        }

        activateForItem.submenu = submenu
        menu.addItem(activateForItem)

        menu.addItem(NSMenuItem.separator())

        // Preferences
        let prefsItem = NSMenuItem(
            title: String(localized: "Settings…", comment: "Menu item that opens the settings window"),
            action: #selector(showPreferences(_:)),
            keyEquivalent: ","
        )
        prefsItem.target = self
        prefsItem.setAccessibilityIdentifier("MenuBarController.preferencesMenuItem")
        menu.addItem(prefsItem)

        // About
        let aboutItem = NSMenuItem(
            title: String(localized: "About Caffeine", comment: "Menu item that opens the About panel"),
            action: #selector(showAbout(_:)),
            keyEquivalent: ""
        )
        aboutItem.target = self
        aboutItem.setAccessibilityIdentifier("MenuBarController.aboutMenuItem")
        menu.addItem(aboutItem)

        // Update
        let updatesItem = NSMenuItem(
            title: String(
                localized: "Check for Updates…",
                comment: "Menu item that checks for a new version of Caffeine"
            ),
            action: #selector(checkForUpdates(_:)),
            keyEquivalent: ""
        )
        updatesItem.target = self
        updatesItem.setAccessibilityIdentifier("MenuBarController.checkForUpdatesMenuItem")
        menu.addItem(updatesItem)

        menu.addItem(NSMenuItem.separator())

        // Quit
        let quitItem = NSMenuItem(
            title: String(localized: "Quit", comment: "Menu item and button that quit Caffeine"),
            action: #selector(quit(_:)),
            keyEquivalent: "q"
        )
        quitItem.target = self
        quitItem.setAccessibilityIdentifier("MenuBarController.quitMenuItem")
        menu.addItem(quitItem)

        self.statusItem?.menu = menu
        self.statusItem?.button?.performClick(nil)
        self.statusItem?.menu = nil
    }

    @objc
    private func activateWithDuration(_ sender: NSMenuItem) {
        let minutes = sender.tag
        let seconds = minutes > 0 ? TimeInterval(minutes * 60) : 0
        self.viewModel.activate(withTimeout: seconds)
    }

    @objc
    private func showPreferences(_: Any?) {
        self.showPreferencesWindow()
    }

    @objc
    private func checkForUpdates(_ sender: Any?) {
        self.updaterController.checkForUpdates(sender)
    }

    private func showPreferencesWindow() {
        NSApp.activate(ignoringOtherApps: true)

        if self.preferencesWindow == nil {
            let contentView = PreferencesView(viewModel: viewModel)
            let hostingController = NSHostingController(rootView: contentView)

            let window = NSWindow(contentViewController: hostingController)
            window.title = String(localized: "Welcome to Caffeine", comment: "Title of the settings window")
            window.styleMask = [.titled, .closable]
            window.setContentSize(NSSize(width: 640, height: 420))
            window.center()

            self.preferencesWindow = window
        }

        self.preferencesWindow?.makeKeyAndOrderFront(nil)
    }

    @objc
    private func showAbout(_: Any?) {
        NSApp.activate(ignoringOtherApps: true)

        let credits =
            String(
                localized: "© 2006 Tomas Franzén\n© 2018 Michael Jones\n© 2022 Dominic Rodemer\n\nSource code:\nhttps://github.caffeine-app.net",
                comment: "Credits shown in the About panel"
            )

        NSApp.orderFrontStandardAboutPanel(options: [
            .credits: NSAttributedString(string: credits),
        ])
    }

    @objc
    private func quit(_: Any?) {
        NSApp.terminate(nil)
    }
}
