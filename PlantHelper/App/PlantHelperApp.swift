//
//  PlantHelperApp.swift
//  PlantHelper
//
//  Created by Никита Цветков on 12/10/2025.
//

import SwiftUI

@main
struct PlantHelperApp: App {
    @StateObject private var app = AppContainer.live()

    var body: some Scene {
        WindowGroup {
            ContentView(app: app)
        }
    }
}
