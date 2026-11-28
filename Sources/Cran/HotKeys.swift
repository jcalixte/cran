import AppKit
import Carbon.HIToolbox
import CranCore

/// ⌘⇧3 and ⌘⇧4, through `RegisterEventHotKey`: no Accessibility grant, unlike an event tap.
///
/// Carbon does not arbitrate: while macOS's own screenshot shortcuts are on, registering still
/// succeeds and the chord never arrives. `SystemShortcuts` is how Cran finds out.
@MainActor
final class HotKeys {
    enum Chord: UInt32 {
        case fullscreen = 1
        case area = 2

        /// Carbon counts keys by position, so the chord follows the physical key across layouts.
        var key: Int {
            switch self {
            case .fullscreen: kVK_ANSI_3
            case .area: kVK_ANSI_4
            }
        }
    }

    /// `'CRAN'`, scoping the ids below to this app.
    private static let signature = OSType(0x4352_414E)

    private let onPress: (Chord) -> Void
    private var references: [EventHotKeyRef] = []
    private var handler: EventHandlerRef?

    init(onPress: @escaping (Chord) -> Void) {
        self.onPress = onPress
    }

    func register() throws(Refusal) {
        var wanted = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        // A C function pointer captures nothing, so `self` travels as the user-data pointer,
        // unretained: the delegate owns this object for the life of the process.
        let installed = InstallEventHandler(
            GetEventDispatcherTarget(),
            { _, event, context in
                guard let event, let context else { return OSStatus(eventNotHandledErr) }
                var pressed = EventHotKeyID()
                let read = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &pressed
                )
                guard read == noErr, let chord = HotKeys.Chord(rawValue: pressed.id) else {
                    return OSStatus(eventNotHandledErr)
                }
                let hotKeys = Unmanaged<HotKeys>.fromOpaque(context).takeUnretainedValue()
                MainActor.assumeIsolated { hotKeys.onPress(chord) }
                return noErr
            },
            1,
            &wanted,
            Unmanaged.passUnretained(self).toOpaque(),
            &handler
        )
        guard installed == noErr else {
            throw Refusal("Cran could not listen for ⌘⇧3 and ⌘⇧4 (Carbon error \(installed)).")
        }

        for chord in [Chord.fullscreen, .area] {
            var reference: EventHotKeyRef?
            let registered = RegisterEventHotKey(
                UInt32(chord.key),
                UInt32(cmdKey | shiftKey),
                EventHotKeyID(signature: Self.signature, id: chord.rawValue),
                GetEventDispatcherTarget(),
                0,
                &reference
            )
            guard registered == noErr, let reference else {
                throw Refusal("Cran could not take its Shortcuts (Carbon error \(registered)).")
            }
            references.append(reference)
        }
    }
}
