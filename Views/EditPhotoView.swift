import SwiftUI

// MARK: - Screen 3: Edit Photo (with blur region overlays)

struct EditPhotoView: View {

    @EnvironmentObject private var appState: AppState
    @State private var showSettings = false
    @State private var toolMode: ToolMode = .area

    var body: some View {
        ZStack {
            Color(hex: "#0d1117").ignoresSafeArea()

            VStack(spacing: 0) {
                photoCanvas
                    .padding(.horizontal, 16)
                    .padding(.top, 8)

                Spacer(minLength: 12)

                toolbar
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)
            }
        }
        .navigationTitle("Edit Photo")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    appState.navigationPath.append(AppRoute.export)
                } label: {
                    Image(systemName: "checkmark")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 34, height: 34)
                        .background(Color(hex: "#2a9d8f"))
                        .clipShape(Circle())
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            BlurSettingsSheet(isPresented: $showSettings)
                .environmentObject(appState)
                .presentationDetents([.height(460)])
                .presentationDragIndicator(.visible)
                .presentationBackground(Color(hex: "#1c2333"))
        }
    }

    // MARK: - Photo canvas

    private var photoCanvas: some View {
        GeometryReader { geo in
            ZStack {
                Color(hex: "#05080d")

                if let image = appState.selectedImage {
                    let imageRect = aspectFitRect(
                        imageSize: image.size,
                        containerSize: geo.size
                    )

                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(width: imageRect.width, height: imageRect.height)
                        .position(x: imageRect.midX, y: imageRect.midY)

                    ZStack {
                        ForEach(appState.blurRegions) { region in
                            BlurRegionView(
                                region: region,
                                containerSize: imageRect.size,
                                isSelected: appState.selectedRegionID == region.id,
                                onTap: {
                                    appState.selectedRegionID = region.id
                                    showSettings = true
                                },
                                onDelete: {
                                    appState.removeRegion(region.id)
                                },
                                onRectChange: { newRect in
                                    appState.updateRegionRect(region.id, normalizedRect: newRect)
                                }
                            )
                        }
                    }
                    .frame(width: imageRect.width, height: imageRect.height)
                    .position(x: imageRect.midX, y: imageRect.midY)

                } else {
                    Color(hex: "#4a6741")
                        .overlay(
                            LinearGradient(
                                colors: [Color.white.opacity(0.10), Color.clear],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
            }
        }
        .aspectRatio(3.0 / 4.0, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func aspectFitRect(imageSize: CGSize, containerSize: CGSize) -> CGRect {
        guard imageSize.width > 0,
              imageSize.height > 0,
              containerSize.width > 0,
              containerSize.height > 0 else {
            return CGRect(origin: .zero, size: containerSize)
        }

        let imageAspect = imageSize.width / imageSize.height
        let containerAspect = containerSize.width / containerSize.height

        let fittedSize: CGSize

        if imageAspect > containerAspect {
            let width = containerSize.width
            let height = width / imageAspect
            fittedSize = CGSize(width: width, height: height)
        } else {
            let height = containerSize.height
            let width = height * imageAspect
            fittedSize = CGSize(width: width, height: height)
        }

        let origin = CGPoint(
            x: (containerSize.width - fittedSize.width) / 2,
            y: (containerSize.height - fittedSize.height) / 2
        )

        return CGRect(origin: origin, size: fittedSize)
    }

    // MARK: - Toolbar

    private var toolbar: some View {
        VStack(spacing: 16) {
            HStack(alignment: .center) {
                HStack(spacing: 4) {
                    ForEach(ToolMode.allCases) { mode in
                        Button {
                            toolMode = mode

                            switch mode {
                            case .face:
                                appState.detectFacesAndCreateRegions()

                            case .text:
                                appState.detectTextAndCreateRegions()

                            case .area:
                                break
                            }
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: mode.systemImage)
                                    .font(.system(size: 17))

                                Text(mode.rawValue)
                                    .font(.system(size: 10, weight: .medium))
                            }
                            .foregroundColor(toolMode == mode ? Color(hex: "#2a9d8f") : .white.opacity(0.4))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(toolMode == mode ? Color(hex: "#1c3a3f") : Color.clear)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Spacer()

                HStack(spacing: 8) {
                    Button {
                        appState.undo()
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(appState.canUndo ? Color(hex: "#2a9d8f") : .white.opacity(0.25))
                            .frame(width: 38, height: 42)
                            .background(Color(hex: "#1a2530"))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(!appState.canUndo)

                    Button {
                        appState.redo()
                    } label: {
                        Image(systemName: "arrow.uturn.forward")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(appState.canRedo ? Color(hex: "#2a9d8f") : .white.opacity(0.25))
                            .frame(width: 38, height: 42)
                            .background(Color(hex: "#1a2530"))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(!appState.canRedo)

                    Button {
                        if appState.selectedRegionID == nil {
                            appState.selectedRegionID = appState.blurRegions.first?.id
                        }

                        if appState.selectedRegionID != nil {
                            showSettings = true
                        }
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 17))
                            .foregroundColor(appState.blurRegions.isEmpty ? .white.opacity(0.25) : Color(hex: "#2a9d8f"))
                            .frame(width: 42, height: 42)
                            .background(Color(hex: "#1a2530"))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(appState.blurRegions.isEmpty)

                    Button {
                        appState.addRegion()
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 42, height: 42)
                            .background(Color(hex: "#2a9d8f"))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
            }

            if let region = appState.selectedRegion {
                VStack(spacing: 12) {
                    VStack(spacing: 6) {
                        HStack {
                            Text("Blur Strength")
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.5))

                            Spacer()

                            Text("\(Int(region.strength))%")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(Color(hex: "#2a9d8f"))
                        }

                        StrengthBar(value: region.strength / 100.0)
                    }

                    HStack(spacing: 8) {
                        Button {
                            appState.duplicateSelectedRegion()
                        } label: {
                            Label("Duplicate", systemImage: "plus.square.on.square")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(Color(hex: "#2a9d8f"))
                                .frame(maxWidth: .infinity)
                                .frame(height: 36)
                                .background(Color(hex: "#1a2530"))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.plain)

                        Button {
                            appState.selectedRegionID = nil
                        } label: {
                            Label("Deselect", systemImage: "cursorarrow.slash")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.white.opacity(0.65))
                                .frame(maxWidth: .infinity)
                                .frame(height: 36)
                                .background(Color(hex: "#1a2530"))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.plain)

                        Button {
                            appState.clearAllRegions()
                        } label: {
                            Label("Clear", systemImage: "trash")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.red.opacity(0.9))
                                .frame(maxWidth: .infinity)
                                .frame(height: 36)
                                .background(Color.red.opacity(0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(16)
        .background(Color(hex: "#121920"))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

// MARK: - Strength bar

struct StrengthBar: View {
    let value: Double

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color(hex: "#1a2530"))
                    .frame(height: 6)

                Capsule()
                    .fill(Color(hex: "#2a9d8f"))
                    .frame(width: geo.size.width * value, height: 6)
            }
        }
        .frame(height: 6)
    }
}

// MARK: - Blur Region overlay view

struct BlurRegionView: View {

    let region: BlurRegion
    let containerSize: CGSize
    let isSelected: Bool
    let onTap: () -> Void
    let onDelete: () -> Void
    let onRectChange: (CGRect) -> Void

    @State private var dragOffset: CGSize = .zero
    @State private var resizeOffset: CGSize = .zero

    private let minNormalizedWidth: CGFloat = 0.08
    private let minNormalizedHeight: CGFloat = 0.08

    private var displayRect: CGRect {
        let baseX = region.normalizedRect.minX * containerSize.width
        let baseY = region.normalizedRect.minY * containerSize.height

        let movedX = baseX + dragOffset.width
        let movedY = baseY + dragOffset.height

        let resizedWidth = max(
            minNormalizedWidth * containerSize.width,
            region.normalizedRect.width * containerSize.width + resizeOffset.width
        )

        let resizedHeight = max(
            minNormalizedHeight * containerSize.height,
            region.normalizedRect.height * containerSize.height + resizeOffset.height
        )

        return CGRect(
            x: movedX,
            y: movedY,
            width: resizedWidth,
            height: resizedHeight
        )
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            blurOverlay
                .frame(width: displayRect.width, height: displayRect.height)
                .overlay(selectionBorder)
                .position(x: displayRect.midX, y: displayRect.midY)
                .contentShape(Rectangle())
                .onTapGesture {
                    onTap()
                }
                .gesture(moveGesture)

            if isSelected {
                Button(action: onDelete) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 22, height: 22)
                        .background(Color.red)
                        .clipShape(Circle())
                }
                .position(x: displayRect.maxX, y: displayRect.minY)
            }

            if isSelected {
                Circle()
                    .strokeBorder(Color(hex: "#2a9d8f"), lineWidth: 2)
                    .background(Circle().fill(Color(hex: "#0d1117")))
                    .frame(width: 24, height: 24)
                    .position(x: displayRect.maxX, y: displayRect.maxY)
                    .gesture(resizeGesture)
            }
        }
    }

    private var moveGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                dragOffset = value.translation
            }
            .onEnded { value in
                let newX = region.normalizedRect.minX + value.translation.width / containerSize.width
                let newY = region.normalizedRect.minY + value.translation.height / containerSize.height

                let clampedX = max(0, min(newX, 1 - region.normalizedRect.width))
                let clampedY = max(0, min(newY, 1 - region.normalizedRect.height))

                let newRect = CGRect(
                    x: clampedX,
                    y: clampedY,
                    width: region.normalizedRect.width,
                    height: region.normalizedRect.height
                )

                onRectChange(newRect)
                dragOffset = .zero
            }
    }

    private var resizeGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                resizeOffset = value.translation
            }
            .onEnded { value in
                let widthChange = value.translation.width / containerSize.width
                let heightChange = value.translation.height / containerSize.height

                let proposedWidth = region.normalizedRect.width + widthChange
                let proposedHeight = region.normalizedRect.height + heightChange

                let maxWidth = 1 - region.normalizedRect.minX
                let maxHeight = 1 - region.normalizedRect.minY

                let clampedWidth = max(minNormalizedWidth, min(proposedWidth, maxWidth))
                let clampedHeight = max(minNormalizedHeight, min(proposedHeight, maxHeight))

                let newRect = CGRect(
                    x: region.normalizedRect.minX,
                    y: region.normalizedRect.minY,
                    width: clampedWidth,
                    height: clampedHeight
                )

                onRectChange(newRect)
                resizeOffset = .zero
            }
    }

    @ViewBuilder
    private var blurOverlay: some View {
        let opacity = max(0.18, min(region.strength / 100.0, 1.0))

        if region.shape == .circle {
            switch region.blurType {
            case .gaussian:
                Ellipse()
                    .fill(.ultraThinMaterial)
                    .environment(\.colorScheme, .dark)
                    .opacity(opacity)

            case .pixelate:
                Ellipse()
                    .fill(Color.black.opacity(0.28 + opacity * 0.35))
                    .overlay(
                        PixelGrid()
                            .stroke(Color.white.opacity(0.25), lineWidth: 1)
                            .clipShape(Ellipse())
                    )

            case .frosted:
                Ellipse()
                    .fill(.ultraThinMaterial)
                    .environment(\.colorScheme, .dark)
                    .overlay(
                        Color.white.opacity(0.12 + opacity * 0.18)
                            .clipShape(Ellipse())
                    )
            }
        } else {
            switch region.blurType {
            case .gaussian:
                RoundedRectangle(cornerRadius: 8)
                    .fill(.ultraThinMaterial)
                    .environment(\.colorScheme, .dark)
                    .opacity(opacity)

            case .pixelate:
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.black.opacity(0.28 + opacity * 0.35))
                    .overlay(
                        PixelGrid()
                            .stroke(Color.white.opacity(0.25), lineWidth: 1)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    )

            case .frosted:
                RoundedRectangle(cornerRadius: 8)
                    .fill(.ultraThinMaterial)
                    .environment(\.colorScheme, .dark)
                    .overlay(
                        Color.white.opacity(0.12 + opacity * 0.18)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    )
            }
        }
    }

    @ViewBuilder
    private var selectionBorder: some View {
        if isSelected {
            if region.shape == .circle {
                Ellipse()
                    .strokeBorder(Color(hex: "#2a9d8f"), lineWidth: 2)
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(Color(hex: "#2a9d8f"), lineWidth: 2)
            }
        } else {
            if region.shape == .circle {
                Ellipse()
                    .strokeBorder(
                        Color(hex: "#2a9d8f").opacity(0.5),
                        style: StrokeStyle(lineWidth: 1.5, dash: [5])
                    )
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(
                        Color(hex: "#2a9d8f").opacity(0.5),
                        style: StrokeStyle(lineWidth: 1.5, dash: [5])
                    )
            }
        }
    }
}

// MARK: - Pixel preview grid

struct PixelGrid: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let step: CGFloat = 12

        var x = rect.minX
        while x <= rect.maxX {
            path.move(to: CGPoint(x: x, y: rect.minY))
            path.addLine(to: CGPoint(x: x, y: rect.maxY))
            x += step
        }

        var y = rect.minY
        while y <= rect.maxY {
            path.move(to: CGPoint(x: rect.minX, y: y))
            path.addLine(to: CGPoint(x: rect.maxX, y: y))
            y += step
        }

        return path
    }
}

#Preview {
    NavigationStack {
        EditPhotoView()
            .environmentObject({
                let s = AppState()
                s.selectedImage = nil
                s.addRegion()
                return s
            }())
    }
}
