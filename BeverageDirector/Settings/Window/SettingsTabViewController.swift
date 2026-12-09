//
//  SettingsTabViewController.swift
//  BeverageDirector
//

import AppKit
import os
import SwiftUI

/// The Settings tabs, switched the way classic preference windows do it:
/// 1. The new pane is hidden.
/// 2. The empty window resizes with `NSWindow`'s own animated `setFrame`, keeping its top edge in place.
/// 3. The pane appears once the window has its final size.
/// Each pane is a SwiftUI view in an `NSHostingController` that doesn't size the window itself.
final class SettingsTabViewController: NSTabViewController {
    private let navigation: SettingsNavigation
    /// The size each fixed-size tab wants, asked from its hosting controller when the tab is shown.
    private var fittingSizes: [SettingsTab: () -> CGSize] = [:]
    /// The Icons tab can be resized by hand; this keeps its size while other tabs are shown.
    private var iconsContentSize = IconsSettingsView.idealSize
    private var observation: Task<Void, Never>?

    init(dependencies: SettingsDependencies) {
        navigation = dependencies.navigation
        super.init(nibName: nil, bundle: nil)

        tabStyle = .toolbar
        // No built-in transition: the pane swaps at once and the window resize is the animation.
        transitionOptions = []

        for tab in SettingsTab.allCases {
            let hostingController: NSViewController
            switch tab {
            case .general:
                hostingController = makeHostingController(for: tab, GeneralSettingsView().settingsEnvironment(dependencies))
            case .icons:
                hostingController = makeHostingController(for: tab, IconsSettingsView().settingsEnvironment(dependencies))
            case .updates:
                hostingController = makeHostingController(for: tab, UpdatesSettingsView(updater: dependencies.updater).settingsEnvironment(dependencies))
            }
            let item = NSTabViewItem(viewController: hostingController)
            item.label = tab.title
            item.image = NSImage(systemSymbolName: tab.systemImage, accessibilityDescription: tab.title)
            // NSTabViewController turns this into the toolbar item identifier, which must be a String.
            item.identifier = tab.rawValue
            addTabViewItem(item)
        }
        selectedTabViewItemIndex = index(of: navigation.selectedTab)

        // Follow tab changes made elsewhere, like Permissions' "Grant Access…" or launching without access.
        observation = Task { [weak self, navigation] in
            for await tab in Observations({ navigation.selectedTab }) {
                self?.select(tab)
            }
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    deinit {
        observation?.cancel()
    }

    private func makeHostingController<Content: View>(for tab: SettingsTab, _ content: Content) -> NSViewController {
        let hostingController = NSHostingController(rootView: content)
        // The window size is driven by hand. Otherwise SwiftUI adds constraints that fight the animated resize.
        hostingController.sizingOptions = []
        hostingController.title = tab.title
        fittingSizes[tab] = { [weak hostingController] in
            hostingController?.sizeThatFits(in: CGSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)) ?? .zero
        }
        return hostingController
    }

    // MARK: - Showing the window

    /// Sizes the window for the selected tab before it appears, without animation.
    func prepare(_ window: NSWindow) {
        let tab = navigation.selectedTab
        applyResizability(for: tab, to: window)
        window.setContentSize(contentSize(for: tab))
        Logger.settings.notice("Showing \(tab.rawValue, privacy: .public) at \(String(describing: window.frame.size), privacy: .public)")
    }

    /// Puts the cursor in the Icons tab's search field, if that tab is shown.
    func focusSearchField() {
        guard navigation.selectedTab == .icons,
              let pane = tabViewItems[selectedTabViewItemIndex].view,
              let field = pane.firstDescendant(ofType: NSSearchField.self) else {
            Logger.settings.debug("No search field to focus")
            return
        }
        view.window?.makeFirstResponder(field)
    }

    // MARK: - Switching tabs

    private func select(_ tab: SettingsTab) {
        let index = index(of: tab)
        guard selectedTabViewItemIndex != index else { return }
        selectedTabViewItemIndex = index
    }

    override func tabView(_ tabView: NSTabView, willSelect tabViewItem: NSTabViewItem?) {
        // Remember the Icons size the user chose before switching away from it.
        if let window = view.window, let current = tab(for: tabView.selectedTabViewItem), current == .icons,
           let size = window.contentView?.frame.size {
            iconsContentSize = size
        }
        super.tabView(tabView, willSelect: tabViewItem)
    }

    override func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        super.tabView(tabView, didSelect: tabViewItem)
        guard let tab = tab(for: tabViewItem) else { return }
        if navigation.selectedTab != tab {
            navigation.selectedTab = tab
        }
        guard let window = view.window, window.isVisible, let pane = tabViewItem?.view else {
            // Expected while setting up, before the window is on screen.
            Logger.settings.debug("Selected \(tab.rawValue, privacy: .public) without a visible window, no resize")
            return
        }
        applyResizability(for: tab, to: window)
        resize(window, toContentSize: contentSize(for: tab), hiding: pane, tab: tab)
    }

    /// Resizes the window around an empty content area, then shows the pane.
    private func resize(_ window: NSWindow, toContentSize targetSize: CGSize, hiding pane: NSView, tab: SettingsTab) {
        guard let currentSize = window.contentView?.frame.size else { return }
        let deltaWidth = targetSize.width - currentSize.width
        let deltaHeight = targetSize.height - currentSize.height
        guard deltaWidth != 0 || deltaHeight != 0 else { return }

        var frame = window.frame
        frame.size.width += deltaWidth
        frame.size.height += deltaHeight
        // AppKit's origin is bottom-left: move it so the title bar and toolbar stay where they are,
        // and so the window grows and shrinks around its horizontal center. Whole points keep the edges crisp.
        frame.origin.y -= deltaHeight
        frame.origin.x -= (deltaWidth / 2).rounded()

        Logger.settings.notice("\(tab.rawValue, privacy: .public): content \(String(describing: currentSize), privacy: .public) → \(String(describing: targetSize), privacy: .public), \(window.animationResizeTime(frame), format: .fixed(precision: 3)) s")
        pane.isHidden = true
        // The classic animated resize. It runs its own animation and returns once the window has its new frame.
        window.setFrame(frame, display: true, animate: true)
        pane.isHidden = false
    }

    /// Only the Icons tab can be resized by hand.
    private func applyResizability(for tab: SettingsTab, to window: NSWindow) {
        if tab == .icons {
            window.styleMask.insert(.resizable)
            window.contentMinSize = IconsSettingsView.minimumSize
        } else {
            window.styleMask.remove(.resizable)
            window.contentMinSize = .zero
        }
    }

    private func contentSize(for tab: SettingsTab) -> CGSize {
        tab == .icons ? iconsContentSize : fittingSizes[tab]?() ?? .zero
    }

    private func index(of tab: SettingsTab) -> Int {
        SettingsTab.allCases.firstIndex(of: tab) ?? 0
    }

    private func tab(for item: NSTabViewItem?) -> SettingsTab? {
        (item?.identifier as? String).flatMap(SettingsTab.init)
    }
}
