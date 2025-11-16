//
//  DetailRow.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import SwiftUI

struct DetailRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
        }
    }
}

#Preview {
    VStack(spacing: 12) {
        DetailRow(label: "Type", value: "Tomatoes")
        DetailRow(label: "Quantity", value: "500 kg")
        DetailRow(label: "Price per kg", value: "KES 85")
    }
    .padding()
}
