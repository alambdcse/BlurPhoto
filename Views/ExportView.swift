import SwiftUI
import Combine
import Photos
import CoreImage
import CoreImage.CIFilterBuiltins

// MARK: - Screen 5: Export / Save

enum ExportFormat: String, CaseIterable, Identifiable {
    case jpeg = "JPEG"
    case png  = "PNG"
    case webp = "WebP"

    var id: String { rawValue }

    func estimatedSize(quality: Double) -> String {
        let q = quality / 100.0

        switch self {
        case .jpeg:
            return String(format: "%.1f MB", 0.4 + q * 2.5)
        case .png:
            return String(format: "%.1f MB", 1.1 + q * 2.7)
        case .webp:
            return String(format: "%.1f MB", 0.3 + q * 1.8)
        }
    }

    var fileExtension: String {
        switch self {
        case .jpeg:
            return "jpg"
        case .png:
            return "png"
        case .webp:
            return "jpg" // WebP is not natively exported here yet
        }
    }
}

struct ExportView: View {

    @EnvironmentObject private var appState: AppState

    @State private var format: ExportFormat = .jpeg
    @State private var quality: Double = 90
    @State private var saveState: SaveState = .idle
    @State private var showShareSheet = false
    @State private var renderedImage: UIImage?
    @State private var shareURL: URL?
    @State private var errorMessage: String?

    @StateObject private var saveHelper = PhotoSaveHelper()

    enum SaveState {
        case idle
        case saving
        case saved
        case error
    }

    var body: some View {
        ZStack {
            Color(hex: "#0d1117").ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    photoPreview
                        .padding(.top, 8)

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.red.opacity(0.95))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(Color.red.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    formatSection
                    qualitySection
                    actionButtons
                        .padding(.bottom, 32)
                }
                .padding(.horizontal, 16)
            }
            .scrollIndicators(.hidden)
        }
        .navigationTitle("Export")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .sheet(isPresented: $showShareSheet) {
            if let shareURL {
                ShareSheet(items: [shareURL])
            } else if let renderedImage {
                ShareSheet(items: [renderedImage])
            }
        }
        .onAppear {
            renderedImage = renderPhoto()
        }
        .onChange(of: format) { _, _ in
            renderedImage = renderPhoto()
        }
        .onChange(of: quality) { _, _ in
            renderedImage = renderPhoto()
        }
        .onReceive(saveHelper.$lastSaveResult) { result in
            guard let result else { return }

            switch result {
            case .success:
                saveState = .saved
                errorMessage = nil

                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                    saveState = .idle
                }

            case .failure(let error):
                saveState = .error
                errorMessage = error.localizedDescription
            }
        }
    }

    // MARK: - Photo preview

    private var photoPreview: some View {
        ZStack {
            if let image = renderedImage ?? appState.selectedImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: 280)
                    .clipped()
            } else {
                Color(hex: "#4a6741")
                    .frame(maxWidth: .infinity)
                    .frame(height: 280)
            }

            VStack {
                HStack {
                    Spacer()

                    Text(format.rawValue)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color(hex: "#2a9d8f").opacity(0.9))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .padding(12)
                }

                Spacer()
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    // MARK: - Format selector

    private var formatSection: some View {
        cardSection(title: "Format") {
            HStack(spacing: 8) {
                ForEach(ExportFormat.allCases) { f in
                    Button {
                        format = f
                    } label: {
                        Text(f.rawValue)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(format == f ? .white : .white.opacity(0.45))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(format == f ? Color(hex: "#2a9d8f") : Color(hex: "#0d1117"))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }

            if format == .webp {
                Text("WebP is not exported natively yet. For now, it will be shared as JPEG.")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.45))
                    .padding(.top, 6)
            }
        }
    }

    // MARK: - Quality slider

    private var qualitySection: some View {
        cardSection(title: "Quality", trailing: "\(Int(quality))%") {
            VStack(spacing: 8) {
                Slider(value: $quality, in: 10...100, step: 5)
                    .tint(Color(hex: "#2a9d8f"))

                HStack {
                    Text("Low")
                    Spacer()
                    Text("Max")
                }
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.3))

                HStack {
                    Text("Estimated size")
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.4))

                    Spacer()

                    Text(format.estimatedSize(quality: quality))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Color(hex: "#0d1117"))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.top, 4)
            }
        }
    }

    // MARK: - Action buttons

    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                saveToPhotos()
            } label: {
                HStack(spacing: 10) {
                    if saveState == .saving {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(0.9)
                    } else if saveState == .saved {
                        Image(systemName: "checkmark")
                            .font(.system(size: 17, weight: .semibold))
                    } else {
                        Image(systemName: "arrow.down.to.line")
                            .font(.system(size: 17, weight: .medium))
                    }

                    Text(saveButtonTitle)
                        .font(.system(size: 17, weight: .semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(saveState == .saved ? Color(hex: "#1c7a6e") : Color(hex: "#2a9d8f"))
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .animation(.easeInOut(duration: 0.2), value: saveState)
            }
            .disabled(saveState == .saving)

            Button {
                shareRenderedImage()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 17, weight: .medium))

                    Text("Share")
                        .font(.system(size: 17, weight: .semibold))
                }
                .foregroundColor(Color(hex: "#2a9d8f"))
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(Color.clear)
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .strokeBorder(Color(hex: "#2a9d8f"), lineWidth: 1.5)
                )
            }
        }
    }

    private var saveButtonTitle: String {
        switch saveState {
        case .idle:
            return "Save to Camera Roll"
        case .saving:
            return "Saving..."
        case .saved:
            return "Saved!"
        case .error:
            return "Save Failed"
        }
    }

    // MARK: - Card section helper

    @ViewBuilder
    private func cardSection<Content: View>(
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
        .padding(16)
        .background(Color(hex: "#121920"))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    // MARK: - Render edited photo

    private func renderPhoto() -> UIImage? {
        guard let baseImage = appState.selectedImage?.normalizedImage(),
              let baseCGImage = baseImage.cgImage else {
            return nil
        }

        let imageSize = baseImage.size
        let scale = baseImage.scale

        let rendererFormat = UIGraphicsImageRendererFormat()
        rendererFormat.scale = scale

        let renderer = UIGraphicsImageRenderer(size: imageSize, format: rendererFormat)

        let finalImage = renderer.image { ctx in
            baseImage.draw(in: CGRect(origin: .zero, size: imageSize))

            for region in appState.blurRegions {
                let rect = CGRect(
                    x: region.normalizedRect.minX * imageSize.width,
                    y: region.normalizedRect.minY * imageSize.height,
                    width: region.normalizedRect.width * imageSize.width,
                    height: region.normalizedRect.height * imageSize.height
                )

                guard rect.width > 2, rect.height > 2 else {
                    continue
                }

                ctx.cgContext.saveGState()

                let clipPath: UIBezierPath

                if region.shape == .circle {
                    clipPath = UIBezierPath(ovalIn: rect)
                } else {
                    clipPath = UIBezierPath(roundedRect: rect, cornerRadius: 12)
                }

                clipPath.addClip()

                if let processedRegion = processedImage(
                    baseCGImage: baseCGImage,
                    rect: rect,
                    region: region,
                    scale: scale
                ) {
                    processedRegion.draw(in: rect)
                } else {
                    UIColor.white.withAlphaComponent(0.22).setFill()
                    UIRectFill(rect)
                }

                if region.blurType == .frosted {
                    UIColor.white.withAlphaComponent(0.28).setFill()
                    UIRectFill(rect)
                }

                ctx.cgContext.restoreGState()
            }
        }

        return finalImage
    }

    private func processedImage(
        baseCGImage: CGImage,
        rect: CGRect,
        region: BlurRegion,
        scale: CGFloat
    ) -> UIImage? {
        let imageWidth = CGFloat(baseCGImage.width)
        let imageHeight = CGFloat(baseCGImage.height)

        let pixelRect = CGRect(
            x: rect.origin.x * scale,
            y: rect.origin.y * scale,
            width: rect.width * scale,
            height: rect.height * scale
        ).integral

        // Add padding around the crop so Gaussian blur has nearby pixels to mix.
        // Without padding, blur can look weak or clipped at the edge.
        let padding = max(40, CGFloat(strongBlurRadius(for: region)) * 2)

        let paddedPixelRect = pixelRect
            .insetBy(dx: -padding, dy: -padding)
            .intersection(CGRect(x: 0, y: 0, width: imageWidth, height: imageHeight))
            .integral

        guard let croppedCGImage = baseCGImage.cropping(to: paddedPixelRect) else {
            return nil
        }

        let inputCIImage = CIImage(cgImage: croppedCGImage)
        let context = CIContext(options: nil)

        let outputCIImage: CIImage?

        switch region.blurType {
        case .gaussian, .frosted:
            let clamped = inputCIImage.clampedToExtent()
            let filter = CIFilter.gaussianBlur()
            filter.inputImage = clamped
            filter.radius = Float(strongBlurRadius(for: region))
            outputCIImage = filter.outputImage?.cropped(to: inputCIImage.extent)

        case .pixelate:
            let filter = CIFilter.pixellate()
            filter.inputImage = inputCIImage
            filter.scale = Float(strongPixelScale(for: region))
            outputCIImage = filter.outputImage?.cropped(to: inputCIImage.extent)
        }

        guard let outputCIImage,
              let outputCGImage = context.createCGImage(outputCIImage, from: outputCIImage.extent) else {
            return nil
        }

        let processedPaddedImage = UIImage(
            cgImage: outputCGImage,
            scale: scale,
            orientation: .up
        )

        // Now crop back from padded processed image to the exact requested region.
        let cropOriginInPadded = CGPoint(
            x: pixelRect.origin.x - paddedPixelRect.origin.x,
            y: pixelRect.origin.y - paddedPixelRect.origin.y
        )

        let finalCropRect = CGRect(
            x: cropOriginInPadded.x,
            y: cropOriginInPadded.y,
            width: pixelRect.width,
            height: pixelRect.height
        ).integral

        guard let finalCGImage = processedPaddedImage.cgImage?.cropping(to: finalCropRect) else {
            return processedPaddedImage
        }

        return UIImage(cgImage: finalCGImage, scale: scale, orientation: .up)
    }

    // MARK: - Stronger blur mapping

    private func strongBlurRadius(for region: BlurRegion) -> CGFloat {
        // Old mapping was roughly 0...40.
        // This makes blur visibly stronger:
        // strength 10  -> around 18
        // strength 50  -> around 70
        // strength 100 -> around 135
        let normalized = max(0.1, min(region.strength / 100.0, 1.0))
        return CGFloat(8 + normalized * 127)
    }

    private func strongPixelScale(for region: BlurRegion) -> CGFloat {
        // Bigger values = bigger mosaic blocks.
        // strength 10  -> around 10
        // strength 50  -> around 34
        // strength 100 -> around 64
        let normalized = max(0.1, min(region.strength / 100.0, 1.0))
        return CGFloat(4 + normalized * 60)
    }

    // MARK: - Save to Photos

    private func saveToPhotos() {
        saveState = .saving
        errorMessage = nil

        guard let image = renderPhoto() else {
            saveState = .error
            errorMessage = "Could not render the edited image."
            return
        }

        renderedImage = image

        // This uses UIImageWriteToSavedPhotosAlbum because it gives a simple
        // completion callback and works well for saving UIImage output.
        saveHelper.save(image)
    }

    // MARK: - Share

    private func shareRenderedImage() {
        errorMessage = nil

        guard let image = renderPhoto() else {
            errorMessage = "Could not render the edited image."
            return
        }

        renderedImage = image

        if let url = writeImageToTemporaryFile(image) {
            shareURL = url
        } else {
            shareURL = nil
        }

        showShareSheet = true
    }

    private func writeImageToTemporaryFile(_ image: UIImage) -> URL? {
        let qualityValue = CGFloat(quality / 100.0)
        let fileName = "BlurPhoto-\(UUID().uuidString).\(format.fileExtension)"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)

        let data: Data?

        switch format {
        case .jpeg, .webp:
            data = image.jpegData(compressionQuality: qualityValue)
        case .png:
            data = image.pngData()
        }

        guard let data else {
            return nil
        }

        do {
            try data.write(to: url)
            return url
        } catch {
            return nil
        }
    }
}

// MARK: - Save helper

final class PhotoSaveHelper: NSObject, ObservableObject {

    enum SaveResult {
        case success
        case failure(Error)
    }

    @Published var lastSaveResult: SaveResult?

    func save(_ image: UIImage) {
        UIImageWriteToSavedPhotosAlbum(
            image,
            self,
            #selector(saveCompleted(_:didFinishSavingWithError:contextInfo:)),
            nil
        )
    }

    @objc private func saveCompleted(
        _ image: UIImage,
        didFinishSavingWithError error: Error?,
        contextInfo: UnsafeRawPointer
    ) {
        DispatchQueue.main.async {
            if let error {
                self.lastSaveResult = .failure(error)
            } else {
                self.lastSaveResult = .success
            }
        }
    }
}

// MARK: - UIActivityViewController wrapper

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(
            activityItems: items,
            applicationActivities: nil
        )
    }

    func updateUIViewController(
        _ uiViewController: UIActivityViewController,
        context: Context
    ) {}
}

// MARK: - UIImage orientation helper

extension UIImage {
    func normalizedImage() -> UIImage {
        if imageOrientation == .up {
            return self
        }

        let rendererFormat = UIGraphicsImageRendererFormat()
        rendererFormat.scale = scale

        let renderer = UIGraphicsImageRenderer(size: size, format: rendererFormat)

        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: size))
        }
    }
}

#Preview {
    NavigationStack {
        ExportView()
            .environmentObject({
                let s = AppState()
                s.selectedImage = UIImage(systemName: "photo")
                s.addRegion()
                return s
            }())
    }
}
