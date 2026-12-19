//
//  BrewCommandsTests.swift
//  BrewCoreTests
//

@testable import BrewCore
import Foundation
import Testing

struct BrewCommandsTests {
    @Test func `install builds formula argv and kind`() {
        let command = BrewCommands.install("git", kind: .formula)
        #expect(command.arguments == ["install", "--formula", "git"])
        #expect(command.operationKind == .installFormula)
    }

    @Test func `install builds cask argv and kind`() {
        let command = BrewCommands.install("docker", kind: .cask)
        #expect(command.arguments == ["install", "--cask", "docker"])
        #expect(command.operationKind == .installCask)
    }

    @Test func `upgrade builds argv and kind per kind`() {
        #expect(BrewCommands.upgrade("git", kind: .formula).arguments == ["upgrade", "--formula", "git"])
        #expect(BrewCommands.upgrade("git", kind: .formula).operationKind == .upgradeFormula)
        #expect(BrewCommands.upgrade("docker", kind: .cask).operationKind == .upgradeCask)
    }

    @Test func `uninstall builds argv and kind per kind`() {
        #expect(BrewCommands.uninstall("git", kind: .formula).arguments == ["uninstall", "--formula", "git"])
        #expect(BrewCommands.uninstall("git", kind: .formula).operationKind == .uninstallFormula)
        #expect(BrewCommands.uninstall("docker", kind: .cask).operationKind == .uninstallCask)
    }

    @Test func `bulkUpgrade carries the selection argv under upgradeAll`() {
        let selection = BrewUpgradeSelection.explicit(["git", "slack"])
        let command = BrewCommands.bulkUpgrade(selection)
        #expect(command.arguments == selection.arguments)
        #expect(command.operationKind == .upgradeAll)
    }

    @Test func `selfUpgrade upgrades the app's own cask under upgradeApp`() {
        let command = BrewCommands.selfUpgrade()
        #expect(command.arguments == ["upgrade", "--cask", "homebrew-app"])
        #expect(command.arguments == ["upgrade", "--cask", SelfUpgradeIdentity.caskToken])
        #expect(command.operationKind == .upgradeApp)
    }

    @Test func `doctorFix passes the argv through under doctorFix`() {
        let command = BrewCommands.doctorFix(arguments: ["link", "openssl@3"])
        #expect(command.arguments == ["link", "openssl@3"])
        #expect(command.operationKind == .doctorFix)
    }

    @Test func `doctorRead runs brew doctor under doctorRead`() {
        let command = BrewCommands.doctorRead()
        #expect(command.arguments == ["doctor"])
        #expect(command.operationKind == .doctorRead)
    }

    @Test func `bundleDump writes the chosen file under bundleDump`() {
        let command = BrewCommands.bundleDump(fileURL: URL(fileURLWithPath: "/tmp/Brewfile"))
        #expect(command.arguments == ["bundle", "dump", "--file=/tmp/Brewfile", "--force"])
        #expect(command.operationKind == .bundleDump)
    }

    @Test func `bundleInstall preserves a file path with spaces and does not request upgrades or cleanup`() {
        let command = BrewCommands.bundleInstall(fileURL: URL(fileURLWithPath: "/tmp/My Brewfile"))
        #expect(command.arguments == ["bundle", "install", "--no-upgrade", "--file=/tmp/My Brewfile"])
        #expect(command.operationKind == .bundleInstall)
        #expect(command.operationKind.isMutating)
        #expect(command.displayCommand == "brew bundle install --no-upgrade '--file=/tmp/My Brewfile'")
    }

    @Test func `cleanup runs brew cleanup under cleanup`() {
        let command = BrewCommands.cleanup(pruneAll: false)
        #expect(command.arguments == ["cleanup"])
        #expect(command.operationKind == .cleanup)
    }

    @Test func `prune all adds --prune=all`() {
        #expect(BrewCommands.cleanup(pruneAll: true).arguments == ["cleanup", "--prune=all"])
    }

    @Test func `displayCommand renders the literal a person would type`() {
        let command = BrewCommands.bundleDump(fileURL: URL(fileURLWithPath: "/tmp/Brewfile"))
        #expect(command.displayCommand == "brew bundle dump --file=/tmp/Brewfile --force")
    }

    @Test func `displayCommand quotes arguments containing spaces`() {
        let command = BrewCommands.bundleDump(fileURL: URL(fileURLWithPath: "/Users/me/My Brewfile"))
        #expect(command.displayCommand == "brew bundle dump '--file=/Users/me/My Brewfile' --force")
    }
}
