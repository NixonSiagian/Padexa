//
//  AuthView.swift
//  Padexa
//

import SwiftUI

struct AuthView: View {
    var body: some View {
        NavigationStack {
            LoginView()
        }
    }
}

#Preview {
    AuthView()
        .environmentObject(AuthViewModel())
        .environmentObject(ProfileViewModel())
}
