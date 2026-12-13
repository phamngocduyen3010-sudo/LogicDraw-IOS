import SwiftUI

struct ShapeGlyphView: View {
    let kind: LogicShapeKind
    let size: CGFloat
    var dots: Int = 0
    var rotationDegrees: Int = 0

    var body: some View {
        ZStack {
            shapePath
                .fill(kind.color.opacity(0.24))
            shapePath
                .stroke(kind.color, lineWidth: 2.5)

            if dots > 0 {
                HStack(spacing: 3) {
                    ForEach(0..<min(dots, 5), id: \.self) { _ in
                        Circle()
                            .fill(Color.white)
                            .frame(width: max(4, size * 0.12), height: max(4, size * 0.12))
                    }
                }
            }
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(Double(rotationDegrees)))
    }

    private var shapePath: Path {
        let rect = CGRect(x: 2, y: 2, width: size - 4, height: size - 4)
        switch kind {
        case .circle:
            return Path(ellipseIn: rect)
        case .square:
            return Path(roundedRect: rect, cornerRadius: 5)
        case .triangle:
            return polygonPath(sides: 3, in: rect, startAngle: -90)
        case .diamond:
            return polygonPath(sides: 4, in: rect, startAngle: -90)
        case .hexagon:
            return polygonPath(sides: 6, in: rect, startAngle: -90)
        case .star:
            return starPath(points: 5, in: rect)
        }
    }

    private func polygonPath(sides: Int, in rect: CGRect, startAngle: Double) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        for i in 0..<sides {
            let angle = (startAngle + Double(i) * (360.0 / Double(sides))) * .pi / 180
            let pt = CGPoint(x: center.x + CGFloat(cos(angle)) * r, y: center.y + CGFloat(sin(angle)) * r)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    private func starPath(points: Int, in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outerR = min(rect.width, rect.height) / 2
        let innerR = outerR * 0.45
        let total = points * 2
        for i in 0..<total {
            let angle = (-90.0 + Double(i) * (360.0 / Double(total))) * .pi / 180
            let r = (i % 2 == 0) ? outerR : innerR
            let pt = CGPoint(x: center.x + CGFloat(cos(angle)) * r, y: center.y + CGFloat(sin(angle)) * r)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }
}

struct DiagramCanvasView: View {
    let diagram: PuzzleDiagramData

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(red: 0.08, green: 0.11, blue: 0.17))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Color.white.opacity(0.10), lineWidth: 1)
                )

            switch diagram {
            case .balance(let equations, let queryLeft, let targetShape):
                balanceDiagram(equations: equations, queryLeft: queryLeft, targetShape: targetShape)
            case .matrix(let cells):
                matrixDiagram(cells: cells)
            case .cubeGrid(let heights):
                cubeDiagram(heights: heights)
            case .gears(let nodes, let queryIndex):
                gearsDiagram(nodes: nodes, queryIndex: queryIndex)
            case .hybrid(let equations, let multiplierDots, let targetShape):
                hybridDiagram(equations: equations, multiplierDots: multiplierDots, targetShape: targetShape)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 270)
    }

    @ViewBuilder
    private func balanceDiagram(equations: [ScaleEquation], queryLeft: [LogicShapeKind], targetShape: LogicShapeKind) -> some View {
        VStack(spacing: 14) {
            ForEach(Array(equations.enumerated()), id: \.offset) { _, eq in
                scaleRow(left: eq.left, right: eq.right, isQuery: false, targetShape: targetShape)
            }
            Divider().background(Color.white.opacity(0.12)).padding(.horizontal, 16)
            scaleRow(left: queryLeft, right: [], isQuery: true, targetShape: targetShape)
        }
        .padding(14)
    }

    private func scaleRow(left: [LogicShapeKind], right: [LogicShapeKind], isQuery: Bool, targetShape: LogicShapeKind) -> some View {
        VStack(spacing: 4) {
            HStack(spacing: 12) {
                HStack(spacing: 6) {
                    ForEach(Array(left.enumerated()), id: \.offset) { _, item in
                        ShapeGlyphView(kind: item, size: 28)
                    }
                }
                .frame(maxWidth: .infinity)

                Image(systemName: "equal")
                    .font(.caption.bold())
                    .foregroundColor(.cyan)

                HStack(spacing: 5) {
                    if isQuery {
                        Text("?")
                            .font(.headline.bold())
                            .foregroundColor(.yellow)
                        Text("×")
                            .font(.subheadline.bold())
                            .foregroundColor(.white.opacity(0.7))
                        ShapeGlyphView(kind: targetShape, size: 26)
                    } else {
                        ForEach(Array(right.prefix(6).enumerated()), id: \.offset) { _, item in
                            ShapeGlyphView(kind: item, size: 24)
                        }
                        if right.count > 6 {
                            Text("+\(right.count - 6)")
                                .font(.caption.bold())
                                .foregroundColor(.white)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }

            // Balance beam visual
            ZStack {
                Capsule()
                    .fill(isQuery ? Color.cyan.opacity(0.65) : Color.white.opacity(0.28))
                    .frame(height: 3)
                TriangleFulcrum()
                    .fill(isQuery ? Color.cyan : Color.white.opacity(0.45))
                    .frame(width: 14, height: 8)
                    .offset(y: 5)
            }
            .padding(.horizontal, 18)
        }
    }

    @ViewBuilder
    private func matrixDiagram(cells: [MatrixCellGlyph]) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(68), spacing: 10), count: 3), spacing: 10) {
            ForEach(0..<min(9, cells.count), id: \.self) { idx in
                let cell = cells[idx]
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(cell.isMissing ? Color.cyan.opacity(0.16) : Color.white.opacity(0.05))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(cell.isMissing ? Color.cyan : Color.white.opacity(0.12), lineWidth: cell.isMissing ? 2 : 1)
                        )

                    if cell.isMissing {
                        Text("?")
                            .font(.title.bold())
                            .foregroundColor(.cyan)
                    } else {
                        ShapeGlyphView(kind: cell.shape, size: 42, dots: cell.dots, rotationDegrees: cell.rotationDegrees)
                    }
                }
                .frame(width: 68, height: 68)
            }
        }
        .padding(16)
    }

    @ViewBuilder
    private func cubeDiagram(heights: [[Int]]) -> some View {
        Canvas { context, size in
            let rows = heights.count
            let cols = heights.first?.count ?? 0
            let tileW: CGFloat = 34
            let tileH: CGFloat = 18
            let cubeH: CGFloat = 22
            let originX = size.width * 0.5
            let originY = size.height * 0.34

            for r in 0..<rows {
                for c in 0..<cols {
                    let h = heights[r][c]
                    guard h > 0 else { continue }
                    let isoX = originX + CGFloat(c - r) * (tileW * 0.5)
                    let isoY = originY + CGFloat(c + r) * (tileH * 0.5)

                    for level in 0..<h {
                        let yOff = isoY - CGFloat(level) * cubeH
                        drawIsoCube(context: &context, x: isoX, y: yOff, w: tileW, h: tileH, depth: cubeH)
                    }
                }
            }
        }
        .padding(12)
    }

    private func drawIsoCube(context: inout GraphicsContext, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, depth: CGFloat) {
        let hw = w * 0.5
        let hh = h * 0.5

        var top = Path()
        top.move(to: CGPoint(x: x, y: y - hh))
        top.addLine(to: CGPoint(x: x + hw, y: y))
        top.addLine(to: CGPoint(x: x, y: y + hh))
        top.addLine(to: CGPoint(x: x - hw, y: y))
        top.closeSubpath()

        var left = Path()
        left.move(to: CGPoint(x: x - hw, y: y))
        left.addLine(to: CGPoint(x: x, y: y + hh))
        left.addLine(to: CGPoint(x: x, y: y + hh + depth))
        left.addLine(to: CGPoint(x: x - hw, y: y + depth))
        left.closeSubpath()

        var right = Path()
        right.move(to: CGPoint(x: x + hw, y: y))
        right.addLine(to: CGPoint(x: x, y: y + hh))
        right.addLine(to: CGPoint(x: x, y: y + hh + depth))
        right.addLine(to: CGPoint(x: x + hw, y: y + depth))
        right.closeSubpath()

        context.fill(top, with: .color(Color(red: 0.35, green: 0.82, blue: 0.98)))
        context.fill(left, with: .color(Color(red: 0.16, green: 0.54, blue: 0.78)))
        context.fill(right, with: .color(Color(red: 0.10, green: 0.36, blue: 0.56)))

        let strokeStyle = StrokeStyle(lineWidth: 1, lineJoin: .round)
        context.stroke(top, with: .color(.black.opacity(0.65)), style: strokeStyle)
        context.stroke(left, with: .color(.black.opacity(0.65)), style: strokeStyle)
        context.stroke(right, with: .color(.black.opacity(0.65)), style: strokeStyle)
    }

    @ViewBuilder
    private func gearsDiagram(nodes: [GearNode], queryIndex: Int) -> some View {
        ZStack {
            ForEach(Array(nodes.enumerated()), id: \.offset) { idx, node in
                let isTarget = (idx == queryIndex)
                ZStack {
                    Circle()
                        .fill(isTarget ? Color.yellow.opacity(0.22) : Color.cyan.opacity(0.18))
                        .frame(width: node.radius * 2, height: node.radius * 2)
                    Circle()
                        .strokeBorder(style: StrokeStyle(lineWidth: 3, dash: [5, 3]))
                        .foregroundColor(isTarget ? .yellow : .cyan)
                        .frame(width: node.radius * 2, height: node.radius * 2)

                    VStack(spacing: 1) {
                        Text(node.label)
                            .font(.caption.bold())
                            .foregroundColor(.white)
                        if idx == 0 {
                            Image(systemName: node.clockwise ? "arrow.clockwise" : "arrow.counterclockwise")
                                .font(.caption2.bold())
                                .foregroundColor(.green)
                        } else if isTarget {
                            Text("?")
                                .font(.caption2.bold())
                                .foregroundColor(.yellow)
                        }
                    }
                }
                .offset(x: node.x - CGFloat(nodes.count - 1) * 28, y: node.y)
            }
        }
        .padding(16)
    }

    @ViewBuilder
    private func hybridDiagram(equations: [ScaleEquation], multiplierDots: Int, targetShape: LogicShapeKind) -> some View {
        VStack(spacing: 16) {
            if let eq = equations.first {
                scaleRow(left: eq.left, right: eq.right, isQuery: false, targetShape: targetShape)
            }
            HStack(spacing: 12) {
                Text("Rule Multiplier:")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white.opacity(0.8))
                HStack(spacing: 6) {
                    ForEach(0..<multiplierDots, id: \.self) { _ in
                        Circle()
                            .fill(Color.orange)
                            .frame(width: 12, height: 12)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.orange.opacity(0.18))
                .clipShape(Capsule())
            }
        }
        .padding(16)
    }
}

struct TriangleFulcrum: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
