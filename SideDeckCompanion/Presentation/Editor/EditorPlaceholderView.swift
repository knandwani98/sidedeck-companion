import SwiftUI

struct EditorPlaceholderView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Deck editor")
                .font(.title2)
            Text("The 5 × 3 button editor will live here. Phase 0 only shows this placeholder window.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
