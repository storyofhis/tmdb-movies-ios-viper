import SwiftUI

enum DesignSystem {}

extension DesignSystem {

    enum Typography {
        case title
        case body
    }
}

fileprivate struct TypographyModifier: ViewModifier {

    let style: DesignSystem.Typography

    func body(content: Content) -> some View {
        switch style {
        case .title:
            content
                .font(.title.bold())
                .lineSpacing(6)
        case .body:
            content
                .font(.body)
                .lineSpacing(4)
        }
    }
}

extension View {

    func typography(_ typography: DesignSystem.Typography) -> some View {
        self.modifier(TypographyModifier(style: typography))
    }
}
