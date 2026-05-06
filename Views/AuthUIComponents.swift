//
//  AuthUIComponents.swift
//  Padexa
//

import SwiftUI
import UIKit

struct InputField: View {
    enum FieldKind {
        case text
        case email
        case password
        case oneTimeCode
    }

    let icon: String
    let placeholder: String
    let kind: FieldKind
    @Binding var text: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(PadexaTheme.primaryGreen.opacity(0.92))
                .frame(width: 18)

            Group {
                switch kind {
                case .password:
                    SecureField(placeholder, text: $text)
                        .textContentType(.password)
                default:
                    TextField(placeholder, text: $text)
                        .textContentType(contentType)
                        .keyboardType(keyboardType)
                        .textInputAutocapitalization(autocapitalization)
                        .autocorrectionDisabled(autocorrectionDisabled)
                }
            }
            .foregroundStyle(.white)
            .font(.system(size: 16, weight: .medium, design: .rounded))
        }
        .padding(.horizontal, 18)
        .frame(height: 58)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.06))
                .overlay(.ultraThinMaterial.opacity(0.2))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.09), lineWidth: 1)
        )
    }

    private var contentType: UITextContentType? {
        switch kind {
        case .text:
            return .name
        case .email:
            return .emailAddress
        case .oneTimeCode:
            return .oneTimeCode
        case .password:
            return .password
        }
    }

    private var keyboardType: UIKeyboardType {
        switch kind {
        case .email:
            return .emailAddress
        case .oneTimeCode:
            return .numberPad
        default:
            return .default
        }
    }

    private var autocapitalization: TextInputAutocapitalization {
        switch kind {
        case .text:
            return .words
        default:
            return .never
        }
    }

    private var autocorrectionDisabled: Bool {
        kind != .text
    }
}

struct PrimaryButton: View {
    let title: String
    var isLoading: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if isLoading {
                    ProgressView()
                        .tint(.black)
                }

                Text(title)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
            }
            .foregroundStyle(.black)
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background(
                LinearGradient(
                    colors: [Color(hex: "4AF48B"), Color(hex: "1FBE62")],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: Color(hex: "21C45D").opacity(0.28), radius: 18, x: 0, y: 12)
        }
        .buttonStyle(ScaleTapButtonStyle())
    }
}

struct OutlineGlassButton: View {
    let title: String
    let systemImage: String
    var isLoading: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if isLoading {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(systemName: systemImage)
                        .font(.system(size: 16, weight: .semibold))
                }

                Text(title)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.white.opacity(0.04))
                    .overlay(.ultraThinMaterial.opacity(0.18))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            )
        }
        .buttonStyle(ScaleTapButtonStyle())
    }
}

struct AuthMessageBanner: View {
    let message: String

    var body: some View {
        Text(message)
            .font(.system(size: 13, weight: .medium, design: .rounded))
            .foregroundStyle(Color.red.opacity(0.92))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color.red.opacity(0.1))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.red.opacity(0.18), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct AuthDivider: View {
    var body: some View {
        HStack(spacing: 14) {
            Rectangle()
                .fill(Color.white.opacity(0.1))
                .frame(height: 1)

            Text("or continue with")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(PadexaTheme.textMuted)

            Rectangle()
                .fill(Color.white.opacity(0.1))
                .frame(height: 1)
        }
    }
}

struct AuthScreenContainer<Content: View>: View {
    let eyebrow: String
    let title: String
    let subtitle: String
    let footer: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack {
            authBackground

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 28) {
                    hero
                    card

                    Text(footer)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(PadexaTheme.textMuted)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                .padding(.horizontal, PadexaTheme.horizontalPadding)
                .padding(.top, 24)
                .padding(.bottom, 32)
            }
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(eyebrow)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.08))
                .clipShape(Capsule())

            VStack(alignment: .leading, spacing: 10) {
                Text(title)
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)

                Text(subtitle)
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(PadexaTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 18) {
            content()
        }
        .padding(22)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.08), Color.white.opacity(0.04)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(.ultraThinMaterial.opacity(0.2))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }

    private var authBackground: some View {
        LinearGradient(
            colors: [Color.black, Color(hex: "04140A"), Color(hex: "0C2717")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay(alignment: .topTrailing) {
            Circle()
                .fill(Color(hex: "2EF07C").opacity(0.18))
                .frame(width: 300, height: 300)
                .blur(radius: 48)
                .offset(x: 90, y: -50)
        }
        .overlay(alignment: .bottomLeading) {
            Circle()
                .fill(Color(hex: "14532D").opacity(0.32))
                .frame(width: 260, height: 260)
                .blur(radius: 42)
                .offset(x: -90, y: 70)
        }
        .ignoresSafeArea()
    }
}

struct OTPCodeField: View {
    @Binding var digits: [String]
    @FocusState private var focusedIndex: Int?

    var body: some View {
        HStack(spacing: 10) {
            ForEach(0..<6, id: \.self) { index in
                TextField("", text: binding(for: index))
                    .keyboardType(.numberPad)
                    .textContentType(index == 0 ? .oneTimeCode : nil)
                    .multilineTextAlignment(.center)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 58)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Color.white.opacity(0.06))
                            .overlay(.ultraThinMaterial.opacity(0.2))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(
                                focusedIndex == index
                                ? PadexaTheme.primaryGreen.opacity(0.7)
                                : Color.white.opacity(0.1),
                                lineWidth: 1
                            )
                    )
                    .focused($focusedIndex, equals: index)
                    .onChange(of: digits[index]) { oldValue, newValue in
                        handleChange(from: oldValue, to: newValue, at: index)
                    }
            }
        }
        .onAppear {
            focusedIndex = firstEmptyIndex ?? 0
        }
    }

    private var firstEmptyIndex: Int? {
        digits.firstIndex(where: { $0.isEmpty })
    }

    private func binding(for index: Int) -> Binding<String> {
        Binding(
            get: {
                guard digits.indices.contains(index) else { return "" }
                return digits[index]
            },
            set: { newValue in
                guard digits.indices.contains(index) else { return }
                applyInput(newValue, at: index)
            }
        )
    }

    private func applyInput(_ rawValue: String, at index: Int) {
        let numbersOnly = rawValue.filter(\.isNumber)

        if numbersOnly.count > 1 {
            fillFromPaste(numbersOnly, startingAt: index)
            return
        }

        digits[index] = String(numbersOnly.prefix(1))
    }

    private func fillFromPaste(_ value: String, startingAt index: Int) {
        let characters = Array(value.prefix(6 - index))
        for offset in 0..<(6 - index) {
            let targetIndex = index + offset
            digits[targetIndex] = offset < characters.count ? String(characters[offset]) : ""
        }
    }

    private func handleChange(from oldValue: String, to newValue: String, at index: Int) {
        if !newValue.isEmpty, index < 5 {
            focusedIndex = index + 1
        } else if newValue.isEmpty, !oldValue.isEmpty, index > 0 {
            focusedIndex = index - 1
        } else if digits.joined().count == 6 {
            focusedIndex = nil
        }
    }
}
