//
//  NotificationStore.swift
//  Padexa
//

import Combine
import Foundation

@MainActor
final class NotificationStore: ObservableObject {
    private let storageKey = "padexa.notifications"
    @Published private(set) var notifications: [AppNotification] = []

    init() {
        load()
        if notifications.isEmpty {
            seedNotifications()
        }
    }

    var unreadCount: Int {
        notifications.filter { !$0.isRead }.count
    }

    func addNotification(title: String, message: String, isRead: Bool = false) {
        notifications.insert(
            AppNotification(
                id: UUID().uuidString,
                title: title,
                message: message,
                category: nil,
                isRead: isRead,
                createdAt: Date()
            ),
            at: 0
        )
        save()
    }

    func markAsRead(_ notificationID: String) {
        guard let index = notifications.firstIndex(where: { $0.id == notificationID }) else { return }
        notifications[index].isRead = true
        save()
    }

    func markAllAsRead() {
        notifications = notifications.map {
            var copy = $0
            copy.isRead = true
            return copy
        }
        save()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(notifications) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([AppNotification].self, from: data) else { return }
        notifications = decoded
    }

    private func seedNotifications() {
        notifications = [
            AppNotification(
                id: UUID().uuidString,
                title: "League Night",
                message: "Your Thursday social match starts at 7:00 PM.",
                category: "match",
                isRead: false,
                createdAt: Date()
            ),
            AppNotification(
                id: UUID().uuidString,
                title: "Club Request",
                message: "A private club request needs approval.",
                category: "club",
                isRead: false,
                createdAt: Date().addingTimeInterval(-86000)
            )
        ]
        save()
    }
}
