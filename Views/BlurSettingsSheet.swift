import SwiftUI

// MARK: - Screen 4: Blur Settings Bottom Sheet

struct BlurSettingsSheet: View {

    @EnvironmentObject private var appState: AppState
    @Binding var isPresented: Bool

    // Local state — seeded from the selected region (or defaults)
    @State private var blurType: BlurType = .gaussian
    @State private var strength: Double = 70
    @State private var shape: BlurShape = .rectangle

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {

            // Section: Blur Type
            settingsSection(title: "Blur Type") {
                HStack(spacing: 8) {
                    ForEach(BlurType.allCases) { type in
                        Button {
                            blurType = type
                        } label: {
                            Text(type.rawValue)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(blurType == type ? .white : .white.opacity(0.45))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(blurType == type ? Color(hex: "#2a9d8f") : Color(hex: "#0d1117"))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Section: Strength slider
            settingsSection(title: "Strength", trailing: "\(Int(strength))%") {
                VStack(spacing: 6) {
                    Slider(value: $strength, in: 10...100, step: 1)
                        .tint(Color(hex: "#2a9d8f"))
                    HStack {
                        Text("Soft")
                        Spacer()
                        Text("Strong")
                    }
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.3))
                }
            }

            // Section: Shape
            settingsSection(title: "Shape") {
                HStack(spacing: 10) {
                    ForEach(BlurShape.allCases) { s in
                        Button {
                            shape = s
                        } label: {
                            VStack(spacing: 8) {
                                Image(systemName: s.systemImage)
                                    .font(.system(size: 20))
                                Text(s.rawValue)
                                    .font(.system(size: 11, weight: .medium))
                            }
                            .foregroundColor(shape == s ? Color(hex: "#2a9d8f") : .white.opacity(0.4))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(shape == s ? Color(hex: "#1c3a3f") : Color(hex: "#0d1117"))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .strokeBorder(
                                        shape == s ? Color(hex: "#2a9d8f") : Color.clear,
                                        lineWidth: 1.5
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Spacer()

            // Apply button
            Button {
                if let id = appState.selectedRegionID {
                    appState.updateRegion(id, blurType: blurType, shape: shape, strength: strength)
                }
                isPresented = false
            } label: {
                Text("Apply")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Color(hex: "#2a9d8f"))
                    .clipShape(RoundedRectangle(cornerRadius: 18))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .padding(.bottom, 32)
        .onAppear {
            // Seed panel from currently selected region
            if let region = appState.selectedRegion {
                blurType = region.blurType
                strength = region.strength
                shape = region.shape
            }
        }
    }

    // MARK: Helper — section builder

    @ViewBuilder
    private func settingsSection<Content: View>(
        title: String,
        trailing: String? = nil,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title.uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.white.opacity(0.45))
                    .tracking(1.0)
                Spacer()
                if let trailing {
                    Text(trailing)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Color(hex: "#2a9d8f"))
                }
            }
            content()
        }
    }
}

#Preview {
    Color(hex: "#1c2333").ignoresSafeArea()
        .sheet(isPresented: .constant(true)) {
            BlurSettingsSheet(isPresented: .constant(true))
                .environmentObject({
                    let s = AppState()
                    s.addRegion()
                    s.selectedRegionID = s.blurRegions.first?.id
                    return s
                }())
                .presentationDetents([.height(460)])
                .presentationDragIndicator(.visible)
                .presentationBackground(Color(hex: "#1c2333"))
        }
}
