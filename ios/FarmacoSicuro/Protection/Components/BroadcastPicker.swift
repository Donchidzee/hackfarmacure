import ReplayKit
import SwiftUI

/// The system's screen-sharing sheet, opened from a button of the app's own.
struct BroadcastPicker: UIViewRepresentable {
    let picker: RPSystemBroadcastPickerView

    func makeUIView(context: Context) -> RPSystemBroadcastPickerView {
        picker.preferredExtension = "com.lorenzomatrullo.FarmacoSicuro.ScreenReader"
        picker.showsMicrophoneButton = false
        return picker
    }

    func updateUIView(_ uiView: RPSystemBroadcastPickerView, context: Context) {}
}

extension RPSystemBroadcastPickerView {
    /// ReplayKit offers no call to open the sheet: its own button does it.
    func open() {
        subviews.lazy.compactMap { $0 as? UIButton }.first?.sendActions(for: .touchUpInside)
    }
}
