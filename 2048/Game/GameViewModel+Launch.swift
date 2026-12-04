import Foundation

extension GameViewModel {
    /// The model used at launch. In debug builds, launch arguments can load demo boards for screenshots:
    /// `-demoBoard` (all tile colors), `-demoPlay` (a typical game), `-demoHigh` (big tiles),
    /// `-demoWin` (win message), `-demoOver` (game over).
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
        } else if arguments.contains("-demoPlay") {
            demo = GameModel(board: Board(values: [
                [2, 0, 4, 2],
                [8, 16, 4, 0],
                [32, 64, 128, 8],
                [1024, 512, 256, 16],
            ]), score: 12_840)
        } else if arguments.contains("-demoHigh") {
            demo = GameModel(board: Board(values: [
                [4, 2, 0, 2],
                [32, 64, 16, 4],
                [256, 512, 128, 8],
                [8192, 4096, 2048, 1024],
            ]), score: 151_276, keepPlaying: true)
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
            store.bestScore = max(20_516, demo.score)
            return GameViewModel(store: store)
        }
        #endif
        return GameViewModel()
    }
}
