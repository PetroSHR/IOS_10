//
//  PetroApp.swift
//  Petro
//
//  Created by stud on 01.10.2026.
//

import SwiftUI
import UserNotifications

@main
struct PetroApp: App {
    init() {
        UNUserNotificationCenter.current().delegate = NotificationPresentationDelegate.shared
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
