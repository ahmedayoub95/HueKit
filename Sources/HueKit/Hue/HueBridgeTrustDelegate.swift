//
//  HueBridgeTrustDelegate.swift
//  HueKit
//
//  Created by Ahmed Ayub on 27/06/2026.
//

import Foundation
#if canImport(Security)
import Security

/// Accepts the bridge's self-signed TLS certificate when the CN contains the bridge ID.
final class HueBridgeTrustDelegate: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    private let bridgeID: String

    init(bridgeID: String) {
        self.bridgeID = bridgeID
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        guard
            challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
            let serverTrust = challenge.protectionSpace.serverTrust
        else {
            completionHandler(.performDefaultHandling, nil)
            return
        }

        // Try normal certificate evaluation first (CA-signed cert)
        var cfError: CFError?
        if SecTrustEvaluateWithError(serverTrust, &cfError) {
            completionHandler(.useCredential, URLCredential(trust: serverTrust))
            return
        }

        // Self-signed fallback: verify CN contains bridge id
        if let certArray = SecTrustCopyCertificateChain(serverTrust),
           CFArrayGetCount(certArray) > 0 {
            let rawPtr = CFArrayGetValueAtIndex(certArray, 0)!
            let cert = Unmanaged<SecCertificate>.fromOpaque(rawPtr).takeUnretainedValue()
            let summary = (SecCertificateCopySubjectSummary(cert) as String?) ?? ""
            if summary.localizedCaseInsensitiveContains(bridgeID) {
                completionHandler(.useCredential, URLCredential(trust: serverTrust))
                return
            }
        }

        completionHandler(.cancelAuthenticationChallenge, nil)
    }
}
#endif

func makeHueURLSession(bridgeHost: String, bridgeID: String) -> URLSession {
#if canImport(Security)
    let delegate = HueBridgeTrustDelegate(bridgeID: bridgeID)
    return URLSession(configuration: .ephemeral, delegate: delegate, delegateQueue: nil)
#else
    return URLSession(configuration: .ephemeral)
#endif
}