import SwiftUI

// MARK: - Screen 1: Home / Splash

struct HomeView: View {

    @StateObject private var appState = AppState()
    @State private var showPicker = false

    // Placeholder colour grid for the hero photo mosaic
    private let gridColors: [Color] = [
        Color(hex: "#4a6741"), Color(hex: "#7a5c3e"), Color(hex: "#3e5a7a"),
        Color(hex: "#6b4a7a"), Color(hex: "#7a6b4a"), Color(hex: "#4a7a6b"),
        Color(hex: "#7a4a4a"), Color(hex: "#4a5e7a"), Color(hex: "#6b7a4a"),
    ]

    var body: some View {
        NavigationStack(path: $appState.navigationPath) {
            ZStack(alignment: .bottom) {
                Color(hex: "#0d1117").ignoresSafeArea()

                VStack(spacing: 0) {
                    photoGrid
                    Spacer()
                }

                // Gradient overlay fading the grid into the background
                VStack {
                    Spacer().frame(height: 220)
                    LinearGradient(
                        colors: [Color(hex: "#0d1117").opacity(0), Color(hex: "#0d1117")],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 200)
                    Spacer()
                }
                .allowsHitTesting(false)

                // Hero text + CTA
                VStack(alignment: .leading, spacing: 0) {
                    Spacer()
                    heroText
                        .padding(.bottom, 32)
                    ctaBar
                        .padding(.bottom, 40)
                }
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .navigationDestination(for: AppRoute.self) { route in
                switch route {
                case .picker:
                    PhotoPickerView()
                        .environmentObject(appState)
                case .edit:
                    EditPhotoView()
                        .environmentObject(appState)
                case .export:
                    ExportView()
                        .environmentObject(appState)
                }
            }
        }
        .tint(Color(hex: "#2a9d8f"))
    }

    // MARK: Photo grid

    private var photoGrid: some View {
        LazyVGrid(
            columns: [GridItem(.flexible(), spacing: 6),
                      GridItem(.flexible(), spacing: 6),
                      GridItem(.flexible(), spacing: 6)],
            spacing: 6
        ) {
            ForEach(Array(gridColors.enumerated()), id: \.offset) { idx, color in
                RoundedRectangle(cornerRadius: 14)
                    .fill(color)
                    .overlay(
                        LinearGradient(
                            colors: [Color.white.opacity(0.12), Color.clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    )
                    .aspectRatio(idx % 4 == 0 ? 0.75 : 1, contentMode: .fit)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }

    // MARK: Hero text

    private var heroText: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Protect privacy")
                .font(.system(size: 36, weight: .light, design: .default))
                .foregroundColor(.white)

            VStack(alignment: .leading, spacing: 2) {
                Text("before you share")
                    .font(.system(size: 36, weight: .bold, design: .default))
                    .foregroundColor(.white)

                // Teal squiggle underline
                SquiggleUnderline()
                    .stroke(Color(hex: "#2a9d8f"), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .frame(width: 220, height: 10)
            }

            Text("Blur faces, objects, names, and sensitive areas directly on your device.")
                .font(.system(size: 15, weight: .regular))
                .foregroundColor(.white.opacity(0.5))
                .lineSpacing(4)
                .padding(.top, 16)
        }
    }

    // MARK: CTA bar

    private var ctaBar: some View {
        HStack(spacing: 12) {
            // Camera icon button
            Button {
                appState.navigationPath.append(AppRoute.picker)
            } label: {
                Image(systemName: "camera")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(Color(hex: "#2a9d8f"))
                    .frame(width: 56, height: 56)
                    .background(Color(hex: "#1c3a3f"))
                    .clipShape(Circle())
            }

            // Start Editing pill
            Button {
                appState.navigationPath.append(AppRoute.picker)
            } label: {
                HStack(spacing: 8) {
                    Text("Choose Photo")
                        .font(.system(size: 17, weight: .semibold))
                    Image(systemName: "arrow.right")
                        .font(.system(size: 15, weight: .semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(Color(hex: "#2a9d8f"))
                .clipShape(Capsule())
            }
        }
    }
}

// MARK: - Navigation Route

enum AppRoute: Hashable {
    case picker
    case edit
    case export
}

// MARK: - Squiggle Shape

struct SquiggleUnderline: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let mid = rect.midY
        path.move(to: CGPoint(x: 0, y: mid + 3))
        path.addCurve(
            to: CGPoint(x: w * 0.33, y: mid - 3),
            control1: CGPoint(x: w * 0.10, y: mid - 4),
            control2: CGPoint(x: w * 0.22, y: mid + 4)
        )
        path.addCurve(
            to: CGPoint(x: w * 0.66, y: mid + 3),
            control1: CGPoint(x: w * 0.44, y: mid - 4),
            control2: CGPoint(x: w * 0.55, y: mid + 5)
        )
        path.addCurve(
            to: CGPoint(x: w, y: mid - 2),
            control1: CGPoint(x: w * 0.77, y: mid - 4),
            control2: CGPoint(x: w * 0.88, y: mid + 3)
        )
        return path
    }
}

// MARK: - Color hex extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

#Preview {
    HomeView()
}
