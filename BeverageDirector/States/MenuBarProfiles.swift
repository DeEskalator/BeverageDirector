//
//  MenuBarProfiles.swift
//  BeverageDirector
//

import AppKit
import Observation
import os

/// The two menu bar states and which app icons each one hides.
@Observable
final class MenuBarProfiles {
    enum Mode: String, CaseIterable {
        case expanded, collapsed

        var title: String {
            switch self {
            case .expanded: "Expanded"
            case .collapsed: "Collapsed"
            }
        }

        var statusItemSymbol: String {
            switch self {
            case .expanded: "ellipsis.circle.fill"
            case .collapsed: "ellipsis.circle"
            }
        }

        var toggled: Mode { self == .expanded ? .collapsed : .expanded }

        /// Left to right in the Icons tab.
        static let columnOrder: [Mode] = [.collapsed, .expanded]
    }

    private(set) var current: Mode
    private var hidden: [Mode: Set<String>]
    /// System items set to "Always Show" rather than "Show When Active", per state.
    /// Only items with that choice (`MenuBarSystemItems.Item.hasShowOptions`) appear here.
    private var alwaysShown: [Mode: Set<String>]

    /// False until both states have been seeded from System Settings. Nothing is applied before that,
    /// so a launch without access to Control Center's settings can't switch every disabled icon back on.
    private(set) var isSeeded: Bool

    /// The choices offered for `autoCollapseDelay`, in seconds; 0 means never.
    static let autoCollapseDelays = [0, 15, 30, 60, 120, 300, 600, 1800]

    /// Which state to switch to at launch.
    var startState: StartState {
        didSet {
            defaults.set(startState.rawValue, forKey: "startState")
            Logger.profiles.notice("Start state: \(self.startState.rawValue, privacy: .public)")
        }
    }

    /// Seconds after switching to Expanded before going back to Collapsed on its own; 0 means never.
    var autoCollapseDelay: Int {
        didSet {
            defaults.set(autoCollapseDelay, forKey: "autoCollapseDelay")
            Logger.profiles.notice("Auto-collapse delay: \(self.autoCollapseDelay)s")
            scheduleAutoCollapse()
        }
    }

    /// Whether switching to Expanded also opens macOS's overflow chevron (») next to the notch, and collapsing closes it.
    var showsHiddenItemsWhenExpanded: Bool {
        didSet {
            defaults.set(showsHiddenItemsWhenExpanded, forKey: "showsHiddenItemsWhenExpanded")
            Logger.profiles.notice("Show all menu bar items when expanded: \(self.showsHiddenItemsWhenExpanded)")
            if showsHiddenItemsWhenExpanded, appliesChanges {
                MenuBarOverflow.requestTrust()
            } else if !showsHiddenItemsWhenExpanded {
                overflowTask?.cancel()
            }
        }
    }

    @ObservationIgnored private let defaults: UserDefaults
    /// False for previews: edits stay in memory and `defaults`, and nothing reaches the real menu bar.
    @ObservationIgnored private let appliesChanges: Bool
    @ObservationIgnored private let ownIdentifier = Bundle.main.bundleIdentifier ?? ""
    @ObservationIgnored private var autoCollapseTask: Task<Void, Never>?
    @ObservationIgnored private var overflowTask: Task<Void, Never>?

    init(defaults: UserDefaults = .standard, appliesChanges: Bool = true) {
        self.defaults = defaults
        self.appliesChanges = appliesChanges
        let startState = defaults.string(forKey: "startState").flatMap(StartState.init) ?? .lastUsed
        self.startState = startState
        current = startState.mode ?? defaults.string(forKey: "currentMode").flatMap(Mode.init) ?? .expanded
        autoCollapseDelay = defaults.integer(forKey: "autoCollapseDelay")
        // On unless the user turned it off.
        showsHiddenItemsWhenExpanded = defaults.object(forKey: "showsHiddenItemsWhenExpanded") as? Bool ?? true
        isSeeded = defaults.object(forKey: Self.hiddenKey(.expanded)) != nil
        hidden = Dictionary(uniqueKeysWithValues: Mode.allCases.map { mode in
            (mode, Set(defaults.stringArray(forKey: Self.hiddenKey(mode)) ?? []))
        })
        alwaysShown = Dictionary(uniqueKeysWithValues: Mode.allCases.map { mode in
            (mode, Set(defaults.stringArray(forKey: Self.alwaysShownKey(mode)) ?? []))
        })
        seedIfNeeded()
        scheduleAutoCollapse()
    }

    /// Starts both states from whatever System Settings currently has, so nothing changes until the user edits.
    func seedIfNeeded() {
        if !isSeeded {
            guard let disallowed = MenuBarAllowList.disallowedIdentifiers() else {
                Logger.profiles.error("Can't seed yet, System Settings unreadable")
                return
            }
            hidden = [.expanded: disallowed, .collapsed: disallowed]
            isSeeded = true
            save()
            Logger.profiles.notice("Seeded with \(disallowed.count) hidden app(s)")
        }
        seedSystemItemsIfNeeded()
        seedAlwaysShownIfNeeded()
    }

    /// Starts both states with System Settings' "Always Show" choices, once.
    private func seedAlwaysShownIfNeeded() {
        // A flag rather than the lists' keys, because `save()` writes those as soon as anything changes.
        guard isSeeded, !defaults.bool(forKey: Self.seededAlwaysShownKey) else { return }
        let always = MenuBarSystemItems.alwaysShownIdentifiers()
        alwaysShown = [.collapsed: always, .expanded: always]
        defaults.set(true, forKey: Self.seededAlwaysShownKey)
        save()
        Logger.profiles.notice("Seeded Always Show: \(always.sorted().joined(separator: ", "), privacy: .public)")
    }

    /// Adds each system item to both states once, as System Settings has it. Without this, setups from before an item
    /// was supported would treat it as visible and switch it on.
    private func seedSystemItemsIfNeeded() {
        guard isSeeded else { return }
        let seeded = seededSystemItemIDs
        let new = MenuBarSystemItems.all.map(\.id).filter { !seeded.contains($0) }
        guard !new.isEmpty else { return }
        let hiddenItems = MenuBarSystemItems.hiddenIdentifiers().intersection(new)
        for mode in Mode.allCases {
            hidden[mode, default: []].formUnion(hiddenItems)
        }
        markSystemItemsSeeded()
        save()
        Logger.profiles.notice("Seeded system items \(new.joined(separator: ", "), privacy: .public); hidden: \(hiddenItems.sorted().joined(separator: ", "), privacy: .public)")
    }

    private static let seededSystemItemIDsKey = "seededSystemItemIDs"

    private var seededSystemItemIDs: Set<String> {
        if let ids = defaults.stringArray(forKey: Self.seededSystemItemIDsKey) {
            return Set(ids)
        }
        // Development builds stored a single flag for the first ten items.
        guard defaults.bool(forKey: "seededSystemItems") else { return [] }
        return Set(["WiFi", "Bluetooth", "Battery", "AirDrop", "FocusModes", "ScreenMirroring", "Display", "Sound", "NowPlaying", "KeyboardBrightness"]
            .map { MenuBarSystemItems.idPrefix + $0 })
    }

    private func markSystemItemsSeeded() {
        defaults.set(MenuBarSystemItems.all.map(\.id), forKey: Self.seededSystemItemIDsKey)
        defaults.removeObject(forKey: "seededSystemItems")
    }

    func isVisible(_ id: String, in mode: Mode) -> Bool {
        !hidden[mode, default: []].contains(id)
    }

    /// For bindings: `$profiles[isVisible: id, in: mode]`.
    subscript(isVisible id: String, in mode: Mode) -> Bool {
        get { isVisible(id, in: mode) }
        set { setVisible(newValue, for: [id], in: mode) }
    }

    func isAlwaysShown(_ id: String, in mode: Mode) -> Bool {
        alwaysShown[mode, default: []].contains(id)
    }

    /// "Always Show" rather than "Show When Active" for a system item in one state.
    func setAlwaysShown(_ always: Bool, for id: String, in mode: Mode) {
        if always {
            alwaysShown[mode, default: []].insert(id)
        } else {
            alwaysShown[mode, default: []].remove(id)
        }
        save()
        if mode == current { apply() }
    }

    /// For bindings: `$profiles[isAlwaysShown: id, in: mode]`.
    subscript(isAlwaysShown id: String, in mode: Mode) -> Bool {
        get { isAlwaysShown(id, in: mode) }
        set { setAlwaysShown(newValue, for: id, in: mode) }
    }

    func hiddenCount(in mode: Mode, among ids: some Sequence<String>) -> Int {
        ids.filter { !isVisible($0, in: mode) }.count
    }

    func setVisible(_ visible: Bool, for ids: some Sequence<String>, in mode: Mode) {
        if visible {
            hidden[mode, default: []].subtract(ids)
        } else {
            hidden[mode, default: []].formUnion(ids)
        }
        save()
        if mode == current { apply() }
    }

    /// Switches to `mode`. With `autoCollapse` false, Expanded stays until the user switches back.
    func activate(_ mode: Mode, autoCollapse: Bool = true) {
        current = mode
        save()
        apply()
        updateOverflow()
        if autoCollapse {
            scheduleAutoCollapse()
        } else {
            cancelAutoCollapse()
            Logger.profiles.notice("\(mode.title, privacy: .public) without auto-collapse")
        }
    }

    func toggle(autoCollapse: Bool = true) {
        activate(current.toggled, autoCollapse: autoCollapse)
    }

    /// Opens the overflow chevron once the expanded icons have laid out, or closes it when collapsing.
    private func updateOverflow() {
        overflowTask?.cancel()
        overflowTask = nil
        guard showsHiddenItemsWhenExpanded, appliesChanges else { return }
        let mode = current
        overflowTask = Task {
            switch mode {
            case .expanded: await MenuBarOverflow.showHiddenItems()
            case .collapsed: await MenuBarOverflow.hideHiddenItems()
            }
        }
    }

    private func cancelAutoCollapse() {
        autoCollapseTask?.cancel()
        autoCollapseTask = nil
    }

    /// Restarts the countdown back to Collapsed while expanded, and cancels it otherwise.
    private func scheduleAutoCollapse() {
        cancelAutoCollapse()
        guard current == .expanded, autoCollapseDelay > 0 else { return }
        let delay = autoCollapseDelay
        autoCollapseTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled, let self else { return }
            Logger.profiles.notice("Collapsing automatically after \(delay)s")
            activate(.collapsed)
        }
    }

    // MARK: Configuration files

    enum ConfigurationError: LocalizedError {
        case unknownState(String)
        case unsupportedVersion(Int)

        var errorDescription: String? {
            switch self {
            case .unknownState(let state): "The file names an unknown state, “\(state)”."
            case .unsupportedVersion(let version): "The file was written by a newer version of BeverageDirector (format \(version))."
            }
        }
    }

    var configuration: MenuBarConfiguration {
        MenuBarConfiguration(
            activeState: current.rawValue,
            hiddenWhenCollapsed: hidden[.collapsed, default: []].sorted(),
            hiddenWhenExpanded: hidden[.expanded, default: []].sorted(),
            alwaysShownWhenCollapsed: alwaysShown[.collapsed, default: []].sorted(),
            alwaysShownWhenExpanded: alwaysShown[.expanded, default: []].sorted()
        )
    }

    /// Replaces both states with the file's contents and applies the active one right away.
    func load(_ configuration: MenuBarConfiguration) throws {
        guard configuration.version <= MenuBarConfiguration.currentVersion else { throw ConfigurationError.unsupportedVersion(configuration.version) }
        guard let mode = Mode(rawValue: configuration.activeState) else { throw ConfigurationError.unknownState(configuration.activeState) }
        var loaded: [Mode: Set<String>] = [.collapsed: Set(configuration.hiddenWhenCollapsed), .expanded: Set(configuration.hiddenWhenExpanded)]
        if configuration.version < 2 {
            // Older files don't know system items, so keep what each state has for them now.
            seedIfNeeded()
            let fallback = MenuBarSystemItems.hiddenIdentifiers()
            for mode in Mode.allCases {
                let current = isSeeded ? hidden[mode, default: []].filter(MenuBarSystemItems.isSystemItem) : fallback
                loaded[mode, default: []].formUnion(current)
            }
        }
        hidden = loaded
        // Files from before the "Always Show" choice keep the current one.
        if let collapsed = configuration.alwaysShownWhenCollapsed, let expanded = configuration.alwaysShownWhenExpanded {
            alwaysShown = [.collapsed: Set(collapsed), .expanded: Set(expanded)]
            defaults.set(true, forKey: Self.seededAlwaysShownKey)
        }
        isSeeded = true
        markSystemItemsSeeded()
        Logger.profiles.notice("Loaded configuration: \(mode.title, privacy: .public) active, \(configuration.hiddenWhenCollapsed.count) hidden collapsed, \(configuration.hiddenWhenExpanded.count) hidden expanded")
        activate(mode)
    }

    /// Pushes the current state into System Settings. Our own item is never hidden.
    func apply() {
        seedIfNeeded()
        guard isSeeded else { return }
        guard appliesChanges else {
            Logger.profiles.debug("Not applying \(self.current.title, privacy: .public): preview")
            return
        }
        Logger.profiles.info("Applying \(self.current.title, privacy: .public)")
        let hiddenNow = hidden[current, default: []]
        let alwaysShownNow = alwaysShown[current, default: []]
        MenuBarAllowList.setAllowed { id in
            id == ownIdentifier || !hiddenNow.contains(id)
        }
        MenuBarSystemItems.setShown { id in
            !hiddenNow.contains(id)
        } alwaysShow: { id in
            alwaysShownNow.contains(id)
        }
    }

    private func save() {
        defaults.set(current.rawValue, forKey: "currentMode")
        guard isSeeded else { return }
        for mode in Mode.allCases {
            defaults.set(hidden[mode, default: []].sorted(), forKey: Self.hiddenKey(mode))
            defaults.set(alwaysShown[mode, default: []].sorted(), forKey: Self.alwaysShownKey(mode))
        }
    }

    private static func hiddenKey(_ mode: Mode) -> String {
        "hiddenApps.\(mode.rawValue)"
    }

    private static let seededAlwaysShownKey = "seededAlwaysShown"

    private static func alwaysShownKey(_ mode: Mode) -> String {
        "alwaysShownSystemItems.\(mode.rawValue)"
    }
}
