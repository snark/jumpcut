//
//  BezelAppearance.swift
//  Jumpcut
//
//  Created by Steve Cook on 12/29/26.
//

import Cocoa

public struct BezelAppearance {
    let bezelSize: CGSize
    let outletSize: CGSize
    let secondaryOutletSize: CGSize?
    let windowAlpha: Double
    let windowAttributes: AppearanceAttributes
    let mainOutletAttributes: AppearanceAttributes
    let secondaryOutletAttributes: AppearanceAttributes?
    let outletFontColor: NSColor
}

public struct AppearanceAttributes {
    let backgroundColor: NSColor
    let borderWidth: Double
    let borderColor: NSColor
    let cornerRadius: Double
}

extension BezelAppearance {
    static let standard = BezelAppearance(
        bezelSize: CGSize(width: 325, height: 325),
        outletSize: CGSize(width: 300, height: 200),
        secondaryOutletSize: CGSize(width: 36, height: 30),
        windowAlpha: 0.8,
        windowAttributes: AppearanceAttributes(
            backgroundColor: NSColor.init(calibratedWhite: 0.1, alpha: 0.6),
            borderWidth: 0.0,
            borderColor: .clear,
            cornerRadius: 25.0
        ),
        mainOutletAttributes: AppearanceAttributes(
            backgroundColor: NSColor.init(calibratedWhite: 0.1, alpha: 0.9),
            borderWidth: 1.0,
            borderColor: .black,
            cornerRadius: 12.0
        ),
        secondaryOutletAttributes: AppearanceAttributes(
            backgroundColor: NSColor.init(calibratedWhite: 0.1, alpha: 0.9),
            borderWidth: 1.0,
            borderColor: .black,
            cornerRadius: 12.0
        ),
        outletFontColor: .white
    )
}
