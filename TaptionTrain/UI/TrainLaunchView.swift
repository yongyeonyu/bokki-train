import SwiftUI

struct TrainLaunchView: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.91, green: 0.94, blue: 1), .white],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(Color.indigo)
                        .frame(width: 118, height: 118)
                        .shadow(color: .indigo.opacity(0.24), radius: 18, y: 10)
                    Image(systemName: "tram.fill")
                        .font(.system(size: 58, weight: .semibold))
                        .foregroundStyle(.white)
                        .symbolEffect(.bounce, value: true)
                }
                .accessibilityHidden(true)

                VStack(spacing: 5) {
                    Text("Taption Train")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                    Text("전국 철도를 한눈에")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Taption Train 시작")
            .accessibilityIdentifier("launch.trainLogo")
        }
    }
}
