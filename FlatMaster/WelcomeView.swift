import SwiftUI

struct WelcomeView: View {
    @State private var showLogin = false
    @State private var appeared = false
    
    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            
            // Background decoration
            VStack {
                Spacer()
                Circle()
                    .fill(Color.accentGreen.opacity(0.05))
                    .frame(width: 500, height: 500)
                    .offset(x: 100, y: 150)
            }
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                Spacer()
                
                // Logo
                VStack(spacing: 20) {
                    ZStack {
                        Circle()
                            .fill(Color.accentGreen.opacity(0.1))
                            .frame(width: 100, height: 100)
                        Circle()
                            .stroke(Color.accentGreen.opacity(0.3), lineWidth: 1)
                            .frame(width: 100, height: 100)
                        
                        ZStack {
                            Rectangle().fill(Color.bgDivider).frame(width: 54, height: 2)
                            Circle()
                                .fill(LinearGradient(colors: [.accentGreenLight, .accentGreen], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 22, height: 22)
                                .shadow(color: .glowGreen, radius: 8)
                        }
                    }
                    .scaleEffect(appeared ? 1 : 0.5)
                    .opacity(appeared ? 1 : 0)
                    .animation(.spring(response: 0.6, dampingFraction: 0.65).delay(0.1), value: appeared)
                    
                    VStack(spacing: 8) {
                        Text("Flat Master")
                            .font(.appDisplay(40))
                            .foregroundColor(.textPrimary)
                        Text("Precision surface checking")
                            .font(.appBody())
                            .foregroundColor(.textInactive)
                    }
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 16)
                    .animation(.easeOut(duration: 0.5).delay(0.3), value: appeared)
                }
                
                Spacer()
                
                // Buttons
                VStack(spacing: 12) {
                    Button("Start") {
                        showLogin = true
                        HapticManager.impact(.medium)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    
                    Button("Log In") {
                        showLogin = true
                        HapticManager.impact(.light)
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
                .padding(.horizontal, 24)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 30)
                .animation(.easeOut(duration: 0.5).delay(0.5), value: appeared)
                
                // Feature pills
                HStack(spacing: 12) {
                    ForEach(["🔩 Precise", "📊 Reports", "🏠 Rooms"], id: \.self) { f in
                        Text(f).font(.appCaption()).foregroundColor(.textInactive)
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(Capsule().fill(Color.bgCard))
                    }
                }
                .padding(.top, 20)
                .padding(.bottom, 50)
                .opacity(appeared ? 1 : 0)
                .animation(.easeOut(duration: 0.5).delay(0.7), value: appeared)
            }
        }
        .onAppear { appeared = true }
        .fullScreenCover(isPresented: $showLogin) {
            LoginView()
        }
    }
}

struct LoginView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.presentationMode) var presentationMode
    @State private var email = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var appeared = false
    
    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 32) {
                    // Header
                    HStack {
                        Button(action: { presentationMode.wrappedValue.dismiss() }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.textSecondary)
                                .padding(10)
                                .background(Circle().fill(Color.bgCard))
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                    
                    VStack(spacing: 8) {
                        Text("Welcome back")
                            .font(.appTitle())
                            .foregroundColor(.textPrimary)
                        Text("Sign in to continue checking")
                            .font(.appBody())
                            .foregroundColor(.textInactive)
                    }
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 16)
                    .animation(.easeOut(duration: 0.4).delay(0.1), value: appeared)
                    
                    // Demo account banner
                    Button(action: {
                        authViewModel.loginDemo()
                        HapticManager.impact(.medium)
                    }) {
                        HStack(spacing: 12) {
                            Text("🛠️").font(.system(size: 28))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Try Demo Account")
                                    .font(.appHeadline(16))
                                    .foregroundColor(.bgPrimary)
                                Text("demo@flatmaster.app • demo123")
                                    .font(.appCaption())
                                    .foregroundColor(.bgPrimary.opacity(0.7))
                            }
                            Spacer()
                            Image(systemName: "arrow.right.circle.fill")
                                .font(.system(size: 22))
                                .foregroundColor(.bgPrimary.opacity(0.8))
                        }
                        .padding(16)
                        .background(RoundedRectangle(cornerRadius: 16).fill(Color.accentGreen))
                        .shadow(color: .glowGreen, radius: 12, x: 0, y: 4)
                    }
                    .padding(.horizontal, 24)
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeOut(duration: 0.4).delay(0.2), value: appeared)
                    
                    // Divider
                    HStack {
                        Rectangle().fill(Color.bgDivider).frame(height: 1)
                        Text("or").font(.appCaption()).foregroundColor(.textInactive).padding(.horizontal, 12)
                        Rectangle().fill(Color.bgDivider).frame(height: 1)
                    }
                    .padding(.horizontal, 24)
                    
                    // Form
                    VStack(spacing: 16) {
                        FMTextField(placeholder: "Email", text: $email, icon: "envelope")
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                        
                        ZStack(alignment: .trailing) {
                            FMTextField(placeholder: "Password", text: $password, icon: "lock", isSecure: !showPassword)
                            Button(action: { showPassword.toggle() }) {
                                Image(systemName: showPassword ? "eye.slash" : "eye")
                                    .foregroundColor(.textInactive)
                                    .padding(.trailing, 16)
                            }
                        }
                        
                        if let error = authViewModel.loginError {
                            HStack(spacing: 8) {
                                Image(systemName: "xmark.circle.fill").foregroundColor(.statusError)
                                Text(error).font(.appCaption()).foregroundColor(.statusError)
                                Spacer()
                            }
                            .padding(.horizontal, 4)
                        }
                        
                        Button(action: {
                            authViewModel.login(email: email, password: password)
                            HapticManager.impact(.medium)
                        }) {
                            ZStack {
                                Text("Sign In")
                                if authViewModel.isLoading {
                                    ProgressView().tint(.bgPrimary)
                                }
                            }
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(authViewModel.isLoading || email.isEmpty || password.isEmpty)
                        .opacity(email.isEmpty || password.isEmpty ? 0.6 : 1.0)
                    }
                    .padding(.horizontal, 24)
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeOut(duration: 0.4).delay(0.3), value: appeared)
                    
                    Spacer(minLength: 40)
                }
            }
        }
        .onAppear { appeared = true }
    }
}

struct FMTextField: View {
    let placeholder: String
    @Binding var text: String
    var icon: String = ""
    var isSecure: Bool = false
    
    var body: some View {
        HStack(spacing: 12) {
            if !icon.isEmpty {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundColor(.textInactive)
                    .frame(width: 20)
            }
            if isSecure {
                SecureField(placeholder, text: $text)
                    .font(.appBody())
                    .foregroundColor(.textPrimary)
            } else {
                TextField(placeholder, text: $text)
                    .font(.appBody())
                    .foregroundColor(.textPrimary)
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.bgCard))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.bgDivider, lineWidth: 1))
    }
}
