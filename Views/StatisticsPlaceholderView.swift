//
//  StatisticsPlaceholderView.swift
//  Padexa
//

import SwiftUI

struct StatisticsPlaceholderView: View {
    @EnvironmentObject private var matchStore: MatchStore
    @EnvironmentObject private var subscriptionManager: SubscriptionManager

    var body: some View {
        ZStack {
            PadexaTheme.background.ignoresSafeArea()

            if subscriptionManager.isProUser {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        metricCard(title: "Win Streak", value: "\(matchStore.currentWinStreak)", subtitle: "Current form")
                        metricCard(title: "Best Streak", value: "\(matchStore.bestWinStreak)", subtitle: "Peak run")
                        metricCard(title: "Performance", value: matchStore.winRatePercentDisplay, subtitle: "Matches converted")
                    }
                    .padding(PadexaTheme.horizontalPadding)
                }
            } else {
                VStack(spacing: 16) {
                    ContentUnavailableView(
                        "Pro Statistics",
                        systemImage: "chart.bar.xaxis",
                        description: Text("Upgrade to unlock win streaks, performance analytics, and deeper trend tracking.")
                    )
                    .foregroundStyle(PadexaTheme.textSecondary)

                    NavigationLink {
                        UpgradeView()
                    } label: {
                        Text("Upgrade to Pro")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .background(PadexaTheme.primaryGreen)
                            .clipShape(Capsule())
                    }
                }
            }
        }
        .navigationTitle("Statistics")
        .padexaNavigationChrome()
    }

    private func metricCard(title: String, value: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(PadexaTheme.textSecondary)
            Text(value)
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text(subtitle)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(PadexaTheme.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

#Preview {
    NavigationStack {
        StatisticsPlaceholderView()
    }
}
