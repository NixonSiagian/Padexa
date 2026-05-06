//
//  PadexaApp.swift
//  Padexa
//
//  Created by Nixon on 01/05/26.
//

import SwiftUI

@main
struct PadexaApp: App {
    @Environment(\.scenePhase) private var scenePhase

    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var matchStore = MatchStore()
    @StateObject private var playerStore = PlayerStore()
    @StateObject private var clubStore = ClubStore()
    @StateObject private var profileViewModel = ProfileViewModel()
    @StateObject private var notificationStore = NotificationStore()
    @StateObject private var subscriptionManager = SubscriptionManager()
    @StateObject private var socialStore = SocialStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authViewModel)
                .environmentObject(matchStore)
                .environmentObject(playerStore)
                .environmentObject(clubStore)
                .environmentObject(profileViewModel)
                .environmentObject(notificationStore)
                .environmentObject(subscriptionManager)
                .environmentObject(socialStore)
                .onOpenURL { url in
                    Task {
                        await authViewModel.handleOpenURL(url)
                        if let user = authViewModel.currentUser {
                            await profileViewModel.syncAuthenticatedProfile(user: user)
                            await socialStore.bootstrap(currentUser: user)
                        }
                    }
                }
                .onChange(of: scenePhase) { _, newPhase in
                    socialStore.handleScenePhase(newPhase, currentUser: authViewModel.currentUser)
                }
        }
    }
}
