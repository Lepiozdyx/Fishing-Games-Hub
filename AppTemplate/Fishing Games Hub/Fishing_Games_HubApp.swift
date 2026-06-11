//
//  Fishing_Games_HubApp.swift
//  Fishing Games Hub
//
//  Created by User on 08.06.2026.
//

import SwiftUI

struct Fishing_Games_HubApp: View {
    @StateObject private var store = AppStore()

    var body: some View {
            ContentView()
                .environmentObject(store)
    }
}
