import AppKit
import Testing
@testable import ZestApp

@MainActor
final class AwakeServiceTests {
    init() {
        AwakeService.shared.disable()
    }

    isolated deinit {
        AwakeService.shared.disable()
    }

    @Test func testAwakeServiceCreation() {
        _ = AwakeService.shared
    }

    @Test func testSingleton() {
        let service1 = AwakeService.shared
        let service2 = AwakeService.shared
        #expect(service1 === service2)
    }

    @Test func testInitialStateIsDisabled() {
        let service = AwakeService.shared
        #expect(service.currentMode == .disabled)
    }

    @Test func testToggleSystemAwake_turnsOn() {
        let service = AwakeService.shared
        #expect(service.currentMode == .disabled)
        
        service.toggle(mode: .system)
        
        #expect(service.currentMode == .system)
    }

    @Test func testToggleSystemAwake_turnsOff() {
        let service = AwakeService.shared
        service.toggle(mode: .system)
        #expect(service.currentMode == .system)
        
        service.toggle(mode: .system)
        
        #expect(service.currentMode == .disabled)
    }

    @Test func testToggleFullAwake_turnsOn() {
        let service = AwakeService.shared
        #expect(service.currentMode == .disabled)
        
        service.toggle(mode: .full)
        
        #expect(service.currentMode == .full)
    }

    @Test func testToggleFullAwake_turnsOff() {
        let service = AwakeService.shared
        service.toggle(mode: .full)
        #expect(service.currentMode == .full)
        
        service.toggle(mode: .full)
        
        #expect(service.currentMode == .disabled)
    }

    @Test func testSwitchFromSystemToFull() {
        let service = AwakeService.shared
        service.toggle(mode: .system)
        #expect(service.currentMode == .system)
        
        service.toggle(mode: .full)
        
        #expect(service.currentMode == .full)
    }

    @Test func testSwitchFromFullToSystem() {
        let service = AwakeService.shared
        service.toggle(mode: .full)
        #expect(service.currentMode == .full)
        
        service.toggle(mode: .system)
        
        #expect(service.currentMode == .system)
    }

    @Test func testDisable_turnsOffActiveMode() {
        let service = AwakeService.shared
        service.toggle(mode: .full)
        #expect(service.currentMode == .full)
        
        service.disable()
        
        #expect(service.currentMode == .disabled)
    }

    @Test func launching_withoutASavedAwakeMode_keepsTheMacFreeToSleep() {
        let service = AwakeService.shared
        PreferencesManager.shared.savedAwakeMode = .disabled

        service.applySavedPreference()

        #expect(service.currentMode == .disabled)
    }

    @Test func launching_withASavedAwakeMode_whileAnotherAppKeepsTheMacAwake_holdsZestsOwnAssertion() {
        let service = AwakeService.shared
        var otherAppAssertion: IOPMAssertionID = 0
        IOPMAssertionCreateWithName(
            kIOPMAssertionTypePreventUserIdleSystemSleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            "Other app keeping the Mac awake" as CFString,
            &otherAppAssertion
        )
        PreferencesManager.shared.savedAwakeMode = .system

        service.applySavedPreference()
        IOPMAssertionRelease(otherAppAssertion)

        #expect(service.currentMode == .system)
        #expect(zestAssertionNames().contains("Zest - Prevent System Sleep"), "Zest should keep the Mac awake itself, not rely on another app")

        service.toggle(mode: .system)

        #expect(service.currentMode == .disabled, "Turning Keep Awake off after a restore should work")
        #expect(!zestAssertionNames().contains("Zest - Prevent System Sleep"))
        PreferencesManager.shared.savedAwakeMode = .disabled
    }

    private func zestAssertionNames() -> [String] {
        var byProcess: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsByProcess(&byProcess) == kIOReturnSuccess,
              let processes = byProcess?.takeRetainedValue() as NSDictionary?,
              let assertions = processes[NSNumber(value: getpid())] as? [[String: Any]]
        else { return [] }
        return assertions.compactMap { $0[kIOPMAssertionNameKey] as? String }
    }

    @Test func testIsActive_returnsCorrectState() {
        let service = AwakeService.shared
        
        #expect(!service.isActive(mode: .system))
        #expect(!service.isActive(mode: .full))
        
        service.toggle(mode: .system)
        #expect(service.isActive(mode: .system))
        #expect(!service.isActive(mode: .full))
        
        service.toggle(mode: .full)
        #expect(!service.isActive(mode: .system))
        #expect(service.isActive(mode: .full))
    }
}
