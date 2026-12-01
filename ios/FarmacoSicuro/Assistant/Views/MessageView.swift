import SwiftUI

/// One message: the person's question in a bubble, or an answer beside the orb with where it comes from and what
/// to do next. Never a study's title, a medicine or a pharmacy's name.
struct MessageView: View {
    let message: AssistantMessage
    let useLocation: (PharmacyRequest?) -> Void
    let showMap: (String) -> Void
    let showProtection: () -> Void

    var body: some View {
        if message.isFromPerson {
            HStack {
                Spacer(minLength: 48)
                Text(message.text)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color.accentColor, in: .rect(cornerRadius: 20))
            }
        } else {
            HStack(alignment: .top, spacing: 10) {
                AssistantOrb(isAnimating: false)
                    .frame(width: 26, height: 26)
                VStack(alignment: .leading, spacing: 12) {
                    Text(message.text)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                    ForEach(message.sites) { site in
                        siteRow(site)
                    }
                    ForEach(message.pharmacies) { pharmacy in
                        pharmacyRow(pharmacy)
                    }
                    actions
                    sources
                    if let note = message.note {
                        Text(note)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if message.isRephrased {
                        Text("Rephrased on your iPhone, from the source only.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
            }
        }
    }

    @ViewBuilder
    private var actions: some View {
        switch message.action {
        case .call112:
            if let call = URL(string: "tel:112") {
                Link(destination: call) {
                    Label("Call 112", systemImage: "phone.fill")
                }
                .buttonStyle(.glassProminent)
                .tint(.red)
            }
        case .useLocation:
            Button("Use My Location", systemImage: "location.fill") {
                useLocation(message.pharmacyRequest)
            }
            .buttonStyle(.glassProminent)
        case .reportToAIFA:
            Button("Check Sellers with Protection", systemImage: "checkmark.shield.fill", action: showProtection)
                .buttonStyle(.glassProminent)
            if let source = message.source, let url = URL(string: source.url) {
                Link(destination: url) {
                    Label("Report an Offer to AIFA", systemImage: "exclamationmark.bubble")
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
            }
        case .askYourDoctor:
            Label("A Question for Your Doctor", systemImage: "list.clipboard")
                .font(.footnote.bold())
                .foregroundStyle(.tint)
        case nil:
            EmptyView()
        }
        if let illness = message.searchedIllness {
            Button("See on the Map", systemImage: "map") {
                showMap(illness)
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
        }
    }

    @ViewBuilder
    private var sources: some View {
        if let source = message.source, message.action != .reportToAIFA {
            sourceLink(source)
        }
        ForEach(message.otherSources, id: \.url) { source in
            sourceLink(source)
        }
    }

    @ViewBuilder
    private func sourceLink(_ source: Fonte) -> some View {
        if let url = URL(string: source.url) {
            Link(destination: url) {
                Text("Source: \(source.nome)")
                    .font(.footnote)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func siteRow(_ site: StudySite) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "mappin.circle.fill")
                .font(.title2)
                .foregroundStyle(.tint)
            VStack(alignment: .leading, spacing: 1) {
                Text("\(site.city), \(site.country)")
                    .font(.subheadline.bold())
                Text(siteDetail(site))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }

    private func siteDetail(_ site: StudySite) -> String {
        guard let kilometres = site.kilometres else { return site.code }
        let distance = kilometres < 10 ? String(localized: "In your area") : String(localized: "About \(kilometres) km away")
        return "\(distance) · \(site.code)"
    }

    @ViewBuilder
    private func pharmacyRow(_ pharmacy: FoundPharmacy) -> some View {
        if let url = pharmacy.mapURL {
            Link(destination: url) {
                HStack(spacing: 10) {
                    Image(systemName: "cross.case.fill")
                        .font(.title2)
                        .foregroundStyle(.tint)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Farmacia")
                            .font(.subheadline.bold())
                        Text("\(pharmacy.address), \(pharmacy.town)")
                            .font(.subheadline)
                        if let kilometres = pharmacy.kilometres {
                            Text(pharmacyDistance(kilometres))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .multilineTextAlignment(.leading)
                    .foregroundStyle(.primary)
                    Spacer(minLength: 0)
                    Image(systemName: "map")
                        .foregroundStyle(.secondary)
                }
                .padding(10)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
            }
            .accessibilityElement(children: .combine)
            .accessibilityHint("Opens the map.")
        }
    }

    /// «1.4 km · 23 min on foot», on foot only when it's walkable.
    private func pharmacyDistance(_ kilometres: Double) -> String {
        let distance = Measurement(value: kilometres, unit: UnitLength.kilometers)
            .formatted(.measurement(width: .abbreviated, usage: .road))
        let walkable = kilometres <= Contenuti.shared.farmacie.aPiediKm
        return walkable ? String(localized: "\(distance) · \(Pharmacies.minutes(kilometres)) min on foot") : distance
    }
}

/// While the assistant works on an answer.
struct ThinkingRow: View {
    var body: some View {
        HStack(spacing: 10) {
            AssistantOrb(isThinking: true)
                .frame(width: 26, height: 26)
            Text("Thinking…")
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}
