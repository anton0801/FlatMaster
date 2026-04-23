import SwiftUI

struct SplashView: View {
    @State private var bubbleScale: CGFloat = 0.3
    @State private var bubbleOpacity: Double = 0
    @State private var ringScale: CGFloat = 0.6
    @State private var ringOpacity: Double = 0
    @State private var titleOpacity: Double = 0
    @State private var subtitleOpacity: Double = 0
    @State private var particles: [SplashParticle] = SplashParticle.generate(count: 20)
    @State private var particlesVisible = false
    @State private var glowPulse = false
    
    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            
            // Particles
            ForEach(particles) { p in
                Circle()
                    .fill(p.isGreen ? Color.accentGreen : Color.accentBlue)
                    .frame(width: p.size, height: p.size)
                    .offset(x: p.x, y: p.y)
                    .opacity(particlesVisible ? p.opacity : 0)
                    .animation(.easeIn(duration: 0.8).delay(p.delay), value: particlesVisible)
            }
            
            VStack(spacing: 24) {
                Spacer()
                
                // Level icon
                ZStack {
                    // Outer glow ring
                    Circle()
                        .stroke(Color.accentGreen.opacity(glowPulse ? 0.5 : 0.2), lineWidth: 1)
                        .frame(width: 160, height: 160)
                        .scaleEffect(glowPulse ? 1.15 : 1.0)
                        .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: glowPulse)
                    
                    // Main ring
                    Circle()
                        .stroke(Color.accentGreen, lineWidth: 3)
                        .frame(width: 120, height: 120)
                        .scaleEffect(ringScale)
                        .opacity(ringOpacity)
                    
                    // Level line
                    Rectangle()
                        .fill(Color.bgDivider)
                        .frame(width: 80, height: 2)
                    
                    // Bubble
                    Circle()
                        .fill(
                            RadialGradient(
                                gradient: Gradient(colors: [Color.accentGreenLight, Color.accentGreen]),
                                center: .center, startRadius: 0, endRadius: 18
                            )
                        )
                        .frame(width: 36, height: 36)
                        .shadow(color: Color.glowGreen, radius: 16, x: 0, y: 0)
                        .scaleEffect(bubbleScale)
                        .opacity(bubbleOpacity)
                }
                .frame(width: 160, height: 160)
                
                VStack(spacing: 8) {
                    Text("Flat Master")
                        .font(.appDisplay(42))
                        .foregroundColor(.textPrimary)
                        .opacity(titleOpacity)
                    
                    Text("Check your surfaces precisely")
                        .font(.appBody())
                        .foregroundColor(.textInactive)
                        .opacity(subtitleOpacity)
                }
                
                Spacer()
                
                // Bottom indicator
                HStack(spacing: 6) {
                    ForEach(0..<3) { i in
                        Capsule()
                            .fill(i == 0 ? Color.accentGreen : Color.bgDivider)
                            .frame(width: i == 0 ? 24 : 8, height: 4)
                    }
                }
                .opacity(subtitleOpacity)
                .padding(.bottom, 60)
            }
        }
        .onAppear { animateIn() }
    }
    
    private func animateIn() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) {
                ringScale = 1.0
                ringOpacity = 1.0
            }
            particlesVisible = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.55)) {
                bubbleScale = 1.0
                bubbleOpacity = 1.0
            }
            glowPulse = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            withAnimation(.easeOut(duration: 0.5)) {
                titleOpacity = 1.0
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            withAnimation(.easeOut(duration: 0.5)) {
                subtitleOpacity = 1.0
            }
        }
    }
}

struct SplashParticle: Identifiable {
    let id = UUID()
    let x: CGFloat
    let y: CGFloat
    let size: CGFloat
    let opacity: Double
    let delay: Double
    let isGreen: Bool
    
    static func generate(count: Int) -> [SplashParticle] {
        (0..<count).map { _ in
            SplashParticle(
                x: CGFloat.random(in: -180...180),
                y: CGFloat.random(in: -350...350),
                size: CGFloat.random(in: 2...6),
                opacity: Double.random(in: 0.1...0.5),
                delay: Double.random(in: 0...0.5),
                isGreen: Bool.random()
            )
        }
    }
}
