//
//  ContentView.swift
//  4ClimbChariot
//
//  Created by Roman on 12/6/26.
//

import Combine
import SwiftUI

struct ContentView: View {
    @StateObject private var progress = ProgressStore()
    @StateObject private var tabs = TabVisibility()
    @State private var tab: AppTab = .ascent
    @AppStorage("olympus.onboarding.completed") private var completedOnboarding = false

    var body: some View {
        if completedOnboarding {
            mainMenu
        } else {
            OnboardingView { completedOnboarding = true }
        }
    }

    private var mainMenu: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case .ascent:
                    HomeView()
                case .belts:
                    StageMapView()
                case .forge:
                    UpgradesView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            if !tabs.isHidden {
                OlympusTabBar(tab: $tab)
            }
        }
        .environmentObject(progress)
        .environmentObject(tabs)
        .environment(\.tabSelection, $tab)
        .tint(OlympusPalette.gold)
        .background(Color.clear)
    }
}

#Preview {
    ContentView()
}
