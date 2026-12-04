import Foundation

extension GameViewModel {
    /// The model used at launch. In debug builds, launch arguments can load demo boards for screenshots:
    /// `-demoBoard` (all tile colors), `-demoWin` (win message), `-demoOver` (game over).
    static func launchModel() -> GameViewModel {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        let demo: GameModel?
        if arguments.contains("-demoBoard") {
            demo = GameModel(board: Board(values: [
                [2, 4, 8, 16],
                [256, 128, 64, 32],
                [512, 1024, 2048, 4096],
                [0, 0, 8192, 16384],
            ]), score: 1284, keepPlaying: true)
        } else if arguments.contains("-demoWin") {
            demo = GameModel(board: Board(values: [
                [2048, 4, 0, 0],
                [8, 2, 0, 0],
                [0, 0, 0, 0],
                [0, 0, 0, 2],
            ]), score: 20_516)
        } else if arguments.contains("-demoOver") {
            demo = GameModel(board: Board(values: [
                [2, 4, 2, 4],
                [4, 8, 16, 8],
                [2, 32, 64, 2],
                [4, 2, 4, 128],
            ]), score: 1284)
        } else {
            demo = nil
        }
        if let demo {
            let defaults = UserDefaults(suiteName: "demo")!
            defaults.removePersistentDomain(forName: "demo")
            let store = GameStore(defaults: defaults)
            store.save(demo)
            store.bestScore = 20_516
            return GameViewModel(store: store)
        }
        #endif
        return GameViewModel()
    }
}
