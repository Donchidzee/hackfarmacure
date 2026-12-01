import MapKit
import SwiftUI

/// Where an illness is studied, after the EMA's trial map: the map fills the screen, Italy first, with the illness and
/// the totals floating in glass on top. Blue dots look for patients now; a dot opens its studies.
struct TrialMapView: View {
    @Bindable var trials: TrialMap
    let profile: CareProfile
    /// Whether the tab shows: the profile's illness is searched the first time it does.
    let isSelected: Bool

    @State private var camera = MapCameraPosition.region(Self.italy)
    @State private var selectedPlace: TrialPlace?
    @State private var isSearchShown = false
    @State private var isListShown = false

    /// Italy first: the people using FarmaCure live here. Pinch out for Europe and the world.
    private static let italy = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 42.0, longitude: 12.6),
        span: MKCoordinateSpan(latitudeDelta: 11, longitudeDelta: 11)
    )

    var body: some View {
        Map(position: $camera) {
            ForEach(trials.result?.places ?? []) { place in
                Annotation(place.title, coordinate: place.coordinate, anchor: .center) {
                    Button {
                        selectedPlace = place
                    } label: {
                        TrialDot(place: place)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(place.title): \(studiesHere(place.studies.count))")
                    .accessibilityValue(place.isRecruiting ? Text("Looking for patients") : Text("Not looking for patients now"))
                }
                .annotationTitles(.hidden)
            }
        }
        .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
        .safeAreaInset(edge: .top) {
            header
        }
        .overlay(alignment: .bottomTrailing) {
            DoctorButton(message: DoctorMessage.trials(illness: trials.illness ?? profile.details.illness, result: trials.result))
                .padding(16)
        }
        .sheet(item: $selectedPlace) { place in
            NavigationStack {
                TrialPlaceView(place: place)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(role: .cancel) {
                                selectedPlace = nil
                            }
                        }
                    }
            }
            .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $isSearchShown) {
            TrialSearchView(trials: trials, details: profile.details)
        }
        .sheet(isPresented: $isListShown) {
            TrialPlacesView(trials: trials, details: profile.details)
        }
        .onChange(of: trials.onlyRecruiting) {
            trials.refresh()
        }
        .task(id: isSelected) {
            guard isSelected, trials.result == nil, !trials.isSearching, let illness = profile.details.illness else { return }
            trials.search(illness, english: profile.details.englishIllness)
        }
    }

    /// Like a map app's: the illness to pick on top, the totals underneath, and the places a tap away.
    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                isSearchShown = true
            } label: {
                HStack(spacing: 8) {
                    if trials.illness == nil {
                        Image(systemName: "magnifyingglass")
                    }
                    Text(illnessTitle)
                        .lineLimit(1)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.subheadline.weight(.semibold))
                }
                .font(.title3.weight(.semibold))
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: .capsule)
            .accessibilityHint("Searches another illness.")

            totals
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var totals: some View {
        HStack(spacing: 8) {
            if trials.isSearching {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Searching the official registries…")
                        .font(.subheadline.weight(.medium))
                }
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
            } else if let message = trials.message {
                Text(message)
                    .font(.subheadline.weight(.medium))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
            } else {
                total(trials.result?.studies, label: "Studies")
                total(trials.result?.sites, label: "Sites")
                total(trials.result?.studiesInItaly, label: "In Italy")
            }
            Button {
                isListShown = true
            } label: {
                Image(systemName: "chevron.right")
                    .font(.headline)
                    .frame(width: 48, height: 48)
                    .contentShape(.circle)
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: .circle)
            .disabled(trials.result == nil)
            .accessibilityLabel("Where It's Studied")
        }
        .padding(.leading, 22)
        .padding(.trailing, 8)
        .padding(.vertical, 8)
        .glassEffect(.regular, in: .capsule)
    }

    private var illnessTitle: String {
        guard let illness = trials.illness ?? profile.details.illness else { return String(localized: "Search an Illness") }
        return illness.prefix(1).uppercased() + illness.dropFirst()
    }

    private func total(_ value: Int?, label: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value.map { $0.formatted() } ?? "–")
                .font(.title2.bold())
                .contentTransition(.numericText())
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func studiesHere(_ count: Int) -> String {
        count == 1 ? String(localized: "1 study") : String(localized: "\(count) studies")
    }
}
