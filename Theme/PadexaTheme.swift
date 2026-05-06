//
//  PadexaTheme.swift
//  Padexa
//

import SwiftUI

enum PadexaTheme {
    static let background = Color(red: 15 / 255, green: 23 / 255, blue: 42 / 255)
    static let surface = Color(red: 30 / 255, green: 41 / 255, blue: 59 / 255)
    static let surfaceElevated = Color(red: 51 / 255, green: 65 / 255, blue: 85 / 255).opacity(0.45)
    static let primaryGreen = Color(red: 34 / 255, green: 197 / 255, blue: 94 / 255)
    static let textPrimary = Color.white
    static let textSecondary = Color(red: 148 / 255, green: 163 / 255, blue: 184 / 255)
    static let textMuted = Color(red: 100 / 255, green: 116 / 255, blue: 139 / 255)
    static let lossMuted = Color(red: 71 / 255, green: 85 / 255, blue: 105 / 255)

    static let cornerRadiusSmall: CGFloat = 12
    static let cornerRadiusMedium: CGFloat = 16
    static let cornerRadiusLarge: CGFloat = 20
    static let horizontalPadding: CGFloat = 20
    static let sectionSpacing: CGFloat = 28
}

// MARK: - Reusable card chrome (shadow + stroke + fill)

struct PadexaCardChrome: ViewModifier {
    var cornerRadius: CGFloat = PadexaTheme.cornerRadiusMedium
    var shadowRadius: CGFloat = 10
    var shadowY: CGFloat = 5

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(PadexaTheme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.06), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.32), radius: shadowRadius, x: 0, y: shadowY)
    }
}

extension View {
    func padexaCardChrome(
        cornerRadius: CGFloat = PadexaTheme.cornerRadiusMedium,
        shadowRadius: CGFloat = 10,
        shadowY: CGFloat = 5
    ) -> some View {
        modifier(PadexaCardChrome(cornerRadius: cornerRadius, shadowRadius: shadowRadius, shadowY: shadowY))
    }
}
