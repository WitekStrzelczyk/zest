import Foundation
import IOKit
import IOKit.pwr_mgt

final class AwakeService {
    static let shared: AwakeService = .init()

    private var currentAssertionID: IOPMAssertionID = 0
    private var currentAssertionType: String = ""

    private(set) var currentMode: AwakeMode = .disabled

    private(set) var isSystemCaffeinated: Bool = false

    private init() {}

    deinit {
        disable()
    }

    func checkSystemCaffeination() {
        var status: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsStatus(&status) == kIOReturnSuccess,
              let levels = status?.takeRetainedValue() as NSDictionary? as? [String: Int]
        else {
            isSystemCaffeinated = false
            return
        }
        let sleepPreventingTypes = [kIOPMAssertionTypePreventUserIdleSystemSleep, kIOPMAssertionTypePreventSystemSleep]
        isSystemCaffeinated = sleepPreventingTypes.contains { levels[$0 as String, default: 0] > 0 }
    }

    func applySavedPreference() {
        let savedMode = PreferencesManager.shared.savedAwakeMode
        guard savedMode != .disabled else { return }

        checkSystemCaffeination()
        if isSystemCaffeinated {
            enableWithoutAssertion(mode: savedMode)
        } else {
            enable(mode: savedMode)
        }
    }

    private func enableWithoutAssertion(mode: AwakeMode) {
        currentMode = mode
    }

    func isActive(mode: AwakeMode) -> Bool {
        currentMode == mode
    }

    func toggle(mode: AwakeMode) {
        if currentMode == mode {
            disable()
        } else {
            enable(mode: mode)
        }
    }

    func enable(mode: AwakeMode) {
        if currentMode != .disabled {
            disable()
        }

        let assertionType: String
        let assertionName: String

        switch mode {
        case .disabled:
            return
        case .system:
            assertionType = kIOPMAssertionTypePreventUserIdleSystemSleep as String
            assertionName = "Zest - Prevent System Sleep"
        case .full:
            assertionType = kIOPMAssertionTypePreventUserIdleDisplaySleep as String
            assertionName = "Zest - Prevent Display Sleep"
        }

        let assertionNameCF = assertionName as CFString
        var assertionID: IOPMAssertionID = 0

        guard let assertionTypeCF = assertionType as CFString? else {
            print("Failed to create CFString for assertion type")
            return
        }

        let result = IOPMAssertionCreateWithName(
            assertionTypeCF,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            assertionNameCF,
            &assertionID
        )

        if result == kIOReturnSuccess {
            currentAssertionID = assertionID
            currentAssertionType = assertionType
            currentMode = mode

            PreferencesManager.shared.savedAwakeMode = mode
        } else {
            print("Failed to create IOPMAssertion: \(result)")
        }
    }

    func disable() {
        guard currentMode != .disabled else { return }

        let result = IOPMAssertionRelease(currentAssertionID)

        if result == kIOReturnSuccess {
            currentAssertionID = 0
            currentAssertionType = ""
            currentMode = .disabled

            PreferencesManager.shared.savedAwakeMode = .disabled
        } else {
            print("Failed to release IOPMAssertion: \(result)")
        }
    }
}
