import Cocoa
import Carbon.HIToolbox
import IOKit.hidsystem

enum KeyMappingMode {
    case swapCommandOption
    case native
    case cmdToCtrlKeepCtrl
}

let mappingMode: KeyMappingMode = .swapCommandOption
let targetBundleID = "com.microsoft.rdc.macos"
let magicTag: Int64 = 0x5244504B

struct ModifierKey {
    let code: Int
    let family: CGEventFlags
    let side: CGEventFlags

    init(_ code: Int, _ family: CGEventFlags, _ side: Int32 = 0) {
        self.code = code
        self.family = family
        self.side = CGEventFlags(rawValue: UInt64(side))
    }
}

let modifierKeys = [
    ModifierKey(kVK_Shift, .maskShift, NX_DEVICELSHIFTKEYMASK),
    ModifierKey(kVK_RightShift, .maskShift, NX_DEVICERSHIFTKEYMASK),
    ModifierKey(kVK_Control, .maskControl, NX_DEVICELCTLKEYMASK),
    ModifierKey(kVK_RightControl, .maskControl, NX_DEVICERCTLKEYMASK),
    ModifierKey(kVK_Option, .maskAlternate, NX_DEVICELALTKEYMASK),
    ModifierKey(kVK_RightOption, .maskAlternate, NX_DEVICERALTKEYMASK),
    ModifierKey(kVK_Command, .maskCommand, NX_DEVICELCMDKEYMASK),
    ModifierKey(kVK_RightCommand, .maskCommand, NX_DEVICERCMDKEYMASK),
    ModifierKey(kVK_Function, .maskSecondaryFn)
]

func outputCode(_ physical: Int, _ mode: KeyMappingMode) -> Int {
    switch (mode, physical) {
    case (.swapCommandOption, kVK_Command): return kVK_Option
    case (.swapCommandOption, kVK_RightCommand): return kVK_RightOption
    case (.swapCommandOption, kVK_Option): return kVK_Command
    case (.swapCommandOption, kVK_RightOption): return kVK_RightCommand
    case (.cmdToCtrlKeepCtrl, kVK_Command): return kVK_Control
    case (.cmdToCtrlKeepCtrl, kVK_RightCommand): return kVK_RightControl
    default: return physical
    }
}

let commandOptionFlagPairs: [(CGEventFlags, CGEventFlags)] = [
    (.maskCommand, .maskAlternate),
    (CGEventFlags(rawValue: UInt64(NX_DEVICELCMDKEYMASK)),
     CGEventFlags(rawValue: UInt64(NX_DEVICELALTKEYMASK))),
    (CGEventFlags(rawValue: UInt64(NX_DEVICERCMDKEYMASK)),
     CGEventFlags(rawValue: UInt64(NX_DEVICERALTKEYMASK)))
]

func modifierFlags(for codes: Set<Int>) -> CGEventFlags {
    var flags: CGEventFlags = []
    for key in modifierKeys where codes.contains(key.code) {
        flags.formUnion([key.family, key.side])
    }
    return flags
}

struct ModifierState {
    let mode: KeyMappingMode
    private var physical: Set<Int> = []
    private var delivered: Set<Int> = []
    private var capsLock: CGEventFlags = []

    init(_ mode: KeyMappingMode) { self.mode = mode }

    mutating func prepare(_ event: CGEvent) -> Bool {
        let flags = event.flags
        let keyCode = Int(event.getIntegerValueField(.keyboardEventKeycode))
        let previous = delivered
        capsLock = flags.intersection(.maskAlphaShift)

        for key in modifierKeys {
            if !flags.contains(key.family) {
                physical.remove(key.code)
            } else if key.side.isEmpty {
                physical.insert(key.code)
            } else if flags.contains(key.side) {
                physical.insert(key.code)
            } else if modifierKeys.contains(where: {
                $0.family == key.family && !$0.side.isEmpty && flags.contains($0.side)
            }) {
                physical.remove(key.code)
            } else if event.type == .flagsChanged && key.code == keyCode {
                // Some keyboards report only the family flag for a modifier transition.
                if physical.contains(keyCode) { physical.remove(keyCode) }
                else { physical.insert(keyCode) }
            }
        }
        delivered = Set(physical.map { outputCode($0, mode) })
        if mode == .swapCommandOption {
            var mapped = flags
            for (cmd, opt) in commandOptionFlagPairs {
                mapped.subtract([cmd, opt])
                if flags.contains(cmd) { mapped.insert(opt) }
                if flags.contains(opt) { mapped.insert(cmd) }
            }
            event.flags = mapped
            if event.type == .flagsChanged {
                event.setIntegerValueField(.keyboardEventKeycode, value: Int64(outputCode(keyCode, mode)))
            }
            return true
        }
        guard mode == .cmdToCtrlKeepCtrl else { return true }

        var mapped = flags
        if flags.contains(.maskCommand) {
            mapped.remove(.maskCommand)
            mapped.insert(.maskControl)
        }
        for key in modifierKeys where key.family == .maskCommand {
            mapped.remove(key.side)
        }
        mapped.formUnion(modifierFlags(for: delivered.filter {
            $0 == kVK_Control || $0 == kVK_RightControl
        }))
        event.flags = mapped

        if event.type == .flagsChanged {
            let code = outputCode(keyCode, mode)
            if code == kVK_Control || code == kVK_RightControl {
                // A real Control and a mapped Command can hold the same output key.
                guard previous.contains(code) != delivered.contains(code) else { return false }
                event.setIntegerValueField(.keyboardEventKeycode, value: Int64(code))
            }
        }
        return true
    }

    mutating func releaseEvents() -> [CGEvent] {
        var events: [CGEvent] = []
        for key in modifierKeys where delivered.contains(key.code) {
            delivered.remove(key.code)
            guard let event = CGEvent(keyboardEventSource: nil,
                                      virtualKey: CGKeyCode(key.code), keyDown: false) else { continue }
            event.type = .flagsChanged
            event.flags = modifierFlags(for: delivered).union(capsLock)
            events.append(event)
        }
        physical.removeAll()
        capsLock = []
        return events
    }
}

func post(_ event: CGEvent, to pid: pid_t) {
    event.setIntegerValueField(.eventSourceUserData, value: magicTag)
    event.postToPid(pid)
}

