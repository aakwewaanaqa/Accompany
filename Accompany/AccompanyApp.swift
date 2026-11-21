import SwiftUI

@main
struct AccompanyApp: App {
    var body: some Scene {
        WindowGroup {
            SceneEditor()
        }
        #if os(macOS)
        .defaultSize(width: 1100, height: 760)
        #endif
    }
}
