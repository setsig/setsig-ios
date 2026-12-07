import Foundation

public struct SetsigConfig: Sendable {
    public let apiKey: String
    public let baseURL: URL

    public init(apiKey: String, baseURL: URL = URL(string: "https://api.setsig.com")!) {
        self.apiKey = apiKey
        self.baseURL = baseURL
    }
}

public struct Coordinates: Codable, Sendable {
    public let latitude: Double
    public let longitude: Double
    public let accuracy: Double
    public let altitude: Double?

    public init(latitude: Double, longitude: Double, accuracy: Double, altitude: Double? = nil) {
        self.latitude = latitude
        self.longitude = longitude
        self.accuracy = accuracy
        self.altitude = altitude
    }
}

public struct VisualProofPayload: Codable, Sendable {
    public let imageHashSHA256: String
    public let storageKey: String
    public let capturedAt: String
    public let livenessScore: Double?

    enum CodingKeys: String, CodingKey {
        case imageHashSHA256 = "image_hash_sha256"
        case storageKey = "storage_key"
        case capturedAt = "captured_at"
        case livenessScore = "liveness_score"
    }

    public init(imageHashSHA256: String, storageKey: String, capturedAt: String = ISO8601DateFormatter().string(from: Date()), livenessScore: Double? = nil) {
        self.imageHashSHA256 = imageHashSHA256
        self.storageKey = storageKey
        self.capturedAt = capturedAt
        self.livenessScore = livenessScore
    }
}

public struct ClientBindingPayload: Codable, Sendable {
    public let clientToken: String
    public let userRef: String
    public let userIdentityHash: String

    enum CodingKeys: String, CodingKey {
        case clientToken = "client_token"
        case userRef = "user_ref"
        case userIdentityHash = "user_identity_hash"
    }

    public init(clientToken: String, userRef: String = "", userIdentityHash: String = "") {
        self.clientToken = clientToken
        self.userRef = userRef
        self.userIdentityHash = userIdentityHash
    }
}

public struct ClientTelemetryPayload: Codable, Sendable {
    public let latitude: Double
    public let longitude: Double
    public let accuracyMeters: Double

    enum CodingKeys: String, CodingKey {
        case latitude, longitude
        case accuracyMeters = "accuracy_meters"
    }

    public init(latitude: Double, longitude: Double, accuracyMeters: Double) {
        self.latitude = latitude
        self.longitude = longitude
        self.accuracyMeters = accuracyMeters
    }
}

public struct ClientAttestationPayload: Codable, Sendable {
    public let platform: String
    public let token: String

    public init(platform: String = "ios_app_attest", token: String) {
        self.platform = platform
        self.token = token
    }
}

public struct VerifySessionRequest: Codable, Sendable {
    public let qrPayload: String
    public let clientBinding: ClientBindingPayload
    public let telemetry: ClientTelemetryPayload
    public let attestation: ClientAttestationPayload?
    public let visualProof: VisualProofPayload?

    enum CodingKeys: String, CodingKey {
        case qrPayload = "qr_payload"
        case clientBinding = "client_binding"
        case telemetry
        case attestation
        case visualProof = "visual_proof"
    }

    public init(
        qrPayload: String,
        clientToken: String,
        userRef: String = "",
        userIdentityHash: String = "",
        coordinates: Coordinates,
        attestationToken: String? = nil,
        visualProof: VisualProofPayload? = nil
    ) {
        self.qrPayload = qrPayload
        self.clientBinding = ClientBindingPayload(
            clientToken: clientToken,
            userRef: userRef,
            userIdentityHash: userIdentityHash
        )
        self.telemetry = ClientTelemetryPayload(
            latitude: coordinates.latitude,
            longitude: coordinates.longitude,
            accuracyMeters: coordinates.accuracy
        )
        self.attestation = attestationToken.map { ClientAttestationPayload(platform: "ios_app_attest", token: $0) }
        self.visualProof = visualProof
    }
}

public struct VerificationStatusPayload: Codable, Sendable {
    public let geofenceStatus: String
    public let distanceMeters: Double
    public let replayAttackRisk: String
    public let mockLocationDetected: Bool
    public let hardwareAttestation: String
    public let visualProofVerified: Bool

    enum CodingKeys: String, CodingKey {
        case geofenceStatus = "geofence_status"
        case distanceMeters = "distance_meters"
        case replayAttackRisk = "replay_attack_risk"
        case mockLocationDetected = "mock_location_detected"
        case hardwareAttestation = "hardware_attestation"
        case visualProofVerified = "visual_proof_verified"
    }
}

public struct ProofPayload: Codable, Sendable {
    public let signature: String
    public let ntpTimestamp: String

    enum CodingKeys: String, CodingKey {
        case signature
        case ntpTimestamp = "ntp_timestamp"
    }
}

public struct VerifySessionResponse: Codable, Sendable {
    public let sessionID: String
    public let status: String // "verified" | "rejected"
    public let verification: VerificationStatusPayload?
    public let proof: ProofPayload?
    public let distanceMeters: Double
    public let verifiedAt: String
    public let proofSignature: String?

    enum CodingKeys: String, CodingKey {
        case sessionID = "session_id"
        case status
        case verification
        case proof
        case distanceMeters = "distance_meters"
        case verifiedAt = "verified_at"
        case proofSignature = "proof_signature"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.sessionID = try c.decode(String.self, forKey: .sessionID)
        self.status = try c.decode(String.self, forKey: .status)
        self.verification = try c.decodeIfPresent(VerificationStatusPayload.self, forKey: .verification)
        self.proof = try c.decodeIfPresent(ProofPayload.self, forKey: .proof)
        self.distanceMeters = (try? c.decode(Double.self, forKey: .distanceMeters)) ?? self.verification?.distanceMeters ?? 0
        self.verifiedAt = (try? c.decode(String.self, forKey: .verifiedAt)) ?? self.proof?.ntpTimestamp ?? ""
        self.proofSignature = (try? c.decodeIfPresent(String.self, forKey: .proofSignature)) ?? self.proof?.signature
    }
}

public struct KioskTokenResponse: Codable, Sendable {
    public let tokenID: String
    public let qrPayload: String
    public let expiresAt: String
    public let ttlRemaining: Int

    enum CodingKeys: String, CodingKey {
        case tokenID = "token_id"
        case qrPayload = "qr_payload"
        case expiresAt = "expires_at"
        case ttlRemaining = "ttl_remaining"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.tokenID = try c.decode(String.self, forKey: .tokenID)
        self.qrPayload = try c.decode(String.self, forKey: .qrPayload)
        if let ts = try? c.decode(Int64.self, forKey: .expiresAt) {
            self.expiresAt = String(ts)
        } else {
            self.expiresAt = try c.decode(String.self, forKey: .expiresAt)
        }
        self.ttlRemaining = try c.decode(Int.self, forKey: .ttlRemaining)
    }
}

public struct VerifyIntentResponse: Codable, Sendable {
    public let uploadURL: String
    public let storageKey: String
    public let expiresInSeconds: Int

    enum CodingKeys: String, CodingKey {
        case uploadURL = "upload_url"
        case storageKey = "storage_key"
        case expiresInSeconds = "expires_in_seconds"
    }
}

