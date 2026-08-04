//
//  PrimaryCard.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 03/01/26.
//

import SwiftUI

struct PrimaryCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(14)
            .background(.thinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
