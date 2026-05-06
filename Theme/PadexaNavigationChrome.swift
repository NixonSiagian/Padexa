//
//  PadexaNavigationChrome.swift
//  Padexa
//

import SwiftUI

struct PadexaNavigationChrome: ViewModifier {
    func body(content: Content) -> some View {
        content
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(PadexaTheme.surface, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .tint(PadexaTheme.primaryGreen)
    }
}

extension View {
    func padexaNavigationChrome() -> some View {
        modifier(PadexaNavigationChrome())
    }
}
