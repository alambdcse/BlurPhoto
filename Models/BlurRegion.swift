import SwiftUI

// MARK: - Blur Type

enum BlurType: String, CaseIterable, Identifiable {
    case gaussian = "Gaussian"
    case pixelate = "Pixelate"
    case frosted  = "Frosted"

    var id: String { rawValue }

    /// Core Image filter name used when rendering
    var ciFilterName: String {
        switch self {
        case .gaussian: return "CIGaussianBlur"
        case .pixelate: return "CIPixellate"
        case .frosted:  return "CIGaussianBlur" // combined with brightness
        }
    }
}

// MARK: - Shape Type

enum BlurShape: String, CaseIterable, Identifiable {
    case rectangle = "Rect"
    case circle    = "Circle"
    case freeform  = "Free"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .rectangle: return "rectangle"
        case .circle:    return "circle"
        case .freeform:  return "scribble"
        }
    }
}

// MARK: - Tool Mode

enum ToolMode: String, CaseIterable, Identifiable {
    case face = "Face"
    case text = "Text"
    case area = "Area"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .face:
            return "person.crop.circle"
        case .text:
            return "text.viewfinder"
        case .area:
            return "rectangle.dashed"
        }
    }
}

// MARK: - Blur Region

struct BlurRegion: Identifiable {
    let id: UUID
    /// normalised rect (0–1) relative to the photo frame
    var normalizedRect: CGRect
    var blurType: BlurType
    var shape: BlurShape
    /// 0–100
    var strength: Double

    init(
        id: UUID = UUID(),
        normalizedRect: CGRect = CGRect(x: 0.2, y: 0.25, width: 0.55, height: 0.35),
        blurType: BlurType = .gaussian,
        shape: BlurShape = .rectangle,
        strength: Double = 70
    ) {
        self.id = id
        self.normalizedRect = normalizedRect
        self.blurType = blurType
        self.shape = shape
        self.strength = strength
    }

    /// Blur radius in points (maps 0–100 → 0–40 pts)
    var blurRadius: Double { strength / 100.0 * 40.0 }

    /// Scale for CIPixellate (maps 0–100 → 2–30)
    var pixelScale: Double { 2 + (strength / 100.0) * 28.0 }
}
