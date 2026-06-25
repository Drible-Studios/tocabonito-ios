import FirebaseAuth
import Foundation

final class LiveFirebaseAuthClient: FirebaseAuthClient, Sendable {
    var currentUserUID: String? {
        get async {
            Auth.auth().currentUser?.uid
        }
    }

    func signInAnonymously() async throws -> String {
        let result = try await Auth.auth().signInAnonymously()
        return result.user.uid
    }
}
