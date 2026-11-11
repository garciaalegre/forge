import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Reduce una imagen para enviarla a un analizador: lado mayor como máximo `maxDimension` y JPEG.
nonisolated enum ImagePreprocessor {
    static func jpegForAnalysis(
        from data: Data,
        maxDimension: Int = 1568,
        compressionQuality: Double = 0.8
    ) throws -> Data {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            throw FoodAnalysisError.invalidImage
        }

        let image: CGImage
        if let size = pixelSize(of: source), max(size.width, size.height) > maxDimension {
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: maxDimension,
            ]
            guard let scaled = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
                throw FoodAnalysisError.invalidImage
            }
            image = scaled
        } else {
            // Ya cabe en el límite: no se amplía ni se reescala, solo se recomprime (con orientación aplicada).
            let options: [CFString: Any] = [kCGImageSourceCreateThumbnailWithTransform: true]
            guard let original = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
                ?? CGImageSourceCreateImageAtIndex(source, 0, nil)
            else {
                throw FoodAnalysisError.invalidImage
            }
            image = original
        }

        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            output, UTType.jpeg.identifier as CFString, 1, nil
        ) else {
            throw FoodAnalysisError.invalidImage
        }
        let properties: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: compressionQuality]
        CGImageDestinationAddImage(destination, image, properties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else {
            throw FoodAnalysisError.invalidImage
        }
        return output as Data
    }

    private static func pixelSize(of source: CGImageSource) -> (width: Int, height: Int)? {
        guard let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int
        else {
            return nil
        }
        return (width, height)
    }
}
