import SwiftUI

/// Springy press feedback shared by every tappable card and button.
struct SpringPress: ButtonStyle {
    var scale: CGFloat = 0.95

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.55), value: configuration.isPressed)
    }
}

struct PrimaryButton: View {
    @Environment(AppModel.self) private var app
    let title: String
    var subtitle: String?
    var systemImage: String?
    var action: () -> Void

    var body: some View {
        Button {
            app.tap()
            action()
        } label: {
            HStack(spacing: 12) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.rounded(.title2))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.rounded(.title2))
                    if let subtitle {
                        Text(subtitle)
                            .font(.rounded(.caption, weight: .semibold))
                            .opacity(0.85)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.rounded(.headline))
            }
            .foregroundStyle(Palette.onAccent)
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(LinearGradient(colors: [Palette.accent, Palette.accent.opacity(0.82)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .shadow(color: Palette.accent.opacity(0.35), radius: 12, y: 6)
            )
        }
        .buttonStyle(SpringPress())
    }
}

struct CardBackground: ViewModifier {
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Palette.card)
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Palette.cardStroke, lineWidth: 1))
                    .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
            )
    }
}

extension View {
    func card(padding: CGFloat = 16) -> some View { modifier(CardBackground(padding: padding)) }

    /// Fades and lifts a view in, one after another by `index`.
    func staggeredEntrance(_ index: Int, visible: Bool, reduceMotion: Bool) -> some View {
        self
            .opacity(visible ? 1 : 0)
            .offset(y: visible || reduceMotion ? 0 : 24)
            .animation(reduceMotion ? .easeOut(duration: 0.2)
                       : .spring(response: 0.55, dampingFraction: 0.8).delay(Double(index) * 0.06),
                       value: visible)
    }
}

struct Tag: View {
    let text: String
    var color: Color = Palette.accent

    var body: some View {
        Text(text)
            .font(.rounded(.caption2, weight: .bold))
            .textCase(.uppercase)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .foregroundStyle(color)
            .background(Capsule().fill(color.opacity(0.14)))
    }
}

/// A row of selectable chips.
struct ChipPicker<Value: Hashable, Label: View>: View {
    @Environment(AppModel.self) private var app
    let options: [Value]
    @Binding var selection: Value
    @ViewBuilder var label: (Value, Bool) -> Label

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(options, id: \.self) { option in
                    let selected = option == selection
                    Button {
                        app.tap()
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selection = option }
                    } label: {
                        label(option, selected)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .frame(minHeight: 44)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(selected ? Palette.accent.opacity(0.16) : Palette.card)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(selected ? Palette.accent : Palette.cardStroke, lineWidth: selected ? 2 : 1)
                            )
                    }
                    .buttonStyle(SpringPress(scale: 0.93))
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 4)
        }
    }
}

struct SectionTitle: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.rounded(.headline, weight: .bold))
            .foregroundStyle(Palette.muted)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// One digit of an old flip scoreboard: the card turns over when the value changes.
struct FlipDigit: View {
    let value: Int
    var size: CGFloat = 40
    @State private var shown = 0
    @State private var flipping = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.16, style: .continuous)
                .fill(LinearGradient(colors: [Color(white: 0.16), Color(white: 0.08)], startPoint: .top, endPoint: .bottom))
            Text("\(shown)")
                .font(.system(size: size * 0.78, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
            Rectangle()
                .fill(Color.black.opacity(0.55))
                .frame(height: 1)
        }
        .frame(width: size * 0.78, height: size)
        .rotation3DEffect(.degrees(flipping ? -90 : 0), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
        .onAppear { shown = value }
        .onChange(of: value) { _, newValue in
            guard !reduceMotion else {
                shown = newValue
                return
            }
            withAnimation(.easeIn(duration: 0.14)) { flipping = true } completion: {
                shown = newValue
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { flipping = false }
            }
        }
    }
}

struct ScreenBackground: View {
    var body: some View {
        ZStack {
            Palette.background
            RadialGradient(colors: [Palette.accent.opacity(0.10), .clear], center: .topTrailing, startRadius: 10, endRadius: 520)
            RadialGradient(colors: [Palette.grass.opacity(0.08), .clear], center: .bottomLeading, startRadius: 10, endRadius: 480)
        }
        .ignoresSafeArea()
    }
}

/// Mini pitch showing a formation, used in the setup screen.
struct FormationThumbnail: View {
    let formation: Formation
    var color: Color = Palette.accent

    var body: some View {
        Canvas { ctx, size in
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: 2, dy: 2)
            ctx.fill(Path(roundedRect: rect, cornerRadius: 6), with: .color(Palette.grass.opacity(0.85)))
            var lines = Path()
            lines.move(to: CGPoint(x: rect.minX, y: rect.midY))
            lines.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            lines.addEllipse(in: CGRect(x: rect.midX - 7, y: rect.midY - 7, width: 14, height: 14))
            lines.addRoundedRect(in: rect, cornerSize: CGSize(width: 6, height: 6))
            ctx.stroke(lines, with: .color(.white.opacity(0.7)), lineWidth: 1)
            for p in formation.homePositions {
                let x = rect.midX + CGFloat(p.x / (Arena.halfWidth * 2)) * rect.width
                let y = rect.midY - CGFloat(p.y / (Arena.halfLength * 2)) * rect.height
                ctx.fill(Path(ellipseIn: CGRect(x: x - 4, y: y - 4, width: 8, height: 8)), with: .color(color))
                ctx.stroke(Path(ellipseIn: CGRect(x: x - 4, y: y - 4, width: 8, height: 8)), with: .color(.white), lineWidth: 1)
            }
        }
        .frame(width: 54, height: 70)
        .accessibilityHidden(true)
    }
}

/// The app's logo, shaped like its icon.
struct AppLogo: View {
    var size: CGFloat

    var body: some View {
        Image("Logo")
            .resizable()
            .interpolation(.high)
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.225, style: .continuous)
                    .strokeBorder(.white.opacity(0.18), lineWidth: max(1, size / 120))
            )
            .shadow(color: .black.opacity(0.3), radius: size / 14, y: size / 30)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("iBottleCapSoccer")
            .accessibilityAddTraits(.isImage)
    }
}
