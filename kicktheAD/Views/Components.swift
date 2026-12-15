//
//  Components.swift
//  kicktheAD
//
//  Reusable UI components styled after the macOS dark-mode card design with Liquid Glass polish.
//

import SwiftUI

enum KickTheme {
    static let brandRed = Color(red: 1.0, green: 0.08, blue: 0.12)
    static let toggleGreen = Color(red: 0.20, green: 0.78, blue: 0.35)
    static let windowBackground = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1.0)
            : NSColor.windowBackgroundColor
    })
    static let cardBackground = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor(red: 0.16, green: 0.16, blue: 0.17, alpha: 1.0)
            : NSColor.controlBackgroundColor
    })
    static let cardBorder = Color.primary.opacity(0.08)
    static let dividerColor = Color.primary.opacity(0.08)
    static let maxContentWidth: CGFloat = 680
}

// MARK: - Rounded-Square Icon Badge

struct IconBadge: View {
    let color: Color
    var symbolName: String?
    var text: String?
    var size: CGFloat = 28

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                .fill(color)
                .frame(width: size, height: size)

            if let text {
                Text(text)
                    .font(.system(size: size * 0.44, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            } else if let symbolName {
                Image(systemName: symbolName)
                    .font(.system(size: size * 0.50, weight: .semibold))
                    .foregroundStyle(.white)
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Flag Badge

struct FlagBadge: View {
    let flag: String
    var size: CGFloat = 28

    var body: some View {
        Text(flag)
            .font(.system(size: size * 0.82))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

// MARK: - Grouped Settings Card

struct SettingsCard<Content: View>: View {
    let title: String?
    @ViewBuilder let content: Content

    init(_ title: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.primary.opacity(0.92))
                    .padding(.horizontal, 4)
            }

            VStack(spacing: 0) {
                content
            }
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(KickTheme.cardBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(KickTheme.cardBorder, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }
}

// MARK: - Toggle Row

struct ToggleSettingRow: View {
    let title: String
    let subtitle: String?
    let color: Color
    var symbolName: String?
    var badgeText: String?
    var flag: String?
    @Binding var isOn: Bool
    var showDivider: Bool = false
    var isDisabled: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                if let flag {
                    FlagBadge(flag: flag)
                } else {
                    IconBadge(color: color, symbolName: symbolName, text: badgeText)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(isDisabled ? .secondary : .primary)

                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer(minLength: 12)

                Toggle("", isOn: $isOn)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .tint(KickTheme.toggleGreen)
                    .disabled(isDisabled)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, subtitle == nil ? 10 : 12)
            .contentShape(Rectangle())

            if showDivider {
                Divider()
                    .background(KickTheme.dividerColor)
                    .padding(.leading, 54)
            }
        }
    }
}

// MARK: - Navigation / Action Row

struct NavigationSettingRow: View {
    let title: String
    var subtitle: String?
    var trailingText: String?
    let color: Color
    var symbolName: String?
    var badgeText: String?
    var showChevron: Bool = true
    var showDivider: Bool = false
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        VStack(spacing: 0) {
            Button(action: action) {
                HStack(spacing: 12) {
                    IconBadge(color: color, symbolName: symbolName, text: badgeText)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(.primary)

                        if let subtitle, !subtitle.isEmpty {
                            Text(subtitle)
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    }

                    Spacer(minLength: 12)

                    if let trailingText {
                        Text(trailingText)
                            .font(.system(size: 12.5))
                            .foregroundStyle(.secondary)
                    }

                    if showChevron {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.tertiary)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, subtitle == nil ? 11 : 12)
                .background(isHovered ? Color.primary.opacity(0.05) : Color.clear)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                isHovered = hovering
            }

            if showDivider {
                Divider()
                    .background(KickTheme.dividerColor)
                    .padding(.leading, 54)
            }
        }
    }
}

// MARK: - Centered Scrollable Page Container

struct SettingsPageScroll<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                content
            }
            .frame(maxWidth: KickTheme.maxContentWidth, alignment: .leading)
            .padding(.horizontal, 28)
            .padding(.vertical, 24)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .background(KickTheme.windowBackground)
    }
}
