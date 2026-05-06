//
//  NotificationsView.swift
//  Padexa
//

import SwiftUI

struct NotificationsView: View {
    @EnvironmentObject private var notificationStore: NotificationStore

    private static let formatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter
    }()

    var body: some View {
        ZStack {
            PadexaTheme.background.ignoresSafeArea()

            if notificationStore.notifications.isEmpty {
                ContentUnavailableView("No notifications", systemImage: "bell.slash")
                    .foregroundStyle(PadexaTheme.textSecondary)
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        ForEach(notificationStore.notifications) { notification in
                            Button {
                                notificationStore.markAsRead(notification.id)
                            } label: {
                                HStack(alignment: .top, spacing: 14) {
                                    Circle()
                                        .fill(notification.isRead ? Color.white.opacity(0.16) : PadexaTheme.primaryGreen)
                                        .frame(width: 10, height: 10)
                                        .padding(.top, 5)

                                    VStack(alignment: .leading, spacing: 6) {
                                        HStack {
                                            Text(notification.title)
                                                .font(.system(size: 16, weight: .semibold))
                                                .foregroundStyle(.white)
                                            Spacer()
                                            Text(Self.formatter.localizedString(for: notification.createdAt, relativeTo: .now))
                                                .font(.system(size: 12, weight: .medium))
                                                .foregroundStyle(PadexaTheme.textMuted)
                                        }

                                        Text(notification.message)
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundStyle(PadexaTheme.textSecondary)
                                            .multilineTextAlignment(.leading)
                                    }
                                }
                                .padding(16)
                                .background(Color.white.opacity(0.05))
                                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            }
                            .buttonStyle(ScaleTapButtonStyle())
                        }
                    }
                    .padding(.horizontal, PadexaTheme.horizontalPadding)
                    .padding(.vertical, 16)
                }
            }
        }
        .navigationTitle("Notifications")
        .padexaNavigationChrome()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Mark All Read") {
                    notificationStore.markAllAsRead()
                }
                .disabled(notificationStore.unreadCount == 0)
            }
        }
    }
}

#Preview {
    NavigationStack {
        NotificationsView()
    }
    .environmentObject(NotificationStore())
}
