//
//  PlayersView.swift
//  Padexa
//

import SwiftUI

struct PlayersView: View {
    @EnvironmentObject private var playerStore: PlayerStore
    @State private var showAdd = false
    @State private var newName = ""

    var body: some View {
        ZStack {
            PadexaTheme.background.ignoresSafeArea()

            List {
                ForEach(playerStore.players) { player in
                    Text(player.name)
                        .foregroundStyle(PadexaTheme.textPrimary)
                        .listRowBackground(PadexaTheme.surface)
                }
                .onDelete { playerStore.deletePlayers(at: $0) }
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("Players")
        .padexaNavigationChrome()
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    newName = ""
                    showAdd = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                }
                .accessibilityLabel("Add Player")
            }
        }
        .sheet(isPresented: $showAdd) {
            NavigationStack {
                Form {
                    TextField("Name", text: $newName)
                        .textInputAutocapitalization(.words)
                }
                .scrollContentBackground(.hidden)
                .background(PadexaTheme.background)
                .navigationTitle("New Player")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { showAdd = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Add") {
                            playerStore.addPlayer(name: newName)
                            showAdd = false
                        }
                        .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }
}

#Preview {
    NavigationStack {
        PlayersView()
    }
    .environmentObject(PlayerStore())
}
