import SwiftUI
import UIKit

enum AssetContentMode {
    case cover
    case contain
    case fill
}

struct SafeAssetImage: View {
    let name: String
    var mode: AssetContentMode = .cover
    var cornerRadius: CGFloat = 0

    var body: some View {
        GeometryReader { proxy in
            if let image = UIImage(named: name) {
                configuredImage(image)
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            } else {
                fallback
                    .frame(width: proxy.size.width, height: proxy.size.height)
            }
        }
        .accessibilityLabel("Image placeholder for \(name.replacingOccurrences(of: "_", with: " "))")
    }

    @ViewBuilder
    private func configuredImage(_ image: UIImage) -> some View {
        switch mode {
        case .cover:
            Image(uiImage: image).resizable().scaledToFill()
        case .contain:
            Image(uiImage: image).resizable().scaledToFit()
        case .fill:
            Image(uiImage: image).resizable()
        }
    }

    private var fallback: some View {
        ZStack {
            LinearGradient(
                colors: [Color.cyan.opacity(0.45), Color.blue.opacity(0.65)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: "water.waves")
                .font(.system(size: 42))
                .foregroundStyle(.white.opacity(0.55))
            Text(name)
                .font(.caption2.monospaced())
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .padding(8)
                .background(.black.opacity(0.38), in: RoundedRectangle(cornerRadius: 8))
                .padding(12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(.white.opacity(0.75), style: StrokeStyle(lineWidth: 1, dash: [5]))
        }
    }
}

struct ScreenBackground: View {
    let assetName: String
    var fallbackColors: [Color] = [Color(red: 0.04, green: 0.38, blue: 0.66), Color(red: 0.00, green: 0.17, blue: 0.42)]

    var body: some View {
        ZStack {
            LinearGradient(colors: fallbackColors, startPoint: .top, endPoint: .bottom)
            if UIImage(named: assetName) != nil {
                SafeAssetImage(name: assetName, mode: .cover)
            } else {
                Image(systemName: "water.waves")
                    .font(.system(size: 220))
                    .foregroundStyle(.white.opacity(0.04))
            }
        }
        .ignoresSafeArea()
    }
}

struct AppCard<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(padding)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(.white.opacity(0.5))
            }
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var colors: [Color] = [.cyan, .teal]

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(
                LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing)
                    .opacity(configuration.isPressed ? 0.75 : 1),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

struct MetricTile: View {
    let icon: String
    let value: String
    let label: String
    var tint: Color = .cyan

    var body: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(tint)
                Text(value)
                    .font(.title2.monospaced())
                    .foregroundStyle(tint == .red ? .red : .primary)
                    .minimumScaleFactor(0.7)
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 90, alignment: .leading)
        }
    }
}

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 52))
                .foregroundStyle(.white.opacity(0.75))
            Text(title)
                .font(.title3.bold())
                .foregroundStyle(.white)
            Text(message)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.85))
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }
}

extension Double {
    var currencyText: String {
        formatted(.currency(code: "USD").precision(.fractionLength(2)))
    }

    var signedCurrencyText: String {
        let prefix = self > 0 ? "+" : ""
        return prefix + currencyText
    }

    var percentText: String {
        formatted(.number.sign(strategy: .always()).precision(.fractionLength(1))) + "%"
    }
}

extension TimeInterval {
    var shortDurationText: String {
        let totalMinutes = max(0, Int(self) / 60)
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        return hours > 0 ? "\(hours)h \(minutes)m" : "\(minutes)m"
    }

    var timerText: String {
        let total = max(0, Int(self))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
