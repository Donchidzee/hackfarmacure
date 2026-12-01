import SwiftUI

/// Floats over the screens where a doctor has the last word: the treatment, the assistant and the clinical trials.
struct DoctorButton: View {
    let message: String

    @State private var isShown = false

    var body: some View {
        Button("Contact Your Doctor", systemImage: "stethoscope") {
            isShown = true
        }
        .font(.subheadline.weight(.semibold))
        .buttonStyle(.glass)
        .controlSize(.large)
        .accessibilityHint("Prepares a message for your doctor about what you're looking at.")
        .sheet(isPresented: $isShown) {
            ContactDoctorView(message: message)
        }
    }
}

/// A ready message for the doctor, sent through the app the person picks, and 112 for an emergency.
/// FarmaCure keeps no doctor's contact: nothing is sent until the person chooses where.
struct ContactDoctorView: View {
    @Environment(\.dismiss) private var dismiss

    let message: String

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Label("Your doctor knows your history and decides what's right for you. Send them what you found, ready to read.", systemImage: "stethoscope")
                }

                Section {
                    Text(message)
                        .textSelection(.enabled)
                    ShareLink(item: message) {
                        Label("Send to Your Doctor", systemImage: "paperplane.fill")
                    }
                } header: {
                    Text("Your Message")
                } footer: {
                    Text("In Italian, for your doctor. Nothing is sent until you choose where.")
                }

                if let call = URL(string: "tel:112") {
                    Section {
                        Link(destination: call) {
                            Label("Emergency: Call 112", systemImage: "phone.fill")
                        }
                        .foregroundStyle(.red)
                    } footer: {
                        Text(CareAdvice.text)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Contact Your Doctor")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
