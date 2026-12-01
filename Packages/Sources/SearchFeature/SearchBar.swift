//
//  SearchBar.swift
//  Main
//
//  Created by Hilal Hakkani on 23/02/2025.
//

import StyleGuide
import SwiftUI

struct SearchBar: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var searchText: String
    let onSubmit: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            searchField
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Text("Cancel", bundle: .module)
                        .foregroundStyle(Color.neutral2)
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: searchText.isEmpty)
    }

    private var searchField: some View {
        HStack {
            TextField(text: $searchText) {
                Text("Search anything", bundle: .module)
            }
            .textFieldStyle(.plain)
            .submitLabel(.search)
            .onSubmit(onSubmit)

            Image(systemName: "magnifyingglass")
                .foregroundColor(.gray)
        }
        .padding(10)
        .overlay(
            Capsule()
                .stroke(searchText.isEmpty ? Color.neutral6 : Color.primary1, lineWidth: 2)
        )
    }
}

#Preview {
    VStack(spacing: 20) {
        SearchBar(searchText: .constant(""), onSubmit: {})
        SearchBar(searchText: .constant("Bitcoin"), onSubmit: {})
    }
    .padding()
}
