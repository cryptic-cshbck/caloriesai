import UIKit

/// Подготовка фото к отправке в Vision API:
/// уменьшение до максимальной стороны 1024 px и сжатие в JPEG с качеством 0.7.
enum ImageCompressor {
    static let maxSide: CGFloat = 1024
    static let jpegQuality: CGFloat = 0.7

    static func compress(
        _ image: UIImage,
        maxSide: CGFloat = ImageCompressor.maxSide,
        quality: CGFloat = ImageCompressor.jpegQuality
    ) -> Data? {
        let size = image.size
        let largestSide = max(size.width, size.height)
        guard largestSide > 0 else { return nil }

        let scale = largestSide > maxSide ? maxSide / largestSide : 1
        let targetSize = CGSize(
            width: max(1, (size.width * scale).rounded()),
            height: max(1, (size.height * scale).rounded())
        )

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true

        let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
        let resized = renderer.image { context in
            // JPEG не поддерживает прозрачность — подкладываем белый фон.
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: targetSize))
            // draw(in:) автоматически учитывает ориентацию исходного UIImage.
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }

        return resized.jpegData(compressionQuality: quality)
    }

    /// Размер сторон подготовленного JPEG (для диагностики и тестов).
    static func pixelSize(of data: Data) -> CGSize? {
        guard let image = UIImage(data: data) else { return nil }
        let scale = image.scale
        return CGSize(width: image.size.width * scale, height: image.size.height * scale)
    }
}
