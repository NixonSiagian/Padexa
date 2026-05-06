//
//  HomeComponents.swift
//  Padexa
//

import SwiftUI

// MARK: - Primary CTA

struct PadexaPrimaryButtonLabel: View {
    let title: String
    var systemImage: String? = "play.fill"

    var body: some View {
        HStack(spacing: 10) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 15, weight: .bold))
            }
            Text(title)
                .font(.system(size: 17, weight: .bold))
        }
        .foregroundStyle(.black)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(PadexaTheme.primaryGreen)
        .clipShape(RoundedRectangle(cornerRadius: PadexaTheme.cornerRadiusMedium, style: .continuous))
    }
}

struct PadexaPrimaryButton: View {
    let title: String
    var systemImage: String? = "play.fill"
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            PadexaPrimaryButtonLabel(title: title, systemImage: systemImage)
        }
        .buttonStyle(ScaleTapButtonStyle())
    }
}

// MARK: - Stat Card

struct StatCard: View {
    let iconName: String
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: iconName)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(PadexaTheme.primaryGreen)
            Text(value)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(PadexaTheme.textPrimary)
                .minimumScaleFactor(0.8)
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(PadexaTheme.textMuted)
                .multilineTextAlignment(.center)
        }
        .frame(width: 132, alignment: .center)
        .padding(.vertical, 18)
        .padding(.horizontal, 12)
        .padexaCardChrome(shadowRadius: 12, shadowY: 6)
    }
}

// MARK: - Quick action tile

struct ActionTileContent: View {
    let iconName: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: iconName)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(PadexaTheme.primaryGreen)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(PadexaTheme.textPrimary)
                Text(subtitle)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(PadexaTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .frame(minHeight: 118, alignment: .topLeading)
        .padexaCardChrome(shadowRadius: 10, shadowY: 5)
    }
}

struct ActionCard: View {
    let iconName: String
    let title: String
    let subtitle: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ActionTileContent(iconName: iconName, title: title, subtitle: subtitle)
        }
        .buttonStyle(ScaleTapButtonStyle())
    }
}

// MARK: - Recent match row

struct MatchCard: View {
    enum Outcome: Equatable {
        case win
        case loss
        case draw
    }

    let outcome: Outcome
    let teamLine: String
    let score: String
    let date: String

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            outcomeBadge

            VStack(alignment: .leading, spacing: 4) {
                Text(teamLine)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(PadexaTheme.textPrimary)
                    .lineLimit(2)
                Text(date)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(PadexaTheme.textSecondary)
            }

            Spacer(minLength: 8)

            Text(score)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(PadexaTheme.textPrimary)
                .multilineTextAlignment(.trailing)
        }
        .padding(16)
        .padexaCardChrome(shadowRadius: 8, shadowY: 4)
    }

    private var outcomeBadge: some View {
        Text(badgeLetter)
            .font(.system(size: 14, weight: .heavy, design: .rounded))
            .foregroundStyle(badgeForeground)
            .frame(width: 36, height: 36)
            .background(
                RoundedRectangle(cornerRadius: PadexaTheme.cornerRadiusSmall, style: .continuous)
                    .fill(badgeBackground)
            )
    }

    private var badgeLetter: String {
        switch outcome {
        case .win: return "W"
        case .loss: return "L"
        case .draw: return "D"
        }
    }

    private var badgeForeground: Color {
        switch outcome {
        case .win: return .black
        case .loss, .draw: return PadexaTheme.textSecondary
        }
    }

    private var badgeBackground: Color {
        switch outcome {
        case .win: return PadexaTheme.primaryGreen
        case .loss, .draw: return PadexaTheme.lossMuted
        }
    }
}

extension MatchCard.Outcome {
    static func from(teamAWon: Bool?) -> Self {
        switch teamAWon {
        case true: return .win
        case false: return .loss
        case nil: return .draw
        }
    }
}

// MARK: - Header

struct HomeHeaderBar: View {
    @EnvironmentObject private var authViewModel: AuthViewModel
    @EnvironmentObject private var profileViewModel: ProfileViewModel
    @EnvironmentObject private var notificationStore: NotificationStore

    private var displayName: String {
        profileViewModel.profile?.name ?? authViewModel.currentUser?.name ?? "Player"
    }

    private var initials: String {
        let parts = displayName.split(separator: " ")
        let value = parts.prefix(2).compactMap { $0.first }.map(String.init).joined()
        return value.isEmpty ? "P" : value.uppercased()
    }

    private var avatarData: Data? {
        authViewModel.avatarData
    }

    private var avatarURL: String? {
        profileViewModel.profile?.avatarURL
    }

    var body: some View {
        HStack(spacing: 14) {
            NavigationLink(destination: ProfileView()) {
                headerAvatar
            }
            .buttonStyle(ScaleTapButtonStyle())

            Spacer()

            VStack(spacing: 2) {
                Text("Padexa")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(PadexaTheme.textPrimary)
                Text(displayName)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(PadexaTheme.textSecondary)
            }

            Spacer()

            NavigationLink(destination: NotificationsView()) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "bell.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(PadexaTheme.textPrimary)

                    if notificationStore.unreadCount > 0 {
                        Circle()
                            .fill(PadexaTheme.primaryGreen)
                            .frame(width: 8, height: 8)
                            .offset(x: 4, y: -2)
                    }
                }
                .frame(width: 44, height: 44)
            }
            .buttonStyle(ScaleTapButtonStyle())
        }
    }

    private var headerAvatar: some View {
        Circle()
            .fill(
                LinearGradient(
                    colors: [PadexaTheme.surfaceElevated, PadexaTheme.primaryGreen.opacity(0.35)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: 44, height: 44)
            .overlay {
                if let avatarData, let image = UIImage(data: avatarData) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 44, height: 44)
                        .clipShape(Circle())
                } else if let avatarURL, let url = URL(string: avatarURL) {
                    AsyncImage(url: url) { image in
                        image
                            .resizable()
                            .scaledToFill()
                    } placeholder: {
                        ProgressView()
                            .tint(.white)
                    }
                    .frame(width: 44, height: 44)
                    .clipShape(Circle())
                } else {
                    Text(initials)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
            }
            .overlay(
                Circle()
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            )
    }
}

// MARK: - Hero

struct HomeHeroCard<Destination: View>: View {
    @ViewBuilder var startMatchDestination: () -> Destination

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Ready to Play?")
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(PadexaTheme.textPrimary)
            Text("Start a match or continue your last game")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(PadexaTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            NavigationLink(destination: startMatchDestination()) {
                PadexaPrimaryButtonLabel(title: "Start Match", systemImage: "play.fill")
            }
            .buttonStyle(ScaleTapButtonStyle())
            .padding(.top, 6)
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: PadexaTheme.cornerRadiusLarge, style: .continuous)
                .fill(PadexaTheme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: PadexaTheme.cornerRadiusLarge, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [PadexaTheme.primaryGreen.opacity(0.35), Color.white.opacity(0.08)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: .black.opacity(0.4), radius: 20, x: 0, y: 12)
    }
}

// MARK: - Previews

#Preview("StatCard") {
    ZStack {
        PadexaTheme.background.ignoresSafeArea()
        StatCard(iconName: "trophy.fill", value: "68%", label: "WIN RATE")
    }
}

#Preview("ActionCard") {
    ZStack {
        PadexaTheme.background.ignoresSafeArea()
        ActionCard(
            iconName: "clock.arrow.circlepath",
            title: "Match History",
            subtitle: "Review past results",
            action: {}
        )
        .padding()
    }
}

#Preview("MatchCard") {
    ZStack {
        PadexaTheme.background.ignoresSafeArea()
        VStack(spacing: 12) {
            MatchCard(
                outcome: .win,
                teamLine: "You & Alex vs Marc & David",
                score: "6-4, 7-5",
                date: "May 2, 2026"
            )
            MatchCard(
                outcome: .loss,
                teamLine: "Team A vs Team B",
                score: "6-2, 6-3",
                date: "Apr 28, 2026"
            )
            MatchCard(
                outcome: .draw,
                teamLine: "Team A vs Team B",
                score: "2-2",
                date: "Apr 10, 2026"
            )
        }
        .padding()
    }
}
