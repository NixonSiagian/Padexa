//
//  ClubsView.swift
//  Padexa
//

import SwiftUI

struct ClubsView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel
    @EnvironmentObject private var clubStore: ClubStore

    @State private var showCreateClub = false

    var body: some View {
        ZStack {
            PadexaTheme.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    if let errorMessage = clubStore.errorMessage, !errorMessage.isEmpty {
                        Text(errorMessage)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(PadexaTheme.textSecondary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.white.opacity(0.05))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    ForEach(clubStore.clubs) { club in
                        NavigationLink {
                            ClubDetailView(clubID: club.id)
                        } label: {
                            ClubCard(club: club)
                        }
                        .buttonStyle(ScaleTapButtonStyle())
                    }
                }
                .padding(.horizontal, PadexaTheme.horizontalPadding)
                .padding(.vertical, 20)
            }
        }
        .navigationTitle("Clubs")
        .padexaNavigationChrome()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showCreateClub = true
                } label: {
                    Image(systemName: "plus")
                }
                .disabled(authViewModel.currentUser == nil)
            }
        }
        .task {
            await clubStore.refreshClubs()
        }
        .sheet(isPresented: $showCreateClub) {
            CreateClubView()
        }
    }
}

private struct ClubCard: View {
    let club: Club

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(club.name)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)

                    Text(club.description)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(PadexaTheme.textSecondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 12)

                Text(club.isPrivate ? "Private" : "Public")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(club.isPrivate ? .white : .black)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(club.isPrivate ? Color.white.opacity(0.08) : PadexaTheme.primaryGreen)
                    .clipShape(Capsule())
            }

            HStack(spacing: 10) {
                Label(club.memberCountText, systemImage: "person.3.fill")
                Label("\(club.joinRequests.count) pending", systemImage: "clock.badge")
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(PadexaTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color.white.opacity(0.05))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.24), radius: 14, x: 0, y: 8)
    }
}

private struct CreateClubView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel
    @EnvironmentObject private var clubStore: ClubStore
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var description = ""
    @State private var isPrivate = false

    var body: some View {
        NavigationStack {
            ZStack {
                PadexaTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 18) {
                        InputField(icon: "building.2.fill", placeholder: "Club name", kind: .text, text: $name)
                        InputField(icon: "text.alignleft", placeholder: "Description", kind: .text, text: $description)

                        Toggle(isOn: $isPrivate) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Private Club")
                                    .foregroundStyle(.white)
                                Text("Require approval before members can join.")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(PadexaTheme.textSecondary)
                            }
                        }
                        .tint(PadexaTheme.primaryGreen)
                        .padding(16)
                        .background(Color.white.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                        PrimaryButton(title: "Create Club") {
                            Task {
                                await submit()
                            }
                        }
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .opacity(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.6 : 1)
                    }
                    .padding(PadexaTheme.horizontalPadding)
                }
            }
            .navigationTitle("Create Club")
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

    private func submit() async {
        guard let owner = authViewModel.currentUser else { return }
        await clubStore.createClub(name: name, description: description, isPrivate: isPrivate, owner: owner)
        dismiss()
    }
}

#Preview {
    NavigationStack {
        ClubsView()
    }
    .environmentObject(AuthViewModel())
    .environmentObject(ClubStore())
}
