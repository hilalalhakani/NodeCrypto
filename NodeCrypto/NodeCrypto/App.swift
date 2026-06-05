//
//  iOSApp.swift
//  iOS
//
//  Created by HH on 19/11/2023.
//

import AppFeature
import ComposableArchitecture
import Firebase
import Foundation
import SwiftUI
import XCTestDynamicOverlay

@MainActor
final class AppDelegate: NSObject {

    private static var apiBaseURL: URL {
        #if LIVE
        return URL(string: "http://localhost:8080")!
        #else
        return URL(string: "https://dev-api.example.com")!
        #endif
    }

    lazy var store: StoreOf<AppFeature> = AppFactory.makeStore()

    override init() {
        AppFactory.configure(
            apiBaseURL: Self.apiBaseURL,
            analyticsClient: .consoleLogger
        )
        super.init()
    }

    @Dependency(\.userNotificationCenter) var userNotificationCenter
    @Dependency(\.userNotificationDelegate) var userNotificationDelegate
}

#if os(iOS)
    extension AppDelegate: UIApplicationDelegate {
        func application(
            _: UIApplication,
            didFinishLaunchingWithOptions _: [UIApplication.LaunchOptionsKey:
                Any]? = nil
        ) -> Bool {
            userNotificationCenter.delegate = userNotificationDelegate
            store.send(
                AppFeature.Action.internal(
                    .appDelegate(.appDelegateDidFinishLaunching)
                )
            )
            FirebaseApp.configure()
            return true
        }

        func application(
            _: UIApplication,
            didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
        ) {
            store.send(
                AppFeature.Action.internal(
                    .appDelegate(
                        .didRegisterForRemoteNotifications(
                            .success(deviceToken)
                        )
                    )
                )
            )
        }

        func application(
            _: UIApplication,
            didFailToRegisterForRemoteNotificationsWithError error: Error
        ) {
            store.send(
                AppFeature.Action.internal(
                    .appDelegate(
                        .didRegisterForRemoteNotifications(.failure(error))
                    )
                )
            )
        }
    }
#endif

#if os(macOS)
    extension AppDelegate: NSApplicationDelegate {
        func applicationDidFinishLaunching(_: Foundation.Notification) {
            userNotificationCenter.delegate = userNotificationDelegate
            FirebaseApp.configure()
        }
    }
#endif

@main
struct NodeCryptoApp: App {
    #if os(iOS)
        @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    #endif
    #if os(macOS)
        @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    #endif

    var body: some Scene {
        WindowGroup {
            if !isTesting {
                AppView(store: appDelegate.store)
            }
        }
    }
}
