// TocaBonito/Presentation/Theme/SilhouetteBackground.swift
import SwiftUI

struct SilhouetteBackground: View {
    let color: Color

    var body: some View {
        Image("ronaldinho_silhouette")
            .resizable()
            .renderingMode(.template)
            .foregroundStyle(color)
            .aspectRatio(contentMode: .fit)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .opacity(0.05)
    }
}
