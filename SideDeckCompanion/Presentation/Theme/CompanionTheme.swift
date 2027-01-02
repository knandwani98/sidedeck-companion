import SwiftUI

enum CompanionTheme {
    static let canvas = Color(hex: "#111113")
    static let sidebar = Color(hex: "#1C1C1E")
    static let card = Color(hex: "#2C2C2E")
    static let cardSelected = Color(hex: "#3A3A3C")
    static let searchFill = Color(hex: "#2C2C2E")
    static let keyBezel = Color(hex: "#050506")
    static let emptyKey = Color(hex: "#1C1C1E")
    static let hairline = Color.white.opacity(0.08)
    static let accent = Color(hex: "#0A84FF")
    static let secondaryText = Color.white.opacity(0.55)
    static let pill = Color.white.opacity(0.08)
}

struct CompanionSearchField: View {
    let placeholder: String
    @Binding var text: String
    var focused: Bool = false

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(CompanionTheme.secondaryText)
            TextField(placeholder, text: $text)
                .textFieldStyle(.plain)
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(CompanionTheme.searchFill, in: Capsule())
        .overlay(
            Capsule()
                .stroke(focused ? CompanionTheme.accent : Color.clear, lineWidth: 2)
        )
    }
}

struct CompanionPillButtonStyle: ButtonStyle {
    var destructive = false
    var prominent = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(destructive ? Color(hex: "#FF453A") : .white)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule().fill(prominent ? CompanionTheme.accent : CompanionTheme.pill)
            )
            .opacity(configuration.isPressed ? 0.72 : 1)
    }
}

struct CompanionCard<Content: View>: View {
    var selected = false
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(selected ? CompanionTheme.cardSelected : CompanionTheme.card)
            )
    }
}
