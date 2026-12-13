import Foundation
import SwiftUI

enum PuzzleChapter: Int, CaseIterable, Identifiable {
    case balanceScales = 1
    case shapeMatrix = 2
    case cubeStacks = 3
    case gearsAndFlow = 4
    case hybridLogic = 5

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .balanceScales: return "Balance Scales"
        case .shapeMatrix:   return "Shape Matrix"
        case .cubeStacks:    return "3D Cube Stacks"
        case .gearsAndFlow:  return "Gears & Flow"
        case .hybridLogic:   return "Hybrid Rules"
        }
    }

    var subtitle: String {
        switch self {
        case .balanceScales: return "Deduce hidden shape weights"
        case .shapeMatrix:   return "Decode 3x3 visual patterns"
        case .cubeStacks:    return "Count visible & hidden blocks"
        case .gearsAndFlow:  return "Trace torque & channel paths"
        case .hybridLogic:   return "Combine two visual rules"
        }
    }

    var iconName: String {
        switch self {
        case .balanceScales: return "scalemass.fill"
        case .shapeMatrix:   return "square.grid.3x3.fill"
        case .cubeStacks:    return "cube.fill"
        case .gearsAndFlow:  return "gearshape.2.fill"
        case .hybridLogic:   return "sparkles"
        }
    }

    var levelRange: ClosedRange<Int> {
        let start = (rawValue - 1) * 60 + 1
        return start...(start + 59)
    }
}

enum LogicShapeKind: Int, CaseIterable, Codable {
    case circle = 0
    case square = 1
    case triangle = 2
    case diamond = 3
    case star = 4
    case hexagon = 5

    var name: String {
        switch self {
        case .circle:   return "Circle"
        case .square:   return "Square"
        case .triangle: return "Triangle"
        case .diamond:  return "Diamond"
        case .star:     return "Star"
        case .hexagon:  return "Hexagon"
        }
    }

    var sides: Int {
        switch self {
        case .circle:   return 1
        case .triangle: return 3
        case .square:   return 4
        case .diamond:  return 4
        case .hexagon:  return 6
        case .star:     return 5
        }
    }

    var color: Color {
        switch self {
        case .circle:   return Color(red: 0.98, green: 0.80, blue: 0.15)
        case .square:   return Color(red: 0.22, green: 0.74, blue: 0.97)
        case .triangle: return Color(red: 0.96, green: 0.45, blue: 0.71)
        case .diamond:  return Color(red: 0.20, green: 0.83, blue: 0.60)
        case .star:     return Color(red: 0.98, green: 0.57, blue: 0.24)
        case .hexagon:  return Color(red: 0.66, green: 0.55, blue: 0.98)
        }
    }
}

struct ScaleEquation {
    let left: [LogicShapeKind]
    let right: [LogicShapeKind]
}

struct MatrixCellGlyph: Equatable {
    let shape: LogicShapeKind
    let dots: Int
    let rotationDegrees: Int
    let isMissing: Bool
}

struct GearNode {
    let x: CGFloat
    let y: CGFloat
    let radius: CGFloat
    let teeth: Int
    let clockwise: Bool
    let label: String
}

enum PuzzleDiagramData {
    case balance(equations: [ScaleEquation], queryLeft: [LogicShapeKind], targetShape: LogicShapeKind)
    case matrix(cells: [MatrixCellGlyph]) // 9 cells, index 8 is missing
    case cubeGrid(heights: [[Int]]) // 3x3 or 4x4 grid of stack heights
    case gears(nodes: [GearNode], queryIndex: Int)
    case hybrid(equations: [ScaleEquation], multiplierDots: Int, targetShape: LogicShapeKind)
}

struct ChoiceOption: Identifiable, Equatable {
    let id: Int
    let label: String
    let valueText: String
    let glyph: MatrixCellGlyph?
    let shape: LogicShapeKind?
}

struct LogicPuzzleLevel: Identifiable {
    let id: Int // 1...300
    let chapter: PuzzleChapter
    let chapterIndex: Int // 1...60
    let tier: Int // 1...3
    let prompt: String
    let hint: String
    let diagram: PuzzleDiagramData
    let options: [ChoiceOption]
    let correctOptionIndex: Int
}

struct SeededRNG {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    mutating func nextInt(_ upperBound: Int) -> Int {
        guard upperBound > 0 else { return 0 }
        return Int(next() % UInt64(upperBound))
    }

    mutating func shuffle<T>(_ array: inout [T]) {
        guard array.count > 1 else { return }
        for i in stride(from: array.count - 1, through: 1, by: -1) {
            let j = nextInt(i + 1)
            array.swapAt(i, j)
        }
    }
}

final class PuzzleRuleEngine {
    static let shared = PuzzleRuleEngine()
    let levels: [LogicPuzzleLevel]

    private init() {
        var generated: [LogicPuzzleLevel] = []
        generated.reserveCapacity(300)
        for levelNumber in 1...300 {
            let chapterRaw = ((levelNumber - 1) / 60) + 1
            let chapter = PuzzleChapter(rawValue: chapterRaw) ?? .balanceScales
            let indexInChapter = ((levelNumber - 1) % 60) + 1
            let tier = ((indexInChapter - 1) / 20) + 1

            let level: LogicPuzzleLevel
            switch chapter {
            case .balanceScales:
                level = Self.makeBalanceLevel(id: levelNumber, chapterIndex: indexInChapter, tier: tier)
            case .shapeMatrix:
                level = Self.makeMatrixLevel(id: levelNumber, chapterIndex: indexInChapter, tier: tier)
            case .cubeStacks:
                level = Self.makeCubeLevel(id: levelNumber, chapterIndex: indexInChapter, tier: tier)
            case .gearsAndFlow:
                level = Self.makeGearsLevel(id: levelNumber, chapterIndex: indexInChapter, tier: tier)
            case .hybridLogic:
                level = Self.makeHybridLevel(id: levelNumber, chapterIndex: indexInChapter, tier: tier)
            }
            generated.append(level)
        }
        self.levels = generated
    }

    func validateAll() -> (isValid: Bool, checkedCount: Int, issues: [String]) {
        var issues: [String] = []
        for level in levels {
            if level.options.count != 4 {
                issues.append("Level \(level.id): option count != 4")
            }
            if !(0..<4).contains(level.correctOptionIndex) {
                issues.append("Level \(level.id): invalid correct index")
            }
            let uniqueTexts = Set(level.options.map { "\($0.valueText)_\(String(describing: $0.glyph))_\(String(describing: $0.shape))" })
            if uniqueTexts.count != 4 {
                issues.append("Level \(level.id): duplicate options")
            }
        }
        return (issues.isEmpty, levels.count, issues)
    }

    // MARK: - Chapter 1: Balance Scales (Levels 1-60)
    private static func makeBalanceLevel(id: Int, chapterIndex: Int, tier: Int) -> LogicPuzzleLevel {
        var rng = SeededRNG(seed: UInt64(id * 7919 + 101))
        var shapes = LogicShapeKind.allCases
        rng.shuffle(&shapes)

        let unit = shapes[0] // base unit weight = 1
        let s1 = shapes[1]
        let s2 = shapes[2]

        let wUnit = 1
        let w1 = 2 + (chapterIndex % 3) + (tier - 1)
        let w2 = w1 + 1 + ((chapterIndex / 3) % 3)

        let eq1Left = [s1]
        let eq1Right = Array(repeating: unit, count: w1)

        var equations: [ScaleEquation] = [ScaleEquation(left: eq1Left, right: eq1Right)]
        let correctCount: Int
        let queryLeft: [LogicShapeKind]
        let hintText: String

        if tier == 1 {
            // 2-step direct substitution
            let extraUnits = 1 + (chapterIndex % 2)
            let totalRight = w1 + extraUnits
            equations.append(ScaleEquation(left: [s2], right: [s1] + Array(repeating: unit, count: extraUnits)))
            queryLeft = [s2]
            correctCount = totalRight
            hintText = "1 \(s1.name) = \(w1) \(unit.name)s. Add \(extraUnits) more to find 1 \(s2.name) = \(correctCount)."
        } else if tier == 2 {
            // Double shape comparison
            equations.append(ScaleEquation(left: [s2], right: [s1, s1]))
            queryLeft = [s2, unit]
            correctCount = (w1 * 2) + wUnit
            hintText = "1 \(s1.name) = \(w1), so 1 \(s2.name) = \(w1 * 2). Adding 1 \(unit.name) gives \(correctCount)."
        } else {
            // Three-scale system
            let s3 = shapes[3]
            equations.append(ScaleEquation(left: [s2], right: [s1, unit]))
            equations.append(ScaleEquation(left: [s3], right: [s2, s1]))
            queryLeft = [s3]
            correctCount = (w1 + 1) + w1
            hintText = "\(s1.name) = \(w1), \(s2.name) = \(w1 + 1), therefore \(s3.name) = \(w1 + 1) + \(w1) = \(correctCount)."
        }

        let distractors = uniqueIntOptions(correct: correctCount, rng: &rng, minVal: 1)
        let labels = ["A", "B", "C", "D"]
        let options = distractors.enumerated().map { idx, val in
            ChoiceOption(id: idx, label: labels[idx], valueText: "\(val)", glyph: nil, shape: unit)
        }
        let correctIdx = distractors.firstIndex(of: correctCount) ?? 0

        return LogicPuzzleLevel(
            id: id,
            chapter: .balanceScales,
            chapterIndex: chapterIndex,
            tier: tier,
            prompt: "How many \(unit.name)s balance the final scale?",
            hint: hintText,
            diagram: .balance(equations: equations, queryLeft: queryLeft, targetShape: unit),
            options: options,
            correctOptionIndex: correctIdx
        )
    }

    // MARK: - Chapter 2: Shape Matrix (Levels 61-120)
    private static func makeMatrixLevel(id: Int, chapterIndex: Int, tier: Int) -> LogicPuzzleLevel {
        var rng = SeededRNG(seed: UInt64(id * 6151 + 202))
        var shapes = LogicShapeKind.allCases
        rng.shuffle(&shapes)

        let rowShapes = [shapes[0], shapes[1], shapes[2]]
        let baseDots = 1 + (chapterIndex % 2)
        let rotStep = tier == 1 ? 0 : (tier == 2 ? 45 : 90)

        var cells: [MatrixCellGlyph] = []
        for r in 0..<3 {
            for c in 0..<3 {
                let shape = rowShapes[(r + c) % 3]
                let dots = baseDots + c + (tier == 3 ? r : 0)
                let rot = ((c + r) * rotStep) % 360
                let missing = (r == 2 && c == 2)
                cells.append(MatrixCellGlyph(shape: shape, dots: dots, rotationDegrees: rot, isMissing: missing))
            }
        }

        let target = cells[8]
        let correctGlyph = MatrixCellGlyph(shape: target.shape, dots: target.dots, rotationDegrees: target.rotationDegrees, isMissing: false)

        var pool: [MatrixCellGlyph] = [correctGlyph]
        let altShapes = [shapes[3], shapes[4], rowShapes[0], rowShapes[1]]
        for candShape in altShapes {
            if pool.count >= 4 { break }
            let altDots = max(1, correctGlyph.dots + (pool.count % 2 == 0 ? 1 : -1))
            let altRot = (correctGlyph.rotationDegrees + 45) % 360
            let cand = MatrixCellGlyph(shape: candShape, dots: altDots, rotationDegrees: altRot, isMissing: false)
            if !pool.contains(cand) {
                pool.append(cand)
            }
        }
        while pool.count < 4 {
            let cand = MatrixCellGlyph(shape: correctGlyph.shape, dots: correctGlyph.dots + pool.count, rotationDegrees: (correctGlyph.rotationDegrees + 90) % 360, isMissing: false)
            if !pool.contains(cand) { pool.append(cand) }
        }
        rng.shuffle(&pool)

        let labels = ["A", "B", "C", "D"]
        let options = pool.enumerated().map { idx, g in
            ChoiceOption(id: idx, label: labels[idx], valueText: "\(g.shape.name) • \(g.dots)", glyph: g, shape: nil)
        }
        let correctIdx = pool.firstIndex(of: correctGlyph) ?? 0

        return LogicPuzzleLevel(
            id: id,
            chapter: .shapeMatrix,
            chapterIndex: chapterIndex,
            tier: tier,
            prompt: "Which tile completes the 3x3 pattern?",
            hint: "Each row cycles through the 3 shapes while increasing inner dots to \(correctGlyph.dots) in the bottom-right cell.",
            diagram: .matrix(cells: cells),
            options: options,
            correctOptionIndex: correctIdx
        )
    }

    // MARK: - Chapter 3: 3D Cube Stacks (Levels 121-180)
    private static func makeCubeLevel(id: Int, chapterIndex: Int, tier: Int) -> LogicPuzzleLevel {
        var rng = SeededRNG(seed: UInt64(id * 4999 + 303))
        let gridSize = tier == 1 ? 3 : 4
        var heights = Array(repeating: Array(repeating: 0, count: gridSize), count: gridSize)

        // Generate valid step-down pyramid/terrace stacks so every cube is supported and clearly countable
        let peak = 2 + tier + (chapterIndex % 2)
        for r in 0..<gridSize {
            for c in 0..<gridSize {
                let dist = r + c
                let h = max(0, peak - dist + (rng.nextInt(2) == 0 ? 0 : -1))
                heights[r][c] = min(peak, h)
            }
        }
        heights[0][0] = peak
        if heights[0][1] == 0 { heights[0][1] = max(1, peak - 1) }

        let totalCubes = heights.flatMap { $0 }.reduce(0, +)
        let distractors = uniqueIntOptions(correct: totalCubes, rng: &rng, minVal: 3)
        let labels = ["A", "B", "C", "D"]
        let options = distractors.enumerated().map { idx, val in
            ChoiceOption(id: idx, label: labels[idx], valueText: "\(val) cubes", glyph: nil, shape: nil)
        }
        let correctIdx = distractors.firstIndex(of: totalCubes) ?? 0

        return LogicPuzzleLevel(
            id: id,
            chapter: .cubeStacks,
            chapterIndex: chapterIndex,
            tier: tier,
            prompt: "Count all 3D cubes, including hidden support blocks.",
            hint: "Sum the height of each column from back-left (\(peak)) to front-right: total = \(totalCubes) cubes.",
            diagram: .cubeGrid(heights: heights),
            options: options,
            correctOptionIndex: correctIdx
        )
    }

    // MARK: - Chapter 4: Gears & Flow (Levels 181-240)
    private static func makeGearsLevel(id: Int, chapterIndex: Int, tier: Int) -> LogicPuzzleLevel {
        var rng = SeededRNG(seed: UInt64(id * 3571 + 404))
        let count = 3 + tier // 4 to 6 gears
        let startClockwise = (chapterIndex % 2 == 0)
        let nodeLabels = ["A", "B", "C", "D", "E", "F"]

        var nodes: [GearNode] = []
        for i in 0..<count {
            let cw = (i % 2 == 0) ? startClockwise : !startClockwise
            let teeth = (i % 2 == 0) ? 12 : 8
            let radius: CGFloat = (i % 2 == 0) ? 34 : 25
            let x = CGFloat(i) * 56
            let y: CGFloat = (i % 2 == 0) ? -14 : 18
            nodes.append(GearNode(x: x, y: y, radius: radius, teeth: teeth, clockwise: cw, label: nodeLabels[i]))
        }

        let targetIdx = count - 1
        let targetGear = nodes[targetIdx]
        let driverRPM = (tier == 1) ? 10 : ((chapterIndex % 3 + 2) * 10)
        let ratioNumerator = nodes[0].teeth * driverRPM
        let targetRPM = ratioNumerator / targetGear.teeth
        let dirText = targetGear.clockwise ? "Clockwise" : "Counter-CW"
        let correctAnswer = "\(dirText) • \(targetRPM) RPM"

        let allChoices = [
            "Clockwise • \(targetRPM) RPM",
            "Counter-CW • \(targetRPM) RPM",
            "Clockwise • \(max(5, targetRPM + 5)) RPM",
            "Counter-CW • \(max(5, targetRPM - 5)) RPM"
        ]
        var shuffled = Array(Set(allChoices))
        while shuffled.count < 4 {
            shuffled.append("Locked • 0 RPM")
        }
        rng.shuffle(&shuffled)

        let labels = ["A", "B", "C", "D"]
        let options = shuffled.prefix(4).enumerated().map { idx, text in
            ChoiceOption(id: idx, label: labels[idx], valueText: text, glyph: nil, shape: nil)
        }
        let correctIdx = options.firstIndex { $0.valueText == correctAnswer } ?? 0

        return LogicPuzzleLevel(
            id: id,
            chapter: .gearsAndFlow,
            chapterIndex: chapterIndex,
            tier: tier,
            prompt: "Gear A turns at \(driverRPM) RPM. How does Gear \(targetGear.label) move?",
            hint: "Meshed gears alternate direction across \(count) gears, and RPM scales by teeth ratio (\(nodes[0].teeth)/\(targetGear.teeth)).",
            diagram: .gears(nodes: nodes, queryIndex: targetIdx),
            options: options,
            correctOptionIndex: correctIdx
        )
    }

    // MARK: - Chapter 5: Hybrid Rules (Levels 241-300)
    private static func makeHybridLevel(id: Int, chapterIndex: Int, tier: Int) -> LogicPuzzleLevel {
        var rng = SeededRNG(seed: UInt64(id * 9103 + 505))
        var shapes = LogicShapeKind.allCases
        rng.shuffle(&shapes)

        let sA = shapes[0]
        let sB = shapes[1]
        let valA = 2 + (chapterIndex % 4)
        let valB = valA + 2 + (tier - 1)
        let dotMultiplier = 2 + (chapterIndex % 3)

        let eq1 = ScaleEquation(left: [sA, sA], right: [sB])
        let equations = [eq1]
        let computedValB = valA * 2
        let correctTotal = (computedValB + valA) * dotMultiplier

        let distractors = uniqueIntOptions(correct: correctTotal, rng: &rng, minVal: 4)
        let labels = ["A", "B", "C", "D"]
        let options = distractors.enumerated().map { idx, val in
            ChoiceOption(id: idx, label: labels[idx], valueText: "\(val)", glyph: nil, shape: nil)
        }
        let correctIdx = distractors.firstIndex(of: correctTotal) ?? 0

        return LogicPuzzleLevel(
            id: id,
            chapter: .hybridLogic,
            chapterIndex: chapterIndex,
            tier: tier,
            prompt: "If \(sA.name) = \(valA), find (\(sB.name) + \(sA.name)) × \(dotMultiplier) dots.",
            hint: "From the scale, 1 \(sB.name) = 2 × \(valA) = \(computedValB). Then (\(computedValB) + \(valA)) × \(dotMultiplier) = \(correctTotal).",
            diagram: .hybrid(equations: equations, multiplierDots: dotMultiplier, targetShape: sB),
            options: options,
            correctOptionIndex: correctIdx
        )
    }

    private static func uniqueIntOptions(correct: Int, rng: inout SeededRNG, minVal: Int) -> [Int] {
        var set: Set<Int> = [correct]
        let offsets = [-3, -2, -1, 1, 2, 3, 4, 5]
        var idx = 0
        while set.count < 4 {
            let delta = offsets[(idx + rng.nextInt(offsets.count)) % offsets.count]
            let candidate = max(minVal, correct + delta)
            if candidate != correct {
                set.insert(candidate)
            }
            idx += 1
        }
        var arr = Array(set)
        rng.shuffle(&arr)
        return arr
    }
}
