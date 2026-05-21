import SwiftUI
import PhotosUI

// MARK: - Screen 2: Photo Picker

struct PhotoPickerView: View {

    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var searchText = ""
    @State private var selectedItem: PhotosPickerItem?
    @State private var photoItems: [PhotosPickerItem] = []
    @State private var loadedImages: [String: UIImage] = [:]
    @State private var navigateToEdit = false

    // Placeholder colours shown while real photos load
    private let placeholderColors: [Color] = [
        Color(hex: "#4a6741"), Color(hex: "#7a5c3e"), Color(hex: "#3e5a7a"),
        Color(hex: "#6b4a7a"), Color(hex: "#7a6b4a"), Color(hex: "#4a7a6b"),
        Color(hex: "#7a4a4a"), Color(hex: "#4a5e7a"), Color(hex: "#6b7a4a"),
        Color(hex: "#7a4a6b"), Color(hex: "#3a6a5a"), Color(hex: "#6a5a3a"),
        Color(hex: "#3a4a6a"), Color(hex: "#5a3a6a"), Color(hex: "#6a3a3a"),
        Color(hex: "#3a6a3a"), Color(hex: "#4a4a7a"), Color(hex: "#7a4a3a"),
    ]

    private let columns = [
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2),
    ]

    var body: some View {
        ZStack {
            Color(hex: "#0d1117").ignoresSafeArea()

            VStack(spacing: 0) {
                searchBar
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 12)

                photoGrid
            }
        }
        .navigationTitle("Recents")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                // Real Photos access via PhotosPicker
                PhotosPicker(
                    selection: $selectedItem,
                    matching: .images,
                    photoLibrary: .shared()
                ) {
                    Image(systemName: "square.grid.2x2")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundColor(Color(hex: "#2a9d8f"))
                }
            }
        }
        // When user picks a real photo from system picker
        .onChange(of: selectedItem) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    appState.selectedImage = image
                    appState.resetForNewPhoto()
                    appState.detectFacesAndCreateRegions()
                    appState.navigationPath.append(AppRoute.edit)
                }
            }
        }
        .navigationDestination(isPresented: $navigateToEdit) {
            EditPhotoView().environmentObject(appState)
        }
    }

    // MARK: Search bar

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15))
                .foregroundColor(.white.opacity(0.4))

            TextField("", text: $searchText, prompt:
                Text("Search photos...")
                    .foregroundColor(.white.opacity(0.35))
            )
            .foregroundColor(.white)
            .font(.system(size: 15))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color(hex: "#1a2530"))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: Photo grid (placeholder colours — tapping opens edit)

    private var photoGrid: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 2) {
                ForEach(Array(placeholderColors.enumerated()), id: \.offset) { idx, color in
                    Button {
                        // Use a solid-colour UIImage as stand-in for a real photo
                        let image = solidColorImage(color: UIColor(color), size: CGSize(width: 400, height: 530))
                        appState.selectedImage = image
                        appState.resetForNewPhoto()
                        appState.detectFacesAndCreateRegions()
                        appState.navigationPath.append(AppRoute.edit)
                    } label: {
                        ZStack(alignment: .bottomLeading) {
                            color
                                .overlay(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.10), Color.clear],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                            Text("Photo \(idx + 1)")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.white.opacity(0.5))
                                .padding(6)
                        }
                        .aspectRatio(1, contentMode: .fit)
                        .clipped()
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
    }

    // MARK: Helper — solid colour UIImage

    private func solidColorImage(color: UIColor, size: CGSize) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            color.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            // Draw a subtle diagonal gradient to look more photo-like
            let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: [UIColor.white.withAlphaComponent(0.12).cgColor,
                         UIColor.clear.cgColor] as CFArray,
                locations: [0, 1]
            )!
            ctx.cgContext.drawLinearGradient(
                gradient,
                start: CGPoint(x: 0, y: 0),
                end: CGPoint(x: size.width, y: size.height),
                options: []
            )
        }
    }
}

#Preview {
    NavigationStack {
        PhotoPickerView()
            .environmentObject(AppState())
    }
}
