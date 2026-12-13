//
//  Created by Hilal Hakkani on 03/08/2024.
//

#if os(iOS)
import ProfileFeature
import SharedModels
import SwiftUI
import Testing

@MainActor
struct EditProfileSnapshotsTests {
    @Test(arguments: ScreenLanguage.allCases)
    func editProfile(_ language: ScreenLanguage) {
        assertScreenSnapshot(
            NavigationStack { EditProfileView(store: .snapshot(.init(user: .mock1))) },
            language: language
        )
    }

    @Test func profileSaved() {
        var state = EditProfileFeature.State(user: .mock1)
        state.isProfileSubmitted = true

        assertScreenSnapshot(NavigationStack { EditProfileView(store: .snapshot(state)) })
    }
}
#endif
