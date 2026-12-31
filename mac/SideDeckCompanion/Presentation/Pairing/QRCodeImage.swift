import AppKit
import CoreImage.CIFilterBuiltins
import SwiftUI

enum QRCodeImage {
    static func make(from string: String) -> NSImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        let scaled = output.transformed(by: CGAffineTransform(scaleX: 8, y: 8))
        let representation = NSCIImageRep(ciImage: scaled)
        let image = NSImage(size: representation.size)
        image.addRepresentation(representation)
        return image
    }
}

struct QRCodeView: View {
    let payload: String

    var body: some View {
        if let image = QRCodeImage.make(from: payload) {
            Image(nsImage: image)
                .interpolation(.none)
                .resizable()
                .scaledToFit()
                .frame(width: 220, height: 220)
        } else {
            Text("Could not create QR code")
                .foregroundStyle(.secondary)
        }
    }
}
