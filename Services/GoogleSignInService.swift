//
//  GoogleSignInService.swift
//  Padexa
//

import Foundation

enum AuthRedirectConfiguration {
    static let callbackScheme = "padelapp"
    static let redirectURL = URL(string: "padelapp://login-callback")!
}
