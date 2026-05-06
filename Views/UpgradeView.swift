//
//  UpgradeView.swift
//  Padexa
//

import SwiftUI

struct UpgradeView: View {
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @Environment(\.dismiss) private var dismiss

    private let benefits = [
        "Advanced stats with streaks and performance analytics",
        "Neon, gold, and minimal premium themes",
        "Custom scoreboards with pro styling",
        "Club analytics and richer activity visibility"
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                PadexaTheme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Padexa Pro")
                                .font(.system(size: 34, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("Unlock premium analytics, scoreboard themes, and deeper club insights.")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(PadexaTheme.textSecondary)
                        }

                        VStack(spacing: 14) {
                            ForEach(benefits, id: \.self) { benefit in
                                HStack(alignment: .top, spacing: 12) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(PadexaTheme.primaryGreen)
                                    Text(benefit)
                                        .foregroundStyle(.white)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .padding(20)
                        .background(Color.white.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

                        VStack(alignment: .leading, spacing: 10) {
                            Text("Included Themes")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.white)

                            HStack(spacing: 12) {
                                ForEach(ProTheme.allCases.filter { $0 != .classic }) { theme in
                                    Text(theme.title)
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 10)
                                        .background(Color.white.opacity(0.06))
                                        .clipShape(Capsule())
                                }
                            }
                        }

                        PrimaryButton(title: subscriptionManager.isProUser ? "You’re Pro" : "Subscribe") {
                            subscriptionManager.subscribe()
                            dismiss()
                        }
                        .disabled(subscriptionManager.isProUser)
                        .opacity(subscriptionManager.isProUser ? 0.6 : 1)
                    }
                    .padding(PadexaTheme.horizontalPadding)
                }
            }
            .navigationTitle("Upgrade")
            .navigationBarTitleDisplayMode(.inline)
            .padexaNavigationChrome()
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    UpgradeView()
        .environmentObject(SubscriptionManager())
}
