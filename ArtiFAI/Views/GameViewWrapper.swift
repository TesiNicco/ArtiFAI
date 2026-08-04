//
//  GameViewWrapper.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 05/01/26.
//

import SwiftUI

/// ✅ Questa view serve solo per leggere EnvironmentObject e passarli a GameViewModel.
struct GameViewWrapper: View {
    @EnvironmentObject private var settings: SettingsViewModel
    @EnvironmentObject private var collection: CollectionStore
    @EnvironmentObject private var mistakeStore: MistakeStore
    @EnvironmentObject private var curiosityStore: CuriosityStore
    @EnvironmentObject private var dailyMissionsStore: DailyMissionsStore
    @EnvironmentObject private var discoveryStore: DiscoveryStore

    let mode: QuizMode

    var body: some View {
        GameView(
            settings: settings,
            mode: mode,
            collection: collection,
            mistakes: mistakeStore,
            curiosityStore: curiosityStore,
            dailyMissionsStore: dailyMissionsStore,
            discoveryStore: discoveryStore
        )
    }
}
