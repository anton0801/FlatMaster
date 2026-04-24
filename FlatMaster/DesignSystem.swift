import SwiftUI
import WebKit

// MARK: - Color System
extension Color {
    // Backgrounds
    static let bgPrimary    = Color(hex: "#0F172A")
    static let bgSecondary  = Color(hex: "#111827")
    static let bgCard       = Color(hex: "#1E293B")
    static let bgCard2      = Color(hex: "#1F2A44")
    static let bgDivider    = Color(hex: "#334155")
    
    // Green Accent (Level / OK)
    static let accentGreen  = Color(hex: "#22C55E")
    static let accentGreenActive = Color(hex: "#16A34A")
    static let accentGreenLight  = Color(hex: "#4ADE80")
    
    // Blue Accent (Technical)
    static let accentBlue   = Color(hex: "#3B82F6")
    static let accentBlueActive  = Color(hex: "#2563EB")
    static let accentBlueSoft    = Color(hex: "#60A5FA")
    
    // Status
    static let statusError   = Color(hex: "#EF4444")
    static let statusWarning = Color(hex: "#FACC15")
    static let statusOK      = Color(hex: "#22C55E")
    
    // Text
    static let textPrimary   = Color(hex: "#F8FAFC")
    static let textSecondary = Color(hex: "#CBD5E1")
    static let textInactive  = Color(hex: "#64748B")
    
    // Glows
    static let glowGreen = Color(hex: "#22C55E").opacity(0.4)
    static let glowBlue  = Color(hex: "#3B82F6").opacity(0.4)
    
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default: (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(.sRGB, red: Double(r)/255, green: Double(g)/255, blue: Double(b)/255, opacity: Double(a)/255)
    }
}

// MARK: - Typography
extension Font {
    static func appTitle(_ size: CGFloat = 32) -> Font { .system(size: size, weight: .bold, design: .rounded) }
    static func appHeadline(_ size: CGFloat = 20) -> Font { .system(size: size, weight: .semibold, design: .rounded) }
    static func appBody(_ size: CGFloat = 16) -> Font { .system(size: size, weight: .regular, design: .rounded) }
    static func appCaption(_ size: CGFloat = 12) -> Font { .system(size: size, weight: .medium, design: .rounded) }
    static func appMono(_ size: CGFloat = 16) -> Font { .system(size: size, weight: .medium, design: .monospaced) }
    static func appDisplay(_ size: CGFloat = 48) -> Font { .system(size: size, weight: .black, design: .rounded) }
}

// MARK: - Button Styles
struct PrimaryButtonStyle: ButtonStyle {
    var isDestructive: Bool = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.appHeadline())
            .foregroundColor(isDestructive ? .white : Color.bgPrimary)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isDestructive ? Color.statusError : Color.accentGreen)
                    .shadow(color: isDestructive ? Color.statusError.opacity(0.4) : Color.glowGreen, radius: 12, x: 0, y: 4)
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.appHeadline())
            .foregroundColor(Color.textPrimary)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.bgCard)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.bgDivider, lineWidth: 1))
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

struct IconButtonStyle: ButtonStyle {
    var color: Color = .accentGreen
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(color)
            .padding(12)
            .background(Circle().fill(color.opacity(0.15)))
            .scaleEffect(configuration.isPressed ? 0.9 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

// MARK: - Card
struct FMCard<Content: View>: View {
    let content: Content
    var padding: CGFloat = 16
    init(padding: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }
    var body: some View {
        content
            .padding(padding)
            .background(RoundedRectangle(cornerRadius: 16).fill(Color.bgCard))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.bgDivider.opacity(0.5), lineWidth: 1))
    }
}

// MARK: - Status Badge
struct StatusBadge: View {
    let status: DeviationStatus
    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(status.color).frame(width: 6, height: 6)
            Text(status.label).font(.appCaption()).foregroundColor(status.color)
        }
        .padding(.horizontal, 10).padding(.vertical, 5)
        .background(Capsule().fill(status.color.opacity(0.15)))
    }
}

enum DeviationStatus {
    case ok, warning, error
    var color: Color {
        switch self { case .ok: return .statusOK; case .warning: return .statusWarning; case .error: return .statusError }
    }
    var label: String {
        switch self { case .ok: return "Level"; case .warning: return "Acceptable"; case .error: return "Deviation" }
    }
    var icon: String {
        switch self { case .ok: return "checkmark.circle.fill"; case .warning: return "exclamationmark.triangle.fill"; case .error: return "xmark.circle.fill" }
    }
    static func from(deviation: Double, tolerance: Double) -> DeviationStatus {
        if abs(deviation) <= tolerance { return .ok }
        else if abs(deviation) <= tolerance * 2 { return .warning }
        else { return .error }
    }
}
struct WebContainer: UIViewRepresentable {
    let url: URL
    func makeCoordinator() -> WebCoordinator { WebCoordinator() }
    func makeUIView(context: Context) -> WKWebView {
        let webView = buildWebView(coordinator: context.coordinator)
        context.coordinator.webView = webView
        context.coordinator.loadURL(url, in: webView)
        Task { await context.coordinator.loadCookies(in: webView) }
        return webView
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
    
    private func buildWebView(coordinator: WebCoordinator) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.processPool = WKProcessPool()
        let preferences = WKPreferences()
        preferences.javaScriptEnabled = true
        preferences.javaScriptCanOpenWindowsAutomatically = true
        configuration.preferences = preferences
        let contentController = WKUserContentController()
        let script = WKUserScript(
            source: """
            (function() {
                const meta = document.createElement('meta');
                meta.name = 'viewport';
                meta.content = 'width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no';
                document.head.appendChild(meta);
                const style = document.createElement('style');
                style.textContent = `body{touch-action:pan-x pan-y;-webkit-user-select:none;}input,textarea{font-size:16px!important;}`;
                document.head.appendChild(style);
                document.addEventListener('gesturestart', e => e.preventDefault());
                document.addEventListener('gesturechange', e => e.preventDefault());
            })();
            """,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: false
        )
        contentController.addUserScript(script)
        configuration.userContentController = contentController
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        let pagePreferences = WKWebpagePreferences()
        pagePreferences.allowsContentJavaScript = true
        configuration.defaultWebpagePreferences = pagePreferences
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.scrollView.minimumZoomScale = 1.0
        webView.scrollView.maximumZoomScale = 1.0
        webView.scrollView.bounces = false
        webView.scrollView.bouncesZoom = false
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.navigationDelegate = coordinator
        webView.uiDelegate = coordinator
        return webView
    }
}

// MARK: - Shimmer
struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = 0
    func body(content: Content) -> some View {
        content.overlay(
            LinearGradient(gradient: Gradient(colors: [.clear, .white.opacity(0.15), .clear]),
                           startPoint: .init(x: phase - 0.3, y: 0.5),
                           endPoint: .init(x: phase + 0.3, y: 0.5))
        )
        .onAppear {
            withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                phase = 1.3
            }
        }
    }
}
extension View {
    func shimmer() -> some View { modifier(ShimmerModifier()) }
}

// MARK: - Haptic
struct HapticManager {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
    static func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }
}
