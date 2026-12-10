import SpriteKit
import UIKit

/// Draws the state the engine computes and turns touches into flicks. It holds no game rules.
final class MatchScene: SKScene, MatchEffects {
    private let controller: MatchController
    private let fullPowerDistance: CGFloat
    private let showsAimLine: Bool

    var darkMode = false {
        didSet { if darkMode != oldValue { rebuildBackground() } }
    }
    var insets = UIEdgeInsets.zero {
        didSet { if insets != oldValue { relayout() } }
    }
    var reduceMotion = false

    private var layout = PitchLayout(center: .zero, scale: 4)
    private let background = SKSpriteNode()
    private let world = SKNode()
    private let cameraNode = SKCameraNode()
    private var discNodes: [String: DiscNode] = [:]
    private var nets: [GoalOwner: SKShapeNode] = [:]
    private let goalLayer = SKNode()
    private let aimLayer = SKNode()
    private let band = SKShapeNode()
    private let gateLine = SKShapeNode()
    private var aimDots: [SKShapeNode] = []
    private let trajectory = SKShapeNode()
    private let contactGhost = SKShapeNode()
    private let struckLine = SKShapeNode()
    private let keeperHint = SKLabelNode()
    private var lastTime: TimeInterval = 0
    private var lastRendered: [String: CGPoint] = [:]
    private var backgroundKey = ""

    private struct Pull {
        var touch: UITouch
        var capID: Int
        var current: CGPoint
        var lastStep = 0
    }
    private var pull: Pull?
    private var keeperTouch: UITouch?

    private static let sparkTexture = MatchScene.dotTexture(size: 12, white: true)
    private static let confettiTexture = MatchScene.confettiPiece()
    private static let shadowTexture = MatchScene.dotTexture(size: 64, white: false, alpha: 0.85)

    init(controller: MatchController, sensitivity: PullSensitivity, aimLine: Bool) {
        self.controller = controller
        fullPowerDistance = CGFloat(sensitivity.fullPowerDistance)
        showsAimLine = aimLine
        super.init(size: CGSize(width: 390, height: 844))
        scaleMode = .resizeFill
        backgroundColor = .black
        anchorPoint = .zero
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) { nil }

    override func didMove(to view: SKView) {
        view.isMultipleTouchEnabled = false
        view.preferredFramesPerSecond = view.window?.screen.maximumFramesPerSecond ?? 120
        if background.parent == nil {
            background.anchorPoint = .zero
            background.zPosition = -10
            addChild(background)
            addChild(world)
            world.addChild(goalLayer)
            aimLayer.zPosition = 50
            world.addChild(aimLayer)
            band.lineCap = .round
            band.zPosition = 1
            aimLayer.addChild(band)
            gateLine.strokeColor = UIColor(white: 1, alpha: 0.7)
            gateLine.zPosition = -1
            aimLayer.addChild(gateLine)
            for _ in 0..<7 {
                let dot = SKShapeNode(circleOfRadius: 2)
                dot.fillColor = .white
                dot.strokeColor = .clear
                dot.isHidden = true
                aimLayer.addChild(dot)
                aimDots.append(dot)
            }
            for node in [trajectory, struckLine] {
                node.lineCap = .round
                node.isHidden = true
                node.zPosition = -0.5
                aimLayer.addChild(node)
            }
            contactGhost.isHidden = true
            contactGhost.zPosition = -0.5
            aimLayer.addChild(contactGhost)
            keeperHint.text = "◀  ▶"
            keeperHint.fontName = "AvenirNext-Heavy"
            keeperHint.fontColor = .white
            keeperHint.verticalAlignmentMode = .center
            keeperHint.zPosition = 60
            keeperHint.isHidden = true
            world.addChild(keeperHint)
            addChild(cameraNode)
            camera = cameraNode
            controller.effects = self
        }
        relayout()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        relayout()
    }

    // MARK: Layout and background

    private func relayout() {
        guard size.width > 0, size.height > 0 else { return }
        let rect = CGRect(x: insets.left, y: insets.bottom,
                          width: size.width - insets.left - insets.right,
                          height: size.height - insets.top - insets.bottom)
        layout = PitchLayout.fit(in: rect)
        if controller.layout != layout { controller.layout = layout }
        cameraNode.position = CGPoint(x: size.width / 2, y: size.height / 2)
        rebuildBackground()
        rebuildGoals()
        for node in discNodes.values { node.removeFromParent() }
        discNodes = [:]
        keeperHint.fontSize = layout.length(2.4)
    }

    private func rebuildBackground() {
        guard size.width > 0 else { return }
        let key = "\(controller.surface)-\(darkMode)-\(Int(size.width))x\(Int(size.height))-\(layout.scale)"
        guard key != backgroundKey else { return }
        backgroundKey = key
        let image = SurfaceArt.image(surface: controller.surface, dark: darkMode, size: size, layout: layout)
        background.texture = SKTexture(image: image)
        background.size = size
        background.position = .zero
    }

    private func rebuildGoals() {
        goalLayer.removeAllChildren()
        nets = [:]
        for owner in Side.allCases {
            let sign: Double = owner == .away ? 1 : -1
            let net = SKShapeNode()
            let path = CGMutablePath()
            let gw = layout.length(Arena.goalHalfWidth), depth = layout.length(Arena.goalDepth)
            let spacing = layout.length(1.15)
            var x = -gw
            while x <= gw + 0.1 {
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: depth * CGFloat(sign)))
                x += spacing
            }
            var y: CGFloat = 0
            while y <= depth + 0.1 {
                path.move(to: CGPoint(x: -gw, y: y * CGFloat(sign)))
                path.addLine(to: CGPoint(x: gw, y: y * CGFloat(sign)))
                y += spacing
            }
            net.path = path
            net.strokeColor = UIColor(white: 1, alpha: 0.5)
            net.lineWidth = max(0.6, layout.length(0.14))
            net.position = layout.point(Vec2(0, Arena.halfLength * sign))
            net.zPosition = 2
            goalLayer.addChild(net)
            nets[owner] = net

            let frame = SKShapeNode()
            let fp = CGMutablePath()
            fp.move(to: layout.point(Vec2(-Arena.goalHalfWidth, Arena.halfLength * sign)))
            fp.addLine(to: layout.point(Vec2(-Arena.goalHalfWidth, (Arena.halfLength + Arena.goalDepth) * sign)))
            fp.addLine(to: layout.point(Vec2(Arena.goalHalfWidth, (Arena.halfLength + Arena.goalDepth) * sign)))
            fp.addLine(to: layout.point(Vec2(Arena.goalHalfWidth, Arena.halfLength * sign)))
            frame.path = fp
            frame.strokeColor = .white
            frame.lineWidth = layout.length(0.5)
            frame.lineCap = .round
            frame.zPosition = 3
            goalLayer.addChild(frame)
            for sx in [-1.0, 1.0] {
                let post = SKShapeNode(circleOfRadius: layout.length(Arena.postRadius))
                post.fillColor = .white
                post.strokeColor = UIColor(white: 0.2, alpha: 0.8)
                post.lineWidth = 1
                post.position = layout.point(Vec2(Arena.goalHalfWidth * sx, Arena.halfLength * sign))
                post.zPosition = 4
                goalLayer.addChild(post)
            }
        }
    }

    // MARK: Frame loop

    override func update(_ currentTime: TimeInterval) {
        let dt = lastTime == 0 ? 1.0 / 60 : currentTime - lastTime
        lastTime = currentTime
        controller.reduceMotion = reduceMotion
        controller.advance(dt)
        render(dt: max(dt, 1.0 / 240))
    }

    private func render(dt: Double) {
        // A pull held while the turn ran out, a pause or a goal is dropped, so no aim band hangs on.
        if let pull, !controller.canPlayerFlick(pull.capID) { self.pull = nil }
        let frames = controller.renderFrame()
        var seen = Set<String>()
        let pulsing = controller.isHumanTurn && pull == nil
        for f in frames {
            let key = f.nodeKey
            seen.insert(key)
            let node = discNodes[key] ?? makeNode(for: f)
            let p = layout.point(f.pos)
            let previous = lastRendered[key] ?? p
            let speed = hypot(p.x - previous.x, p.y - previous.y) / CGFloat(dt) / layout.scale
            lastRendered[key] = p
            node.position = p
            node.body.zRotation = CGFloat(f.angle)
            node.setTrail(speed: Double(speed), surface: controller.surface, reduceMotion: reduceMotion)
            node.setHighlighted(pulsing && f.kind == .cap && controller.canPlayerFlick(f.id))
            if let pull, pull.capID == f.id {
                let power = pullPower(pull)
                if power > 0.9 && !reduceMotion {
                    node.body.position = CGPoint(x: CGFloat.random(in: -1...1) * 1.2, y: CGFloat.random(in: -1...1) * 1.2)
                } else {
                    node.body.position = .zero
                }
            } else {
                node.body.position = .zero
            }
        }
        for (key, node) in discNodes where !seen.contains(key) {
            node.removeFromParent()
            discNodes[key] = nil
            lastRendered[key] = nil
        }
        renderAim(frames)
        renderKeeperHint(frames)
    }

    private func makeNode(for f: DiscFrame) -> DiscNode {
        let node: DiscNode
        if f.kind == .ball {
            node = DiscNode(ballDiameter: layout.length(Disc.ballRadius * 2), shadow: MatchScene.shadowTexture)
        } else {
            let side = f.side ?? .home
            let team = controller.team(for: side)
            node = DiscNode(capDesign: controller.design(for: side), diameter: layout.length(Disc.capRadius * 2),
                            ring: Palette.uiHex(team.primary), keeper: f.isKeeper, shadow: MatchScene.shadowTexture,
                            trailTexture: MatchScene.sparkTexture, target: world)
        }
        node.zPosition = f.kind == .ball ? 12 : 10
        world.addChild(node)
        discNodes[f.nodeKey] = node
        return node
    }

    private func pullPower(_ pull: Pull) -> Double {
        guard let disc = controller.world.disc(pull.capID) else { return 0 }
        let origin = layout.point(disc.pos)
        let d = hypot(pull.current.x - origin.x, pull.current.y - origin.y)
        return Double(min(1, d / fullPowerDistance))
    }

    private func renderAim(_ frames: [DiscFrame]) {
        var capID: Int?
        var bandEnd: CGPoint?
        var power = 0.0
        if let pull, let disc = controller.world.disc(pull.capID) {
            capID = pull.capID
            power = pullPower(pull)
            let origin = layout.point(disc.pos)
            let dx = pull.current.x - origin.x, dy = pull.current.y - origin.y
            let len = max(1, hypot(dx, dy))
            let clamped = min(len, fullPowerDistance)
            bandEnd = CGPoint(x: origin.x + dx / len * clamped, y: origin.y + dy / len * clamped)
        } else if let preview = controller.pullPreview, let disc = controller.world.disc(preview.capID) {
            capID = preview.capID
            power = preview.power
            let origin = layout.point(disc.pos)
            let back = -preview.direction.normalized
            let length = CGFloat(power) * fullPowerDistance
            bandEnd = CGPoint(x: origin.x + CGFloat(back.x) * length, y: origin.y + CGFloat(back.y) * length)
        }
        guard let capID, let end = bandEnd, let disc = controller.world.disc(capID), power > 0.02 else {
            band.isHidden = true
            gateLine.isHidden = true
            aimDots.forEach { $0.isHidden = true }
            hideGuide()
            return
        }
        let origin = layout.point(disc.pos)
        let path = CGMutablePath()
        path.move(to: origin)
        path.addLine(to: end)
        band.path = path
        band.isHidden = false
        band.lineWidth = 2 + CGFloat(power) * 6
        band.strokeColor = MatchScene.powerColor(power)
        band.glowWidth = power > 0.85 ? 2 : 0

        let dir = CGVector(dx: origin.x - end.x, dy: origin.y - end.y)
        let dlen = max(1, hypot(dir.dx, dir.dy))
        let unit = CGVector(dx: dir.dx / dlen, dy: dir.dy / dlen)
        // A person aiming with the guide on sees where the flick will go; the rival only shows a short line.
        let guide = pull != nil && showsAimLine
            ? controller.prediction(for: capID, direction: Vec2(Double(unit.dx), Double(unit.dy)), power: power)
            : nil
        if let guide { renderGuide(guide, power: power) } else { hideGuide() }
        let showDots = guide == nil && (showsAimLine || controller.pullPreview != nil)
        let reach = layout.length(Disc.capRadius) + CGFloat(power) * layout.length(16)
        for (i, dot) in aimDots.enumerated() {
            let t = CGFloat(i + 1) / CGFloat(aimDots.count)
            dot.isHidden = !showDots
            dot.position = CGPoint(x: origin.x + unit.dx * reach * t, y: origin.y + unit.dy * reach * t)
            dot.alpha = 1 - t * 0.7
            dot.setScale(layout.scale / 4)
        }
        if let gate = controller.classicGate(for: capID) {
            let gp = CGMutablePath()
            gp.move(to: layout.point(gate.0))
            gp.addLine(to: layout.point(gate.1))
            gateLine.path = gp.copy(dashingWithPhase: 0, lengths: [6, 5])
            gateLine.lineWidth = 2
            gateLine.isHidden = false
        } else {
            gateLine.isHidden = true
        }
    }

    private func renderGuide(_ g: FlickPrediction, power: Double) {
        let color = MatchScene.powerColor(power)
        let path = CGMutablePath()
        if let first = g.capPath.first {
            path.move(to: layout.point(first))
            for p in g.capPath.dropFirst() { path.addLine(to: layout.point(p)) }
        }
        let dash = max(3, layout.length(0.9))
        trajectory.path = path.copy(dashingWithPhase: 0, lengths: [dash, dash * 0.8])
        trajectory.strokeColor = color.withAlphaComponent(0.8)
        trajectory.lineWidth = max(1.5, layout.length(0.35))
        trajectory.isHidden = g.capPath.count < 2
        if let contact = g.contact {
            let r = layout.length(Disc.capRadius)
            contactGhost.path = CGPath(ellipseIn: CGRect(x: -r, y: -r, width: r * 2, height: r * 2), transform: nil)
            contactGhost.position = layout.point(contact)
            contactGhost.strokeColor = UIColor(white: 1, alpha: 0.7)
            contactGhost.fillColor = UIColor(white: 1, alpha: 0.12)
            contactGhost.lineWidth = max(1, layout.length(0.25))
            contactGhost.isHidden = false
        } else {
            contactGhost.isHidden = true
        }
        if g.struckPath.count >= 2 {
            let sp = CGMutablePath()
            sp.move(to: layout.point(g.struckPath[0]))
            for p in g.struckPath.dropFirst() { sp.addLine(to: layout.point(p)) }
            // An arrowhead shows which way the piece that was hit goes.
            let a = layout.point(g.struckPath[g.struckPath.count - 2]), b = layout.point(g.struckPath[g.struckPath.count - 1])
            let ang = atan2(b.y - a.y, b.x - a.x), head = max(5, layout.length(1.3))
            sp.move(to: CGPoint(x: b.x - head * cos(ang - 0.5), y: b.y - head * sin(ang - 0.5)))
            sp.addLine(to: b)
            sp.addLine(to: CGPoint(x: b.x - head * cos(ang + 0.5), y: b.y - head * sin(ang + 0.5)))
            struckLine.path = sp
            struckLine.strokeColor = UIColor(white: 1, alpha: 0.75)
            struckLine.lineWidth = max(1.5, layout.length(0.3))
            struckLine.lineJoin = .round
            struckLine.isHidden = false
        } else {
            struckLine.isHidden = true
        }
    }

    private func hideGuide() {
        trajectory.isHidden = true
        contactGhost.isHidden = true
        struckLine.isHidden = true
    }

    private func renderKeeperHint(_ frames: [DiscFrame]) {
        guard controller.canPlaceKeeper, let keeper = frames.first(where: { $0.isKeeper }) else {
            keeperHint.isHidden = true
            keeperHint.removeAllActions()
            return
        }
        let p = layout.point(keeper.pos)
        keeperHint.position = CGPoint(x: p.x, y: p.y - layout.length(5.5))
        if keeperHint.isHidden {
            keeperHint.isHidden = false
            if !reduceMotion {
                keeperHint.run(.repeatForever(.sequence([.fadeAlpha(to: 0.35, duration: 0.5), .fadeAlpha(to: 1, duration: 0.5)])))
            }
        }
    }

    static func powerColor(_ power: Double) -> UIColor {
        let p = CGFloat(power.clamped(0, 1))
        if p < 0.5 {
            return UIColor(red: 0.3 + p * 1.3, green: 0.82, blue: 0.3, alpha: 1)
        }
        return UIColor(red: 0.96, green: 0.82 - (p - 0.5) * 1.3, blue: 0.2, alpha: 1)
    }

    // MARK: Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, pull == nil, keeperTouch == nil else { return }
        let p = touch.location(in: self)
        if controller.canPlaceKeeper {
            keeperTouch = touch
            controller.placeKeeper(x: layout.vec(p).x)
            return
        }
        guard controller.isHumanTurn else { return }
        let target = layout.vec(p)
        let reach = max(Disc.capRadius * 2.2, Double(30 / layout.scale))
        let candidate = controller.world.discs
            .filter { $0.kind == .cap && controller.canPlayerFlick($0.id) }
            .map { ($0, $0.pos.distance(to: target)) }
            .filter { $0.1 <= reach }
            .min { $0.1 < $1.1 }
        if let (disc, _) = candidate {
            pull = Pull(touch: touch, capID: disc.id, current: p)
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let keeperTouch, touches.contains(keeperTouch) {
            controller.placeKeeper(x: layout.vec(keeperTouch.location(in: self)).x)
            return
        }
        guard var pull, touches.contains(pull.touch) else { return }
        pull.current = pull.touch.location(in: self)
        let step = Int(pullPower(pull) * 10)
        if step != pull.lastStep {
            if step > pull.lastStep { controller.tensionTick(Double(step) / 10) }
            pull.lastStep = step
        }
        self.pull = pull
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let keeperTouch, touches.contains(keeperTouch) {
            self.keeperTouch = nil
            return
        }
        guard let pull, touches.contains(pull.touch) else { return }
        self.pull = nil
        guard let disc = controller.world.disc(pull.capID) else { return }
        let origin = layout.point(disc.pos)
        let dx = pull.current.x - origin.x, dy = pull.current.y - origin.y
        // A short pull cancels without spending the turn.
        guard hypot(dx, dy) >= 14 else { return }
        controller.playerFlick(pull.capID, direction: Vec2(Double(-dx), Double(-dy)), power: pullPower(pull))
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        pull = nil
        keeperTouch = nil
    }

    // MARK: Effects

    func sparks(at point: Vec2, strength: Double) {
        let e = SKEmitterNode()
        e.particleTexture = MatchScene.sparkTexture
        e.numParticlesToEmit = Int(8 + strength / 8)
        e.particleBirthRate = 2_000
        e.particleLifetime = 0.28
        e.particleLifetimeRange = 0.1
        e.emissionAngleRange = .pi * 2
        e.particleSpeed = 120
        e.particleSpeedRange = 80
        e.particleAlphaSpeed = -3.5
        e.particleScale = 0.35
        e.particleScaleRange = 0.2
        e.particleScaleSpeed = -1
        e.particleColor = UIColor(red: 1, green: 0.85, blue: 0.45, alpha: 1)
        e.particleColorBlendFactor = 1
        e.particleBlendMode = .add
        e.position = layout.point(point)
        e.zPosition = 30
        world.addChild(e)
        e.run(.sequence([.wait(forDuration: 0.8), .removeFromParent()]))
    }

    func dust(at point: Vec2) {
        let e = SKEmitterNode()
        e.particleTexture = MatchScene.sparkTexture
        e.numParticlesToEmit = 10
        e.particleBirthRate = 400
        e.particleLifetime = 0.9
        e.emissionAngleRange = .pi * 2
        e.particleSpeed = 22
        e.particleSpeedRange = 14
        e.particleAlpha = 0.45
        e.particleAlphaSpeed = -0.5
        e.particleScale = 1.2
        e.particleScaleSpeed = 1.4
        e.particleColor = UIColor(red: 0.72, green: 0.66, blue: 0.56, alpha: 1)
        e.particleColorBlendFactor = 1
        e.position = layout.point(point)
        e.zPosition = 8
        world.addChild(e)
        e.run(.sequence([.wait(forDuration: 1.4), .removeFromParent()]))
    }

    func shake(_ amount: Double) {
        guard !reduceMotion else { return }
        let base = CGPoint(x: size.width / 2, y: size.height / 2)
        let m = CGFloat(amount) * 7
        var actions: [SKAction] = []
        for i in 0..<6 {
            let f = m * CGFloat(6 - i) / 6
            actions.append(.move(to: CGPoint(x: base.x + .random(in: -f...f), y: base.y + .random(in: -f...f)), duration: 0.035))
        }
        actions.append(.move(to: base, duration: 0.05))
        cameraNode.removeAction(forKey: "shake")
        cameraNode.run(.sequence(actions), withKey: "shake")
    }

    func celebrate(goal: GoalOwner, colors: [UInt32]) {
        if let net = nets[goal] {
            net.removeAllActions()
            net.setScale(1)
            let bulge = SKAction.sequence([
                .group([.scaleY(to: 1.35, duration: 0.12), .scaleX(to: 1.06, duration: 0.12)]),
                .group([.scaleY(to: 0.9, duration: 0.16), .scaleX(to: 0.98, duration: 0.16)]),
                .group([.scaleY(to: 1.12, duration: 0.16), .scaleX(to: 1.02, duration: 0.16)]),
                .group([.scaleY(to: 1, duration: 0.2), .scaleX(to: 1, duration: 0.2)]),
            ])
            bulge.timingMode = .easeOut
            net.run(reduceMotion ? .sequence([.fadeAlpha(to: 0.3, duration: 0.15), .fadeAlpha(to: 1, duration: 0.3)]) : bulge)
        }
        guard !reduceMotion else { return }
        let sign: Double = goal == .away ? 1 : -1
        let origin = layout.point(Vec2(0, (Arena.halfLength - 6) * sign))
        for (i, hex) in (colors + [0xFFFFFF]).enumerated() {
            let e = SKEmitterNode()
            e.particleTexture = MatchScene.confettiTexture
            e.numParticlesToEmit = 60
            e.particleBirthRate = 600
            e.particleLifetime = 2.2
            e.particleLifetimeRange = 0.6
            e.emissionAngle = sign > 0 ? -.pi / 2 : .pi / 2
            e.emissionAngleRange = .pi * 1.4
            e.particleSpeed = 260
            e.particleSpeedRange = 120
            e.yAcceleration = -260
            e.particleRotationRange = .pi * 2
            e.particleRotationSpeed = 6
            e.particleScale = 0.9
            e.particleScaleRange = 0.4
            e.particleAlphaSpeed = -0.35
            e.particleColor = Palette.uiHex(hex)
            e.particleColorBlendFactor = 1
            e.position = CGPoint(x: origin.x + CGFloat(i - 1) * layout.length(6), y: origin.y)
            e.zPosition = 40
            world.addChild(e)
            e.run(.sequence([.wait(forDuration: 3.2), .removeFromParent()]))
        }
    }

    // MARK: Textures

    /// A soft round dot: white for particles (tinted by their colour), black for shadows.
    private static func dotTexture(size: CGFloat, white: Bool, alpha: CGFloat = 1) -> SKTexture {
        let image = UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { r in
            let tone: CGFloat = white ? 1 : 0
            let colors = [UIColor(white: tone, alpha: alpha).cgColor, UIColor(white: tone, alpha: 0).cgColor]
            if let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors as CFArray, locations: [0, 1]) {
                r.cgContext.drawRadialGradient(g, startCenter: CGPoint(x: size / 2, y: size / 2), startRadius: 0,
                                               endCenter: CGPoint(x: size / 2, y: size / 2), endRadius: size / 2, options: [])
            }
        }
        return SKTexture(image: image)
    }

    private static func confettiPiece() -> SKTexture {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 6, height: 10)).image { r in
            r.cgContext.setFillColor(UIColor.white.cgColor)
            r.cgContext.fill(CGRect(x: 0, y: 0, width: 6, height: 10))
        }
        return SKTexture(image: image)
    }
}

/// One cap or the ball: a shadow that stays put, a team ring and a body that spins.
private final class DiscNode: SKNode {
    let body: SKSpriteNode
    private let shadow: SKSpriteNode
    private var ring: SKShapeNode?
    private var trail: SKEmitterNode?
    private var highlighted = false

    init(capDesign: CapDesign, diameter: CGFloat, ring color: UIColor, keeper: Bool, shadow texture: SKTexture,
         trailTexture: SKTexture, target: SKNode) {
        body = SKSpriteNode(texture: SKTexture(image: CapImages.cap(capDesign, size: diameter)),
                            size: CGSize(width: diameter, height: diameter))
        shadow = SKSpriteNode(texture: texture, size: CGSize(width: diameter * 1.25, height: diameter * 1.1))
        super.init()
        shadow.position = CGPoint(x: diameter * 0.1, y: -diameter * 0.16)
        shadow.alpha = 0.5
        addChild(shadow)
        let r = SKShapeNode(circleOfRadius: diameter * 0.56)
        r.strokeColor = color
        r.fillColor = .clear
        r.lineWidth = max(2, diameter * 0.07)
        if keeper, let path = r.path?.copy(dashingWithPhase: 0, lengths: [diameter * 0.18, diameter * 0.1]) {
            r.path = path
        }
        addChild(r)
        ring = r
        addChild(body)
        let t = SKEmitterNode()
        t.particleTexture = trailTexture
        t.particleBirthRate = 0
        t.particleLifetime = 0.35
        t.particleAlpha = 0.5
        t.particleAlphaSpeed = -1.5
        t.particleScale = diameter / 18
        t.particleScaleSpeed = -diameter / 14
        t.particleColor = color
        t.particleColorBlendFactor = 1
        t.zPosition = -1
        t.targetNode = target
        addChild(t)
        trail = t
    }

    init(ballDiameter: CGFloat, shadow texture: SKTexture) {
        body = SKSpriteNode(texture: SKTexture(image: CapImages.ball(size: ballDiameter)),
                            size: CGSize(width: ballDiameter, height: ballDiameter))
        shadow = SKSpriteNode(texture: texture, size: CGSize(width: ballDiameter * 1.3, height: ballDiameter * 1.15))
        super.init()
        shadow.position = CGPoint(x: ballDiameter * 0.12, y: -ballDiameter * 0.2)
        shadow.alpha = 0.55
        addChild(shadow)
        addChild(body)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) { nil }

    func setTrail(speed: Double, surface: Surface, reduceMotion: Bool) {
        guard let trail else { return }
        trail.particleBirthRate = reduceMotion || speed < 40 ? 0 : CGFloat(min(160, speed * 1.2))
        if surface == .schoolyard {
            trail.particleColor = UIColor(red: 0.75, green: 0.7, blue: 0.62, alpha: 1)
        }
    }

    func setHighlighted(_ on: Bool) {
        guard on != highlighted, let ring else { return }
        highlighted = on
        ring.removeAction(forKey: "pulse")
        if on {
            ring.run(.repeatForever(.sequence([.scale(to: 1.12, duration: 0.5), .scale(to: 1, duration: 0.5)])), withKey: "pulse")
            ring.glowWidth = 2
        } else {
            ring.setScale(1)
            ring.glowWidth = 0
        }
    }
}
