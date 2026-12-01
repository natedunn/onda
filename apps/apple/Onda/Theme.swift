import SwiftUI
import UIKit

/// Onda's paper/ink palette, matching apps/web/src/styles/app.css.
enum OndaTheme {
  static let paper = dynamic(light: 0xFBFAF6, dark: 0x121211)
  static let paper2 = dynamic(light: 0xF2F0EA, dark: 0x1B1B19)
  static let ink = dynamic(light: 0x151513, dark: 0xECEBE5)
  static let muted = dynamic(light: 0x6D6B65, dark: 0x8F8D85)
  static let rule = dynamic(light: 0xDCD8CE, dark: 0x2E2D2A)
  static let link = dynamic(light: 0x1D3FD8, dark: 0x93A9FF)
  static let danger = dynamic(light: 0xC22A1D, dark: 0xFF7A6B)

  private static func dynamic(light: UInt32, dark: UInt32) -> Color {
    Color(
      UIColor { traits in
        let hex = traits.userInterfaceStyle == .dark ? dark : light
        return UIColor(
          red: CGFloat((hex >> 16) & 0xFF) / 255,
          green: CGFloat((hex >> 8) & 0xFF) / 255,
          blue: CGFloat(hex & 0xFF) / 255,
          alpha: 1
        )
      }
    )
  }
}
