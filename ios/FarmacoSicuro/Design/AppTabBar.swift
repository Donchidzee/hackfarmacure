import SwiftUI

/// The tabs as one glass capsule of symbols, like the switcher at the bottom of a fitness summary.
struct AppTabBar: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Binding var selection: AppTab

    @Namespace private var namespace
    @ScaledMetric(relativeTo: .title2) private var height = 54

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                Button {
                    withAnimation(reduceMotion ? nil : .smooth(duration: 0.35)) {
                        selection = tab
                    }
                } label: {
                    Image(systemName: tab.symbolName)
                        .font(.title2)
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, minHeight: height)
                        .background {
                            if selection == tab {
                                Capsule()
                                    .fill(.fill.secondary)
                                    .matchedGeometryEffect(id: "selection", in: namespace)
                            }
                        }
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(tab.title))
                .accessibilityAddTraits(selection == tab ? .isSelected : [])
            }
        }
        .padding(5)
        .glassEffect(.regular, in: .capsule)
        .sensoryFeedback(.selection, trigger: selection)
    }
}
