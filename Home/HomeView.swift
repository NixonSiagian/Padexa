//
//  HomeView.swift
//  Padexa
//

import SwiftUI

private struct HomeStatItem: Identifiable {
    let id: String
    let iconName: String
    let value: String
    let label: String
}

private struct HomeActionItem: Identifiable {
    let id: String
    let iconName: String
    let title: String
    let subtitle: String
}

struct HomeView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel
    @EnvironmentObject private var matchStore: MatchStore
    @EnvironmentObject private var socialStore: SocialStore
    @EnvironmentObject private var subscriptionManager: SubscriptionManager

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        return f
    }()

    private var statItems: [HomeStatItem] {
        [
            HomeStatItem(
                id: "matches",
                iconName: "figure.pickleball",
                value: "\(matchStore.matches.count)",
                label: "MATCHES PLAYED"
            ),
            HomeStatItem(
                id: "winrate",
                iconName: "trophy.fill",
                value: matchStore.winRatePercentDisplay,
                label: "WIN RATE"
            ),
            HomeStatItem(
                id: "games",
                iconName: "gamecontroller.fill",
                value: "\(matchStore.totalGamesPlayed)",
                label: "TOTAL GAMES"
            ),
        ]
    }

    private let actionItems: [HomeActionItem] = [
        HomeActionItem(id: "profile", iconName: "person.crop.circle.fill", title: "Profile", subtitle: "Customize your account"),
        HomeActionItem(id: "history", iconName: "clock.arrow.circlepath", title: "Match History", subtitle: "Review past results"),
        HomeActionItem(id: "players", iconName: "person.2.fill", title: "Players", subtitle: "Friends & partners"),
        HomeActionItem(id: "friends", iconName: "person.3.sequence.fill", title: "Friends", subtitle: "Presence & invites"),
        HomeActionItem(id: "clubs", iconName: "mappin.and.ellipse", title: "Clubs", subtitle: "Courts near you"),
        HomeActionItem(id: "stats", iconName: "chart.bar.fill", title: "Statistics", subtitle: "Deep dive analytics"),
        HomeActionItem(id: "upgrade", iconName: "sparkles", title: "Upgrade", subtitle: "Unlock Pro features"),
    ]

    private let quickActionColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
    ]

    var body: some View {
        ZStack {
            PadexaTheme.background
                .ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: PadexaTheme.sectionSpacing) {
                    HomeHeaderBar()
                        .padding(.top, 4)

                    HomeHeroCard {
                        MatchSetupView()
                    }

                    sectionLabel("YOUR STATS")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(statItems) { item in
                                StatCard(iconName: item.iconName, value: item.value, label: item.label)
                            }
                        }
                        .padding(.trailing, 2)
                    }

                    sectionLabel("QUICK ACTIONS")
                    LazyVGrid(columns: quickActionColumns, spacing: 12) {
                        ForEach(actionItems) { item in
                            quickActionLink(for: item)
                        }
                    }

                    recentMatchesHeader
                    recentMatchesContent
                }
                .padding(.horizontal, PadexaTheme.horizontalPadding)
                .padding(.bottom, 28)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .task {
            if let userID = authViewModel.currentUser?.id {
                await matchStore.syncMatches(for: userID)
            }
            await socialStore.bootstrap(currentUser: authViewModel.currentUser)
        }
    }

    @ViewBuilder
    private func quickActionLink(for item: HomeActionItem) -> some View {
        switch item.id {
        case "profile":
            NavigationLink {
                ProfileView()
            } label: {
                ActionTileContent(iconName: item.iconName, title: item.title, subtitle: item.subtitle)
            }
            .buttonStyle(ScaleTapButtonStyle())
        case "history":
            NavigationLink {
                MatchHistoryView()
            } label: {
                ActionTileContent(iconName: item.iconName, title: item.title, subtitle: item.subtitle)
            }
            .buttonStyle(ScaleTapButtonStyle())
        case "players":
            NavigationLink {
                PlayersView()
            } label: {
                ActionTileContent(iconName: item.iconName, title: item.title, subtitle: item.subtitle)
            }
            .buttonStyle(ScaleTapButtonStyle())
        case "friends":
            NavigationLink {
                FriendsView()
            } label: {
                ActionTileContent(iconName: item.iconName, title: item.title, subtitle: item.subtitle)
            }
            .buttonStyle(ScaleTapButtonStyle())
        case "clubs":
            NavigationLink {
                ClubsView()
            } label: {
                ActionTileContent(iconName: item.iconName, title: item.title, subtitle: item.subtitle)
            }
            .buttonStyle(ScaleTapButtonStyle())
        case "stats":
            NavigationLink {
                StatisticsPlaceholderView()
            } label: {
                ActionTileContent(iconName: item.iconName, title: item.title, subtitle: item.subtitle)
            }
            .buttonStyle(ScaleTapButtonStyle())
        case "upgrade":
            NavigationLink {
                UpgradeView()
            } label: {
                ActionTileContent(
                    iconName: subscriptionManager.isProUser ? "checkmark.seal.fill" : item.iconName,
                    title: subscriptionManager.isProUser ? "Padexa Pro" : item.title,
                    subtitle: subscriptionManager.isProUser ? "Premium features unlocked" : item.subtitle
                )
            }
            .buttonStyle(ScaleTapButtonStyle())
        default:
            EmptyView()
        }
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold))
            .tracking(1.2)
            .foregroundStyle(PadexaTheme.textMuted)
    }

    private var recentMatchesHeader: some View {
        HStack {
            Text("Recent Matches")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(PadexaTheme.textPrimary)
            Spacer()
            NavigationLink {
                MatchHistoryView()
            } label: {
                Text("View All")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(PadexaTheme.primaryGreen)
            }
            .buttonStyle(ScaleTapButtonStyle())
        }
    }

    private var recentMatchRows: [RecordedMatch] {
        matchStore.recentMatches(limit: 3)
    }

    @ViewBuilder
    private var recentMatchesContent: some View {
        if recentMatchRows.isEmpty {
            Text("Finish a match to see recents here.")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(PadexaTheme.textMuted)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 8)
        } else {
            VStack(spacing: 12) {
                ForEach(recentMatchRows) { match in
                    MatchCard(
                        outcome: MatchCard.Outcome.from(teamAWon: match.teamAWon),
                        teamLine: match.teamLine,
                        score: match.gamesScore,
                        date: Self.dateFormatter.string(from: match.date)
                    )
                }
            }
        }
    }
}

#Preview("Home") {
    NavigationStack {
        HomeView()
    }
    .environmentObject(MatchStore())
    .environmentObject(PlayerStore())
    .environmentObject(ClubStore())
    .environmentObject(SocialStore())
}

#Preview("Home — Dark") {
    NavigationStack {
        HomeView()
    }
    .environmentObject(MatchStore())
    .environmentObject(PlayerStore())
    .environmentObject(ClubStore())
    .environmentObject(SocialStore())
    .preferredColorScheme(.dark)
}
