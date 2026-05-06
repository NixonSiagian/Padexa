//
//  PadexaButtonStyles.swift
//  Padexa
//

import SwiftUI

struct ScaleTapButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeInOut(duration: 0.16), value: configuration.isPressed)
    }
}
