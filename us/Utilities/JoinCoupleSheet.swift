//
//  JoinCoupleSheet.swift
//  us
//
//  Created by Grant Rosario on 3/19/26.
//

import SwiftUI

struct JoinCoupleSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var coupleStore: CoupleStore

    @State private var partnerCode = ""
    @State private var isJoining = false
    @State private var joinErrorMessage: String?

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                Image("join-bg")
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()
                VStack(alignment: .center, spacing: 24) {
                    //Spacer()
                    
                    Text("Get Paired Up!")
                        .modifier(Theme.Typography.TitleStyle())
                        .foregroundStyle(Theme.Colors.dark)
                        .fontDesign(.rounded)
                    
                    
                    VStack(spacing: 20) {
                        Text("Share this code with your partner")
                            .modifier(Theme.Typography.SmallHeadlineStyle())
                            .foregroundStyle(Theme.Colors.dark)
                        
                        Text(coupleStore.shareableInviteCode ?? "No invite code loaded yet")
                            .modifier(Theme.Typography.TitleStyle())
                            .foregroundStyle(Theme.Colors.primaryDark)
                        
                        if let code = coupleStore.shareableInviteCode {
                            ShareLink(
                                item: "Join me on Us with my couple code: \(code)",
                                subject: Text("Join my couple"),
                                message: Text("Use this code to join my couple in the app.")
                            ) {
                                Text("Send Code")
                                    .modifier(Theme.Typography.SmallHeadlineStyle())
                                    .foregroundStyle(Theme.Colors.primaryDark)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background {
                                        RoundedRectangle(cornerRadius: 90, style: .continuous)
                                            .fill(.white)
                                            .shadow(
                                                color: .black.opacity(0.15),
                                                radius: 0,
                                                y: 6
                                            )
                                    }
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 90, style: .continuous)
                                            .stroke(Theme.Colors.primary, lineWidth: 3)
                                    )
                                    //.offset(y: 0)
                                    .contentShape(RoundedRectangle(cornerRadius: 90, style: .continuous))
//                                    .shadow(color: .black.opacity(0.12), radius: 10, x: 0, y: 6)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 20)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Theme.Colors.light)
                    )
                    .shadow(color: Theme.Colors.primary.opacity(0.52), radius: 12, x: 0, y: 6)
                    
                    Spacer()
                    
                    VStack(spacing: 20) {
                        Text("Enter your partners code")
                            .modifier(Theme.Typography.SmallHeadlineStyle())
                            .foregroundStyle(Theme.Colors.dark)

                        TextField("Enter code", text: $partnerCode)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .modifier(Theme.Typography.SmallHeadlineStyle())
                            .foregroundStyle(Theme.Colors.primaryDark)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 16)
                            .background {
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(.white)
                            }
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(Theme.Colors.primary, lineWidth: 2)
                            )

                        Button {
                            Task {
                                await pairWithPartner()
                            }
                        } label: {
                            if isJoining {
                                ProgressView()
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                            } else {
                                Text("Pair with partner")
                                    .modifier(Theme.Typography.SmallHeadlineStyle())
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                            }
                        }
                        .background {
                            RoundedRectangle(cornerRadius: 90, style: .continuous)
                                .fill(Theme.Colors.primaryDark)
                                .shadow(
                                    color: .black.opacity(0.15),
                                    radius: 0,
                                    y: 4
                                )
                        }
                        .contentShape(RoundedRectangle(cornerRadius: 90, style: .continuous))
                        .disabled(isJoining || partnerCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .opacity(isJoining || partnerCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.65 : 1)

                        if let joinErrorMessage {
                            Text(joinErrorMessage)
                                .font(.footnote)
                                .foregroundStyle(.red)
                                .multilineTextAlignment(.center)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 20)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Theme.Colors.light)
                            .shadow(color: Theme.Colors.dark.opacity(0.20), radius: 22, x: 0, y: 0)
                    )
                    
                    Spacer()
                }
                
                .padding(.top, 75)
                .padding(.horizontal)
                .navigationBarTitleDisplayMode(.inline)
                .task {
                    await coupleStore.loadShareableInviteCode()
                }
            }
        }
    }
    
    private func pairWithPartner() async {
        let cleanedCode = partnerCode
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()

        guard !cleanedCode.isEmpty else { return }

        joinErrorMessage = nil
        isJoining = true

        do {
            try await coupleStore.joinCouple(withCode: cleanedCode)
            isJoining = false
            dismiss()
        } catch {
            isJoining = false
            joinErrorMessage = error.localizedDescription
        }
    }
}

private struct JoinCoupleSheetPreviewHost: View {
    @StateObject private var sessionStore: SessionStore
    @StateObject private var userProfileStore: UserProfileStore
    @StateObject private var coupleStore: CoupleStore

    init() {
        let session = SessionStore.preview(userID: "preview-user")
        let profile = UserProfileStore(sessionStore: session, shouldBind: false)
        let couple = CoupleStore(sessionStore: session, userProfileStore: profile, shouldBind: false)

        _sessionStore = StateObject(wrappedValue: session)
        _userProfileStore = StateObject(wrappedValue: profile)
        _coupleStore = StateObject(wrappedValue: couple)
    }

    var body: some View {
        JoinCoupleSheet()
            .environmentObject(coupleStore)
    }
}

#Preview("Join Couple Sheet") {
    JoinCoupleSheetPreviewHost()
}
