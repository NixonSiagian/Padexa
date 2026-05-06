//
//  ContentView.swift
//  Padexa
//
//  Created by Nixon on 01/05/26.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel

    var body: some View {
        Group {
            if authViewModel.isAuthenticated {
                NavigationStack {
                    HomeView()
                }
            } else {
                AuthView()
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AuthViewModel())
        .environmentObject(MatchStore())
        .environmentObject(PlayerStore())
        .environmentObject(ClubStore())
        .environmentObject(ProfileViewModel())
        .environmentObject(NotificationStore())
        .environmentObject(SubscriptionManager())
}
