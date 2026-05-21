import UIKit
import Vision

// MARK: - Text Detection Service

enum TextDetectionService {

    static func detectTextRegions(in image: UIImage) -> [BlurRegion] {
        guard let normalizedImage = normalizedImage(image),
              let cgImage = normalizedImage.cgImage else {
            return []
        }

        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true

        let handler = VNImageRequestHandler(
            cgImage: cgImage,
            orientation: .up,
            options: [:]
        )

        do {
            try handler.perform([request])
        } catch {
            print("Text detection failed:", error.localizedDescription)
            return []
        }

        guard let observations = request.results else {
            return []
        }

        return observations.compactMap { observation in
            let rect = convertVisionRectToNormalizedUIKitRect(
                observation.boundingBox,
                paddingX: 0.015,
                paddingY: 0.01
            )

            guard rect.width > 0.02, rect.height > 0.01 else {
                return nil
            }

            return BlurRegion(
                normalizedRect: rect,
                blurType: .pixelate,
                shape: .rectangle,
                strength: 95
            )
        }
    }

    private static func convertVisionRectToNormalizedUIKitRect(
        _ visionRect: CGRect,
        paddingX: CGFloat,
        paddingY: CGFloat
    ) -> CGRect {
        // Vision coordinates:
        // x = left
        // y = bottom
        //
        // UIKit/image coordinates:
        // x = left
        // y = top
        //
        // So we flip y.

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

        rect = rect.insetBy(dx: -paddingX, dy: -paddingY)

        let clampedX = max(0, rect.origin.x)
        let clampedY = max(0, rect.origin.y)
        let clampedWidth = min(rect.width, 1 - clampedX)
        let clampedHeight = min(rect.height, 1 - clampedY)

        return CGRect(
            x: clampedX,
            y: clampedY,
            width: max(0.02, clampedWidth),
            height: max(0.015, clampedHeight)
        )
    }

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
//  TextDetectionService.swift
//  BlurPhoto
//
//  Created by Md Khorshed Alam on 4/16/26.
//

