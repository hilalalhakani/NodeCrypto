//
//  SwiftUIView.swift
//
//
//  Created by Hilal Hakkani on 15/06/2024.
//

import StyleGuide
import SwiftUI

struct ProfileTextField: View {
    let title: LocalizedStringKey
    @Binding var text: String
    var textFieldHeight: CGFloat = 48
    var overlayImageName: String? = nil

    var body: some View {

        VStack(alignment: .leading, spacing: 12) {
            Text(title, bundle: .module)
                .foregroundStyle(Color.neutral5)
                .font(.custom(FontName.poppinsBold.rawValue, size: 12))
                .frame(maxWidth: .infinity, alignment: .leading)
            TextField("", text: $text, prompt: Text(title, bundle: .module), axis: .vertical)
                .accessibilityLabel(Text(title, bundle: .module))
                .lineLimit(textFieldHeight > 48 ? 2...3 : 1...1)
                .padding(.leading, 16)
                .padding(.trailing, overlayImageName == nil ? 16 : 44)
                .frame(height: textFieldHeight)
                .background(Color.neutral8)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .font(.custom(FontName.poppinsRegular.rawValue, size: 14))
                .textFieldStyle(.plain)
                .overlay(alignment: .trailing) {
                    if let overlayImageName {
                        Image(overlayImageName, bundle: .module)
                            .frame(width: 16, height: 16)
                            .padding(.trailing, 16)
                            .accessibilityHidden(true)
                    }
                }
                .frame(maxWidth: .infinity)
        }
    }
}

#Preview {
    ProfileTextField(title: "DISPLAY NAME", text: .constant(""))
}
