import Foundation
import Testing
@testable import VxUpdates

@Test func idleNeedsTenContinuousSecondsAfterTheLastBlocker() {
    let start = ContinuousClock.Instant.now
    var interval = IdleInterval()
    let results = [0, 9, 10, 11, 20, 21].map { seconds in
        interval.isReady(blocked: seconds == 10, at: start + .seconds(seconds))
    }
    #expect(results == [false, false, false, false, false, true])
}

@MainActor
@Test func unavailableUpdateCommandsRespectTheHostPolicy() {
    var visits = 0
    let updates = VxUpdater(enabled: false, appName: "Notes") { visits += 1 }
    for policy in [VxUpdateMenuItems.Unavailable.hidden, .disabled] {
        let menu = VxUpdateMenuItems(updates: updates, unavailable: policy)
        #expect(!menu.canUseCheckCommand)
        menu.checkForUpdates()
    }
    #expect(visits == 0)
    let preview = VxUpdateMenuItems(updates: updates, unavailable: .openSettings)
    #expect(preview.canUseCheckCommand)
    preview.checkForUpdates()
    #expect(visits == 1)
    #expect(updates.status == .idle)
    #expect(!updates.canCheck)
}

@MainActor
@Test func disabledBuildNeverChecks() {
    let updater = VxUpdater(enabled: false, appName: "Notes", openSettings: {})
    updater.checkForUpdates(in: UUID())
    #expect(!updater.canCheck)
    #expect(updater.status == .idle)
    #expect(updater.title == "Notes")
    #expect(updater.statusLinkText == "Local build")
    #expect(!updater.noticeVisible)
}

@MainActor
@Test func compactStatusTracksTheSameSessionWithoutInstalling() {
    let updater = VxUpdater(enabled: false, appName: "Notes", openSettings: {})
    #expect(updater.compactStatus == "Check for Updates")
    var replies = 0
    updater.ready { _ in replies += 1 }
    #expect(updater.compactStatus == "Ready to Install")
    updater.dismissNotice()
    #expect(updater.compactStatus == "Ready to Install")
    #expect(replies == 0)
    updater.installOnQuit()
    #expect(updater.compactStatus == "Installs on Quit")
    #expect(replies == 1)
}

@MainActor
@Test func installOnQuitDismissesExactlyOnce() {
    let updater = VxUpdater(enabled: false, openSettings: {})
    var dismissals = 0
    updater.ready { choice in
        #expect(choice == .dismiss)
        dismissals += 1
    }
    updater.installOnQuit()
    updater.installOnQuit()
    updater.relaunchNow()
    #expect(dismissals == 1)
    #expect(updater.status == .onQuit)
    #expect(updater.allowTermination())
}

@MainActor
@Test func explicitRelaunchRespectsHostVeto() {
    let updater = VxUpdater(enabled: false, openSettings: {})
    var installs = 0
    updater.ready { choice in
        #expect(choice == .install)
        installs += 1
    }
    updater.relaunchNow()
    #expect(updater.compactStatus == "Relaunching…")
    #expect(updater.allowTermination())
    updater.terminationCancelled()
    #expect(updater.compactStatus == "Relaunch Paused")
    #expect(updater.status == .retryRelaunch)
    #expect(updater.noticeVisible)
    #expect(installs == 1)
}

@MainActor
@Test func noticeFollowsHostWindowAndCanBeDismissed() {
    let target = UUID()
    let updater = VxUpdater(enabled: false, noticeTarget: { $0 ?? target }, openSettings: {})
    updater.ready { _ in }
    #expect(updater.showsNotice(in: target))
    #expect(!updater.showsNotice(in: UUID()))
    updater.dismissNotice()
    #expect(!updater.showsNotice(in: target))
    #expect(updater.canRelaunch)
}
