import Foundation

protocol AuthenticationServiceProtocol: Sendable {
    func login(email: String, password: String) async throws -> AuthResponse
    func register(email: String, password: String) async throws -> AuthResponse
    func forgotPassword(email: String) async throws -> ForgotPasswordResponse
    func resetPassword(token: String, password: String) async throws -> SimpleAPIResponse
}

struct AuthenticationService: AuthenticationServiceProtocol {
    let client: any HTTPClientProtocol

    func login(email: String, password: String) async throws -> AuthResponse {
        let response: AuthResponse = try await client.send(
            Endpoint(["auth", "login"], .post), body: LoginRequest(email: email, password: password)
        )
        guard response.success else { throw NetworkError.rejected }
        return response
    }

    func register(email: String, password: String) async throws -> AuthResponse {
        let response: AuthResponse = try await client.send(
            Endpoint(["auth", "register"], .post), body: RegisterRequest(email: email, password: password)
        )
        guard response.success else { throw NetworkError.rejected }
        return response
    }

    func forgotPassword(email: String) async throws -> ForgotPasswordResponse {
        let response: ForgotPasswordResponse = try await client.send(
            Endpoint(["auth", "forgot"], .post), body: ForgotPasswordRequest(email: email)
        )
        guard response.success else { throw NetworkError.rejected }
        return response
    }

    func resetPassword(token: String, password: String) async throws -> SimpleAPIResponse {
        let response: SimpleAPIResponse = try await client.send(
            Endpoint(["auth", "reset"], .post), body: ResetPasswordRequest(token: token, password: password)
        )
        guard response.success else { throw NetworkError.rejected }
        return response
    }
}
