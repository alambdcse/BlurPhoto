import SwiftUI
import PhotosUI
import Combine

// MARK: - AppState (shared environment object)

@MainActor
final class AppState: ObservableObject {

    // Selected photo from the picker
    @Published var selectedImage: UIImage?
    @Published var selectedPhotoItem: PhotosPickerItem?

    // Blur regions applied to the current photo
    @Published var blurRegions: [BlurRegion] = []

    // Currently selected region id
    @Published var selectedRegionID: UUID?

    // Navigation
    @Published var navigationPath = NavigationPath()

    // Undo / Redo history
    @Published private(set) var undoStack: [[BlurRegion]] = []
    @Published private(set) var redoStack: [[BlurRegion]] = []

    private let maxHistoryCount = 40

    // Computed: currently selected region
    var selectedRegion: BlurRegion? {
        guard let id = selectedRegionID else { return nil }
        return blurRegions.first { $0.id == id }
    }

    var canUndo: Bool {
        !undoStack.isEmpty
    }

    var canRedo: Bool {
        !redoStack.isEmpty
    }

    // MARK: - History

    private func saveHistorySnapshot() {
        undoStack.append(blurRegions)

        if undoStack.count > maxHistoryCount {
            undoStack.removeFirst()
        }

        redoStack.removeAll()
    }

    func undo() {
        guard let previous = undoStack.popLast() else {
            return
        }

        redoStack.append(blurRegions)
        blurRegions = previous

        if let selectedRegionID,
           !blurRegions.contains(where: { $0.id == selectedRegionID }) {
            self.selectedRegionID = blurRegions.first?.id
        }
    }

    func redo() {
        guard let next = redoStack.popLast() else {
            return
        }

        undoStack.append(blurRegions)
        blurRegions = next

        if let selectedRegionID,
           !blurRegions.contains(where: { $0.id == selectedRegionID }) {
            self.selectedRegionID = blurRegions.first?.id
        }
    }

    // MARK: - Actions

    func addRegion(
        blurType: BlurType = .gaussian,
        shape: BlurShape = .rectangle,
        strength: Double = 70
    ) {
        saveHistorySnapshot()

        let offsetX = Double.random(in: 0.05...0.25)
        let offsetY = Double.random(in: 0.05...0.30)

        let region = BlurRegion(
            normalizedRect: CGRect(
                x: offsetX,
                y: offsetY,
                width: 0.45,
                height: 0.30
            ),
            blurType: blurType,
            shape: shape,
            strength: strength
        )

        blurRegions.append(region)
        selectedRegionID = region.id
    }

    func addFaceRegion(_ region: BlurRegion) {
        saveHistorySnapshot()

        blurRegions.append(region)
        selectedRegionID = region.id
    }

    func removeRegion(_ id: UUID) {
        saveHistorySnapshot()

        blurRegions.removeAll { $0.id == id }

        if selectedRegionID == id {
            selectedRegionID = blurRegions.first?.id
        }
    }

    func updateRegion(
        _ id: UUID,
        blurType: BlurType,
        shape: BlurShape,
        strength: Double
    ) {
        guard let idx = blurRegions.firstIndex(where: { $0.id == id }) else {
            return
        }

        saveHistorySnapshot()

        blurRegions[idx].blurType = blurType
        blurRegions[idx].shape = shape
        blurRegions[idx].strength = strength
    }

    func updateRegionRect(_ id: UUID, normalizedRect: CGRect) {
        guard let idx = blurRegions.firstIndex(where: { $0.id == id }) else {
            return
        }

        saveHistorySnapshot()

        blurRegions[idx].normalizedRect = normalizedRect
    }

    func detectFacesAndCreateRegions() {
        guard let selectedImage else {
            return
        }

        let detectedRegions = FaceDetectionService.detectFaces(in: selectedImage)

        saveHistorySnapshot()

        if detectedRegions.isEmpty {
            if blurRegions.isEmpty {
                let region = BlurRegion(
                    normalizedRect: CGRect(
                        x: 0.15,
                        y: 0.20,
                        width: 0.45,
                        height: 0.30
                    ),
                    blurType: .gaussian,
                    shape: .rectangle,
                    strength: 70
                )

                blurRegions = [region]
                selectedRegionID = region.id
            }

            return
        }

        blurRegions = detectedRegions
        selectedRegionID = detectedRegions.first?.id
    }

    func resetForNewPhoto() {
        blurRegions = []
        selectedRegionID = nil
        undoStack = []
        redoStack = []
    }

    func clearAllRegions() {
        saveHistorySnapshot()

        blurRegions = []
        selectedRegionID = nil
    }
    func duplicateSelectedRegion() {
        guard let selectedRegion else {
            return
        }

        saveHistorySnapshot()

        let newX = min(
            selectedRegion.normalizedRect.minX + 0.05,
            1 - selectedRegion.normalizedRect.width
        )

        let newY = min(
            selectedRegion.normalizedRect.minY + 0.05,
            1 - selectedRegion.normalizedRect.height
        )

        let duplicated = BlurRegion(
            normalizedRect: CGRect(
                x: max(0, newX),
                y: max(0, newY),
                width: selectedRegion.normalizedRect.width,
                height: selectedRegion.normalizedRect.height
            ),
            blurType: selectedRegion.blurType,
            shape: selectedRegion.shape,
            strength: selectedRegion.strength
        )

        blurRegions.append(duplicated)
        selectedRegionID = duplicated.id
    }
    func detectTextAndCreateRegions() {
        guard let selectedImage else {
            return
        }

        let detectedRegions = TextDetectionService.detectTextRegions(in: selectedImage)

        guard !detectedRegions.isEmpty else {
            return
        }

        saveHistorySnapshot()

        blurRegions.append(contentsOf: detectedRegions)
        selectedRegionID = detectedRegions.first?.id
    }
}
