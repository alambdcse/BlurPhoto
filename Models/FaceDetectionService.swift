import UIKit
import Vision

// MARK: - Face Detection Service

enum FaceDetectionService {

    static func detectFaces(in image: UIImage) -> [BlurRegion] {
        guard let normalizedImage = normalizedImage(image),
              let cgImage = normalizedImage.cgImage else {
            return []
        }

        let request = VNDetectFaceRectanglesRequest()

        let handler = VNImageRequestHandler(
            cgImage: cgImage,
            orientation: .up,
            options: [:]
        )

        do {
            try handler.perform([request])
        } catch {
            print("Face detection failed:", error.localizedDescription)
            return []
        }

        guard let observations = request.results else {
            return []
        }

        return observations.map { observation in
            let rect = convertVisionRectToNormalizedUIKitRect(
                observation.boundingBox,
                padding: 0.08
            )

            return BlurRegion(
                normalizedRect: rect,
                blurType: .gaussian,
                shape: .circle,
                strength: 90
            )
        }
    }

    // MARK: - Convert Vision rect to app rect

    private static func convertVisionRectToNormalizedUIKitRect(
        _ visionRect: CGRect,
        padding: CGFloat
    ) -> CGRect {
        // Vision gives normalized rects like:
        // x: left
        // y: bottom
        // width: 0...1
        // height: 0...1
        //
        // UIKit/image drawing uses:
        // x: left
        // y: top
        //
        // So y must be flipped.

        let x = visionRect.minX
        let y = 1.0 - visionRect.maxY
        let width = visionRect.width
        let height = visionRect.height

        var rect = CGRect(
            x: x,
            y: y,
            width: width,
            height: height
        )

        // Add padding so the blur covers the full face, not only the tight face box.
        rect = rect.insetBy(dx: -padding, dy: -padding)

        // Clamp inside image bounds.
        let clampedX = max(0, rect.origin.x)
        let clampedY = max(0, rect.origin.y)
        let clampedWidth = min(rect.width, 1 - clampedX)
        let clampedHeight = min(rect.height, 1 - clampedY)

        return CGRect(
            x: clampedX,
            y: clampedY,
            width: max(0.08, clampedWidth),
            height: max(0.08, clampedHeight)
        )
    }

    // MARK: - Normalize image orientation

    private static func normalizedImage(_ image: UIImage) -> UIImage? {
        if image.imageOrientation == .up {
            return image
        }

        let rendererFormat = UIGraphicsImageRendererFormat()
        rendererFormat.scale = image.scale

        let renderer = UIGraphicsImageRenderer(
            size: image.size,
            format: rendererFormat
        )

        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }
}//
//  FaceDetectionService.swift
//  BlurPhoto
//
//  Created by Md Khorshed Alam on 4/16/26.
//

