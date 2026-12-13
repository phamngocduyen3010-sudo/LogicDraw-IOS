import SwiftUI
import UIKit

final class ProgressStore: ObservableObject {
    @Published var solvedLevels: Set<Int> {
        didSet { save() }
    }
    @Published var currentLevelID: Int {
        didSet { UserDefaults.standard.set(currentLevelID, forKey: "logicdraw_current_level") }
    }
    @Published var soundHapticsEnabled: Bool {
        didSet { UserDefaults.standard.set(soundHapticsEnabled, forKey: "logicdraw_haptics") }
    }

    private let solvedKey = "logicdraw_solved_ids"

    init() {
        let savedArray = UserDefaults.standard.array(forKey: "logicdraw_solved_ids") as? [Int] ?? []
        self.solvedLevels = Set(savedArray)
        let savedCurrent = UserDefaults.standard.integer(forKey: "logicdraw_current_level")
        self.currentLevelID = (1...300).contains(savedCurrent) ? savedCurrent : 1
        if UserDefaults.standard.object(forKey: "logicdraw_haptics") == nil {
            self.soundHapticsEnabled = true
        } else {
            self.soundHapticsEnabled = UserDefaults.standard.bool(forKey: "logicdraw_haptics")
        }
    }

    func markSolved(_ id: Int) {
        solvedLevels.insert(id)
        if id < 300 {
            currentLevelID = id + 1
        }
    }

    func isUnlocked(levelID: Int) -> Bool {
        // Chapter 1 starts at 1, each chapter opens its first level + sequential progress
        let chapterStart = ((levelID - 1) / 60) * 60 + 1
        if levelID == chapterStart { return true }
        return solvedLevels.contains(levelID - 1) || solvedLevels.contains(levelID)
    }

    private func save() {
        UserDefaults.standard.set(Array(solvedLevels), forKey: solvedKey)
    }
}

struct ContentView: View {
    @StateObject private var store = ProgressStore()
    @StateObject private var adManager = LogicAdManager.shared
    @State private var activeLevel: LogicPuzzleLevel?
    @State private var selectedChapter: PuzzleChapter = .balanceScales
    @State private var showValidatorAlert = false
    @State private var validatorSummary = ""

    private let engine = PuzzleRuleEngine.shared

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.04, green: 0.06, blue: 0.10)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    ScrollView {
                        VStack(spacing: 18) {
                            headerCard
                            continueButton
                            chapterPicker
                            levelGrid
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 12)
                        .padding(.bottom, 20)
                    }

                    LogicBannerAdView()
                        .frame(height: 50)
                        .background(Color.black)
                }
            }
            .navigationBarHidden(true)
            .fullScreenCover(item: $activeLevel) { level in
                PuzzlePlayView(
                    level: level,
                    store: store,
                    onSelectNext: { nextID in
                        if let next = engine.levels.first(where: { $0.id == nextID }) {
                            activeLevel = next
                        } else {
                            activeLevel = nil
                        }
                    },
                    onClose: {
                        activeLevel = nil
                    }
                )
            }
            .alert("300-Level Rule Audit", isPresented: $showValidatorAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(validatorSummary)
            }
        }
        .onAppear {
            adManager.start()
        }
    }

    private var headerCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("LOGIC DRAW")
                    .font(.system(size: 26, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                Text("300 Visual Brain Puzzles")
                    .font(.subheadline)
                    .foregroundColor(.cyan)
            }

            Spacer()

            Button {
                let result = engine.validateAll()
                validatorSummary = result.isValid
                    ? "Verified \(result.checkedCount)/300 levels: 100% unique answers & valid diagrams."
                    : "Issues: \(result.issues.joined(separator: ", "))"
                showValidatorAlert = true
            } label: {
                VStack(spacing: 2) {
                    Text("\(store.solvedLevels.count)/300")
                        .font(.headline.bold())
                        .foregroundColor(.white)
                    Text("SOLVED")
                        .font(.caption2.bold())
                        .foregroundColor(.green)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private var continueButton: some View {
        Button {
            let target = engine.levels.first(where: { $0.id == store.currentLevelID }) ?? engine.levels[0]
            activeLevel = target
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("CONTINUE CHALLENGE")
                        .font(.caption.bold())
                        .foregroundColor(.black.opacity(0.75))
                    Text("Level \(store.currentLevelID) • \(PuzzleChapter(rawValue: ((store.currentLevelID - 1) / 60) + 1)?.title ?? "")")
                        .font(.headline.bold())
                        .foregroundColor(.black)
                }
                Spacer()
                Image(systemName: "play.fill")
                    .font(.title3.bold())
                    .foregroundColor(.black)
            }
            .padding(16)
            .background(
                LinearGradient(colors: [.cyan, Color(red: 0.25, green: 0.88, blue: 0.72)], startPoint: .leading, endPoint: .trailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    private var chapterPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(PuzzleChapter.allCases) { chapter in
                    let isSelected = (chapter == selectedChapter)
                    let solvedInChap = engine.levels.filter { $0.chapter == chapter && store.solvedLevels.contains($0.id) }.count
                    Button {
                        selectedChapter = chapter
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Image(systemName: chapter.iconName)
                                    .foregroundColor(isSelected ? .black : .cyan)
                                Spacer()
                                Text("\(solvedInChap)/60")
                                    .font(.caption2.bold())
                                    .foregroundColor(isSelected ? .black.opacity(0.8) : .white.opacity(0.7))
                            }
                            Text(chapter.title)
                                .font(.subheadline.bold())
                                .foregroundColor(isSelected ? .black : .white)
                            Text(chapter.subtitle)
                                .font(.caption2)
                                .foregroundColor(isSelected ? .black.opacity(0.75) : .white.opacity(0.6))
                                .lineLimit(1)
                        }
                        .frame(width: 155)
                        .padding(12)
                        .background(isSelected ? Color.white : Color.white.opacity(0.07))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
            }
        }
    }

    private var levelGrid: some View {
        let chapterLevels = engine.levels.filter { $0.chapter == selectedChapter }
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 5), spacing: 10) {
            ForEach(chapterLevels) { level in
                let solved = store.solvedLevels.contains(level.id)
                let unlocked = store.isUnlocked(levelID: level.id)
                Button {
                    if unlocked {
                        activeLevel = level
                    }
                } label: {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(solved ? Color.green.opacity(0.24) : (unlocked ? Color.white.opacity(0.08) : Color.white.opacity(0.03)))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(solved ? Color.green : (unlocked ? Color.cyan.opacity(0.45) : Color.clear), lineWidth: 1.2)
                            )

                        if unlocked {
                            Text("\(level.id)")
                                .font(.subheadline.bold())
                                .foregroundColor(solved ? .green : .white)
                        } else {
                            Image(systemName: "lock.fill")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.3))
                        }
                    }
                    .frame(height: 48)
                }
                .disabled(!unlocked)
            }
        }
    }
}

struct PuzzlePlayView: View {
    let level: LogicPuzzleLevel
    @ObservedObject var store: ProgressStore
    let onSelectNext: (Int) -> Void
    let onClose: () -> Void

    @State private var selectedOption: Int?
    @State private var isCorrect: Bool?
    @State private var showHint = false

    var body: some View {
        ZStack {
            Color(red: 0.04, green: 0.06, blue: 0.10)
                .ignoresSafeArea()

            VStack(spacing: 14) {
                // Top Bar
                HStack {
                    Button(action: onClose) {
                        Image(systemName: "xmark")
                            .font(.headline.bold())
                            .foregroundColor(.white)
                            .frame(width: 38, height: 38)
                            .background(Color.white.opacity(0.1))
                            .clipShape(Circle())
                    }

                    Spacer()

                    VStack(spacing: 2) {
                        Text("LEVEL \(level.id) / 300")
                            .font(.headline.bold())
                            .foregroundColor(.white)
                        Text(level.chapter.title.uppercased())
                            .font(.caption2.bold())
                            .foregroundColor(.cyan)
                    }

                    Spacer()

                    Button {
                        if showHint { return }
                        LogicAdManager.shared.showRewardedForHint {
                            showHint = true
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "lightbulb.fill")
                            Text("Hint")
                        }
                        .font(.caption.bold())
                        .foregroundColor(.black)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.yellow)
                        .clipShape(Capsule())
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                // Question prompt
                Text(level.prompt)
                    .font(.headline)
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 18)

                // Visual Diagram
                DiagramCanvasView(diagram: level.diagram)
                    .padding(.horizontal, 16)

                if showHint {
                    Text(level.hint)
                        .font(.footnote)
                        .foregroundColor(.yellow)
                        .padding(12)
                        .frame(maxWidth: .infinity)
                        .background(Color.yellow.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding(.horizontal, 16)
                }

                // 4 Options Grid
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(level.options) { opt in
                        optionButton(opt)
                    }
                }
                .padding(.horizontal, 16)

                Spacer()

                if isCorrect == true {
                    Button {
                        onSelectNext(level.id + 1)
                    } label: {
                        Text(level.id < 300 ? "NEXT LEVEL →" : "COMPLETE ALL 300!")
                            .font(.headline.bold())
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(Color.green)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .padding(.horizontal, 16)
                }

                LogicBannerAdView()
                    .frame(height: 50)
            }
        }
        .onChange(of: level.id) { _ in
            selectedOption = nil
            isCorrect = nil
            showHint = false
        }
    }

    @ViewBuilder
    private func optionButton(_ opt: ChoiceOption) -> some View {
        let isPicked = (selectedOption == opt.id)
        let borderColor: Color = {
            guard isPicked else { return Color.white.opacity(0.14) }
            return (isCorrect == true) ? .green : .red
        }()

        Button {
            selectedOption = opt.id
            let right = (opt.id == level.correctOptionIndex)
            isCorrect = right
            if store.soundHapticsEnabled {
                let generator = UINotificationFeedbackGenerator()
                generator.notificationOccurred(right ? .success : .error)
            }
            if right {
                store.markSolved(level.id)
            }
        } label: {
            HStack(spacing: 10) {
                Text(opt.label)
                    .font(.caption.bold())
                    .foregroundColor(.cyan)
                    .frame(width: 24, height: 24)
                    .background(Color.cyan.opacity(0.18))
                    .clipShape(Circle())

                if let glyph = opt.glyph {
                    ShapeGlyphView(kind: glyph.shape, size: 32, dots: glyph.dots, rotationDegrees: glyph.rotationDegrees)
                } else if let shape = opt.shape {
                    Text(opt.valueText)
                        .font(.headline.bold())
                        .foregroundColor(.white)
                    ShapeGlyphView(kind: shape, size: 22)
                } else {
                    Text(opt.valueText)
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }

                Spacer()
            }
            .padding(12)
            .frame(height: 58)
            .background(Color.white.opacity(0.07))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(borderColor, lineWidth: isPicked ? 2.5 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }
}
