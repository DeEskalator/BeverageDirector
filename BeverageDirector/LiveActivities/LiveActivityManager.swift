//
//  LiveActivityManager.swift
//  BeverageDirector
//

import AppKit
import Observation
import os

/// Decides which Live Activities the menu bar shows: those of apps that use App Protection Override, together with the icon
/// macOS shows in place of a hidden one, those of the Mac's
/// own apps, and those of iPhone apps.
///
/// App Protection Override is left alone until the user changes something in the Live Activities tab. While macOS shows
/// Live Activities, macOS's own list of hidden ones is the truth, so changes made elsewhere show up here. For the
/// other indicators every app's Live Activity is hidden, and `hiddenApps` remembers the user's choice.
@Observable
final class LiveActivityManager {
    /// App Protection Override and Live Activities of Mac apps came with macOS 27.3. Earlier versions don't know the
    /// settings used here, so there the Live Activities tab is left out and nothing is read or changed.
    static let isSupported: Bool = {
        #if DEBUG
        // Set by the "BeverageDirector (macOS 27.2)" scheme, to try the app without the feature.
        if ProcessInfo.processInfo.environment["SIMULATE_MACOS_27_2"] == "1" { return false }
        #endif
        return if #available(macOS 27.3, *) { true } else { false }
    }()

    /// What shows while an app that isn't in `hiddenApps` uses App Protection Override.
    var indicator: ProtectionOverrideIndicator {
        didSet {
            guard indicator != oldValue else { return }
            choicesChanged()
        }
    }

    /// Whether the current menu bar state shows the App Protection Override icon. Only matters for `.menuBarIcon`.
    var isIconVisible = true {
        didSet {
            // Before `start()` there's nothing to change yet. Doesn't wait for a full update, so the icon switches
            // together with the others.
            guard isIconVisible != oldValue, watcher != nil, appliesChanges, indicator == .menuBarIcon else { return }
            icon.setGoal(iconGoal)
        }
    }

    /// Whether an app that uses App Protection Override for the first time starts out hidden.
    var hidesNewApps: Bool {
        didSet {
            guard hidesNewApps != oldValue else { return }
            choicesChanged()
        }
    }

    /// Every app that has used App Protection Override, in the order they were first seen.
    private(set) var apps: [ProtectionOverrideApp]
    /// Apps that never show an indicator.
    private(set) var hiddenApps: Set<String>
    /// Whether macOS lets us change the hidden Live Activities; `nil` until checked.
    private(set) var hasAccess: Bool?

    private(set) var macApps: [LiveActivityApp] = []
    private(set) var phoneApps: [LiveActivityApp] = []
    var showsPhoneActivities = true {
        didSet {
            guard showsPhoneActivities != oldValue, showsPhoneActivities != PhoneLiveActivities.isEnabled, appliesChanges else { return }
            PhoneLiveActivities.setEnabled(showsPhoneActivities)
        }
    }

    let icon: ProtectionOverrideIcon

    @ObservationIgnored private let defaults: UserDefaults
    /// False for previews, which must not change the real menu bar.
    @ObservationIgnored private let appliesChanges: Bool
    /// The user changed something here, so App Protection Override is ours to manage.
    @ObservationIgnored private var isManaging: Bool { didSet { defaults.set(isManaging, forKey: Key.isManaging) } }
    /// macOS's list holds something else than `hiddenApps`: a change that isn't saved yet, or every app.
    @ObservationIgnored private var listDiffers: Bool { didSet { defaults.set(listDiffers, forKey: Key.listDiffers) } }
    @ObservationIgnored private var watcher: ProtectionOverrideWatcher?
    @ObservationIgnored private var timerTask: Task<Void, Never>?
    @ObservationIgnored private var isUpdating = false
    @ObservationIgnored private var needsAnotherUpdate = false

    private enum Key {
        static let indicator = "protectionOverrideIndicator"
        static let hidesNewApps = "hidesNewProtectionOverrideApps"
        static let apps = "protectionOverrideApps"
        static let hiddenApps = "hiddenProtectionOverrideApps"
        static let isManaging = "managesProtectionOverride"
        static let listDiffers = "hiddenLiveActivitiesDiffer"
    }

    init(defaults: UserDefaults = .standard, appliesChanges: Bool = true, hasAccess: Bool? = nil, apps: [ProtectionOverrideApp]? = nil) {
        self.defaults = defaults
        self.appliesChanges = appliesChanges
        self.hasAccess = hasAccess
        icon = ProtectionOverrideIcon(defaults: defaults)
        indicator = defaults.string(forKey: Key.indicator).flatMap(ProtectionOverrideIndicator.init) ?? .liveActivity
        hidesNewApps = defaults.bool(forKey: Key.hidesNewApps)
        self.apps = apps ?? defaults.data(forKey: Key.apps).flatMap { try? JSONDecoder().decode([ProtectionOverrideApp].self, from: $0) } ?? []
        hiddenApps = Set(defaults.stringArray(forKey: Key.hiddenApps) ?? [])
        isManaging = defaults.bool(forKey: Key.isManaging)
        listDiffers = defaults.bool(forKey: Key.listDiffers)
    }

    // MARK: - Lifetime

    func start() {
        guard Self.isSupported else { return }
        // Xcode launches the whole app for previews, next to the real one.
        guard watcher == nil, ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] != "1" else { return }
        LiveActivityAccess.restore()
        watcher = ProtectionOverrideWatcher { [weak self] in self?.update() }
        // Nothing announces that an app stopped using App Protection Override.
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                self?.update()
                try? await Task.sleep(for: .seconds(15), tolerance: .seconds(3))
            }
        }
    }

    func stopForTermination() {
        timerTask?.cancel()
        watcher = nil
        icon.stopForTermination()
    }

    // MARK: - Choices

    func isShown(_ id: String) -> Bool {
        !hiddenApps.contains(id)
    }

    func setShown(_ shown: Bool, for ids: Set<String>) {
        let updated = shown ? hiddenApps.subtracting(ids) : hiddenApps.union(ids)
        guard updated != hiddenApps else { return }
        hiddenApps = updated
        choicesChanged()
    }

    /// For bindings: `$manager[isShown: id]`.
    subscript(isShown id: String) -> Bool {
        get { isShown(id) }
        set { setShown(newValue, for: [id]) }
    }

    private func choicesChanged() {
        isManaging = true
        listDiffers = true
        save()
        update()
    }

    private func save() {
        defaults.set(indicator.rawValue, forKey: Key.indicator)
        defaults.set(hidesNewApps, forKey: Key.hidesNewApps)
        defaults.set(hiddenApps.sorted(), forKey: Key.hiddenApps)
        do {
            defaults.set(try JSONEncoder().encode(apps), forKey: Key.apps)
        } catch {
            Logger.liveActivities.error("Saving the apps failed: \(String(describing: error), privacy: .public)")
        }
    }

    // MARK: - Access

    func requestAccess() async {
        guard appliesChanges else {
            hasAccess = true
            return
        }
        guard await LiveActivityAccess.request() else { return }
        await checkAccess()
    }

    /// Only looks again while access is missing: the check writes a throwaway key, and a refused change reports lost access.
    func checkAccess() async {
        guard Self.isSupported else { return }
        // Previews keep the access they were made with.
        guard appliesChanges else { return }
        guard hasAccess != true else { return }
        LiveActivityAccess.restore()
        let isWritable = await HiddenLiveActivities.isWritable()
        if hasAccess != isWritable {
            hasAccess = isWritable
            Logger.liveActivities.notice("Can change hidden Live Activities: \(isWritable)")
        }
        update()
    }

    // MARK: - Mac and iPhone apps

    func reloadApps() {
        macApps = MacLiveActivities.apps()
        phoneApps = PhoneLiveActivities.apps()
        showsPhoneActivities = PhoneLiveActivities.isEnabled
    }

    func setMacAppsShown(_ shown: Bool, for ids: Set<String>) {
        guard appliesChanges else {
            for index in macApps.indices where ids.contains(macApps[index].id) {
                macApps[index].isAllowed = shown
            }
            return
        }
        MacLiveActivities.setAllowed(shown, for: ids)
        // Read back, so a change macOS didn't take doesn't look like it worked.
        macApps = MacLiveActivities.apps()
    }

    /// For bindings: `$manager[isMacAppShown: id]`.
    subscript(isMacAppShown id: String) -> Bool {
        get { macApps.first { $0.id == id }?.isAllowed ?? false }
        set { setMacAppsShown(newValue, for: [id]) }
    }

    func setPhoneAppsShown(_ shown: Bool, for ids: Set<String>) {
        for index in phoneApps.indices where ids.contains(phoneApps[index].id) {
            phoneApps[index].isAllowed = shown
        }
        if appliesChanges {
            PhoneLiveActivities.setAllowed(shown, for: ids)
        }
    }

    /// For bindings: `$manager[isPhoneAppShown: id]`.
    subscript(isPhoneAppShown id: String) -> Bool {
        get { phoneApps.first { $0.id == id }?.isAllowed ?? false }
        set { setPhoneAppsShown(newValue, for: [id]) }
    }

    // MARK: - Configuration files

    /// `nil` before macOS 27.3. Reads the switches from macOS first, because the lists here are only kept up to date for
    /// the Live Activities tab.
    func currentConfiguration() -> LiveActivityConfiguration? {
        guard Self.isSupported else { return nil }
        reloadApps()
        return LiveActivityConfiguration(
            protectionOverride: isManaging ? .init(indicator: indicator, hidesNewApps: hidesNewApps, hiddenApps: hiddenApps.sorted()) : nil,
            macApps: MacLiveActivities.switches(),
            phoneApps: Dictionary(uniqueKeysWithValues: phoneApps.map { ($0.id, $0.isAllowed) }),
            showsPhoneActivities: showsPhoneActivities
        )
    }

    /// Replaces the choices with the file's. Without access, App Protection Override follows once it's granted.
    func load(_ configuration: LiveActivityConfiguration) {
        guard Self.isSupported else {
            Logger.liveActivities.notice("Skipping the file's Live Activities choices: needs macOS 27.3")
            return
        }
        reloadApps()
        if let choices = configuration.protectionOverride {
            hiddenApps = Set(choices.hiddenApps)
            indicator = choices.indicator
            hidesNewApps = choices.hidesNewApps
            listHiddenApps()
            choicesChanged()
        }
        for isShown in [true, false] {
            let macIDs = configuration.macApps.filter { $0.value == isShown }.keys
            if !macIDs.isEmpty { setMacAppsShown(isShown, for: Set(macIDs)) }
            let phoneIDs = phoneApps.filter { configuration.phoneApps[$0.id] == isShown && $0.isAllowed != isShown }.map(\.id)
            if !phoneIDs.isEmpty { setPhoneAppsShown(isShown, for: Set(phoneIDs)) }
        }
        showsPhoneActivities = configuration.showsPhoneActivities
        Logger.liveActivities.notice("Loaded configuration: App Protection Override \(configuration.protectionOverride?.indicator.rawValue ?? "unchanged", privacy: .public), \(configuration.macApps.count) Mac app(s), \(configuration.phoneApps.count) iPhone app(s), iPhone \(configuration.showsPhoneActivities)")
    }

    // MARK: - Applying

    /// Brings the app list, macOS's list and the menu bar icon up to date. Calls during an update lead to one more.
    private func update() {
        guard appliesChanges else { return }
        guard !isUpdating else {
            needsAnotherUpdate = true
            return
        }
        isUpdating = true
        Task {
            repeat {
                needsAnotherUpdate = false
                await updateOnce()
            } while needsAnotherUpdate
            isUpdating = false
        }
    }

    private func updateOnce() async {
        guard let saved = HiddenLiveActivities.read() else {
            Logger.liveActivities.error("macOS keeps the hidden Live Activities in an unknown format, leaving them alone")
            return
        }
        if indicator == .liveActivity, !listDiffers, hiddenApps != Set(saved) {
            hiddenApps = Set(saved)
            listHiddenApps()
            save()
        }
        noteUsage()
        if isManaging, let target = targetList(saved: saved), target != saved, hasAccess != false {
            let (indicator, hiddenApps) = (indicator, hiddenApps)
            let isSaved = await HiddenLiveActivities.write(target)
            hasAccess = isSaved
            // Unless something changed meanwhile, macOS's list now is what the user chose.
            if isSaved, indicator == .liveActivity, self.indicator == indicator, self.hiddenApps == hiddenApps {
                listDiffers = false
            }
        } else if isManaging, indicator == .liveActivity, hiddenApps == Set(saved) {
            listDiffers = false
        }
        icon.setGoal(iconGoal)
    }

    /// Apps hidden elsewhere belong in the list too, even if they haven't used App Protection Override lately.
    private func listHiddenApps() {
        for id in hiddenApps.subtracting(apps.map(\.id)).sorted() {
            guard let path = installedPath(for: id) else { continue }
            apps.append(ProtectionOverrideApp(id: id, name: FileManager.default.displayName(atPath: path), bundlePath: path))
        }
    }

    /// Where an app is, or `nil` if it's not installed anymore. Its identifier is a path if it has no bundle.
    private func installedPath(for id: String) -> String? {
        guard id.hasPrefix("/") else { return NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)?.path }
        return FileManager.default.fileExists(atPath: id) ? id : nil
    }

    private func isInstalled(_ app: ProtectionOverrideApp) -> Bool {
        installedPath(for: app.id) != nil || app.bundlePath.map(FileManager.default.fileExists(atPath:)) == true
    }

    /// Adds apps that use App Protection Override for the first time, updates when the others did, and drops uninstalled
    /// ones. Those stay in `hiddenApps`, so they're still hidden if they come back.
    private func noteUsage() {
        var updated = apps.filter { $0.isActive() || isInstalled($0) }
        var newlyHidden: Set<String> = []
        for app in ProtectionOverrideUsage.apps(in: watcher?.usageState) + ProtectionOverrideUsage.eventTapOwners() {
            guard let index = updated.firstIndex(where: { $0.id == app.id }) else {
                Logger.liveActivities.notice("New app uses App Protection Override: \(app.id, privacy: .public)")
                updated.append(app)
                if hidesNewApps { newlyHidden.insert(app.id) }
                continue
            }
            // macOS updates the time every few seconds; that precision isn't worth redrawing and saving for.
            if let lastUsed = app.lastUsed, lastUsed > (updated[index].lastUsed ?? .distantPast).addingTimeInterval(30) {
                updated[index] = app
            }
        }
        guard updated != apps else { return }
        apps = updated
        if !newlyHidden.isSubset(of: hiddenApps) {
            hiddenApps.formUnion(newlyHidden)
            listDiffers = true
        }
        save()
    }

    /// What macOS's list should hold, or `nil` to leave it. Keeps macOS's order, so an unchanged list stays equal.
    private func targetList(saved: [String]) -> [String]? {
        switch indicator {
        case .liveActivity:
            guard listDiffers else { return nil }
            return saved.filter(hiddenApps.contains) + hiddenApps.subtracting(saved).sorted()
        case .menuBarIcon, .nothing:
            return saved + hiddenApps.union(apps.map(\.id)).subtracting(saved).sorted()
        }
    }

    private var iconGoal: ProtectionOverrideIcon.Goal {
        guard isManaging else { return .unmanaged }
        switch indicator {
        case .liveActivity:
            // Without hidden Live Activities macOS has no reason to show the icon.
            return hiddenApps.isEmpty ? .unmanaged : .hidden
        case .menuBarIcon:
            return isIconVisible && apps.contains { $0.isActive() && isShown($0.id) } ? .shown : .hidden
        case .nothing:
            return .hidden
        }
    }
}
