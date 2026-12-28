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
    /// The sizes the user gave the resizable tabs, kept while other tabs are shown.
    private var resizedContentSizes: [SettingsTab: CGSize] = [:]
    private var observation: Task<Void, Never>?

    init(dependencies: SettingsDependencies) {
        navigation = dependencies.navigation
        super.init(nibName: nil, bundle: nil)

        tabStyle = .toolbar
        // No built-in transition: the pane swaps at once and the window resize is the animation.
        transitionOptions = []

        for tab in SettingsTab.available {
            let hostingController: NSViewController
            switch tab {
            case .general:
                hostingController = makeHostingController(for: tab, GeneralSettingsView().settingsEnvironment(dependencies))
            case .icons:
                hostingController = makeHostingController(for: tab, IconsSettingsView().settingsEnvironment(dependencies))
            case .liveActivities:
                hostingController = makeHostingController(for: tab, LiveActivitiesSettingsView().settingsEnvironment(dependencies))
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
        let hostingController: NSViewController & HostingSizing = if tab.resizing == nil {
            NSHostingController(rootView: content.onIdealSizeChange { [weak self] in
                // Not during SwiftUI's layout pass.
                Task { self?.fitWindow(to: tab) }
            })
        } else {
            NSHostingController(rootView: content)
        }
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

    /// Puts the cursor in the selected tab's search field, if it has one.
    func focusSearchField() {
        guard navigation.selectedTab.hasSearchField,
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
        // Remember the size the user chose before switching away from a resizable tab.
        if let window = view.window, let current = tab(for: tabView.selectedTabViewItem), current.resizing != nil,
           let size = window.contentView?.frame.size {
            resizedContentSizes[current] = size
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
        guard targetSize != currentSize else { return }
        let frame = frame(of: window, resizedFrom: currentSize, to: targetSize)

        Logger.settings.notice("\(tab.rawValue, privacy: .public): content \(String(describing: currentSize), privacy: .public) → \(String(describing: targetSize), privacy: .public), \(window.animationResizeTime(frame), format: .fixed(precision: 3)) s")
        pane.isHidden = true
        // The classic animated resize. It runs its own animation and returns once the window has its new frame.
        window.setFrame(frame, display: true, animate: true)
        pane.isHidden = false
    }

    /// Follows a fixed-size pane that grew or shrank while shown, like Permissions once one is missing.
    private func fitWindow(to tab: SettingsTab) {
        guard tab.resizing == nil, self.tab(for: tabView.selectedTabViewItem) == tab,
              let window = view.window, window.isVisible, let currentSize = window.contentView?.frame.size else { return }
        let targetSize = contentSize(for: tab)
        guard targetSize != currentSize else { return }
        Logger.settings.notice("\(tab.rawValue, privacy: .public) changed: content \(String(describing: currentSize), privacy: .public) → \(String(describing: targetSize), privacy: .public)")
        window.setFrame(frame(of: window, resizedFrom: currentSize, to: targetSize), display: true, animate: true)
    }

    /// Keeps the title bar and toolbar where they are, and the window's horizontal center. Only moves up if the window
    /// would reach below the screen otherwise.
    private func frame(of window: NSWindow, resizedFrom currentSize: CGSize, to targetSize: CGSize) -> CGRect {
        let deltaWidth = targetSize.width - currentSize.width
        let deltaHeight = targetSize.height - currentSize.height
        var frame = window.frame
        frame.size.width += deltaWidth
        frame.size.height += deltaHeight
        // AppKit's origin is bottom-left. Whole points keep the edges crisp.
        frame.origin.y -= deltaHeight
        frame.origin.x -= (deltaWidth / 2).rounded()
        if let screen = window.screen?.visibleFrame, frame.minY < screen.minY {
            frame.origin.y = min(screen.minY, screen.maxY - frame.height)
        }
        return frame
    }

    private func applyResizability(for tab: SettingsTab, to window: NSWindow) {
        if let resizing = tab.resizing {
            window.styleMask.insert(.resizable)
            window.contentMinSize = resizing.minimum
        } else {
            window.styleMask.remove(.resizable)
            window.contentMinSize = .zero
        }
    }

    private func contentSize(for tab: SettingsTab) -> CGSize {
        if let size = resizedContentSizes[tab] { return size }
        guard let resizing = tab.resizing else { return fittingSizes[tab]?() ?? .zero }
        guard let window = view.window, let screen = window.screen ?? .main else { return resizing.ideal }
        // The ideal size can be too tall for a small screen, together with the title bar and toolbar.
        let barHeight = window.frame.height - window.contentLayoutRect.height
        let height = min(resizing.ideal.height, screen.visibleFrame.height - barHeight)
        return CGSize(width: resizing.ideal.width, height: max(height, resizing.minimum.height))
    }

    private func index(of tab: SettingsTab) -> Int {
        SettingsTab.available.firstIndex(of: tab) ?? 0
    }

    private func tab(for item: NSTabViewItem?) -> SettingsTab? {
        (item?.identifier as? String).flatMap(SettingsTab.init)
    }
}

/// What the tabs need from a hosting controller, whatever its root view.
private protocol HostingSizing: AnyObject {
    var sizingOptions: NSHostingSizingOptions { get set }
    func sizeThatFits(in size: CGSize) -> CGSize
}

extension NSHostingController: HostingSizing {}
