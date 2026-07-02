import SwiftUI

struct BezelView: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 46)
                .stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.35), Color.black.opacity(0.45)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 10
                )

            RoundedRectangle(cornerRadius: 46)
                .stroke(Color.black.opacity(0.65), lineWidth: 3)
                .blur(radius: 2)
                .padding(6)
        }
    }
}
