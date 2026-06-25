// TocaBonito/Data/Firebase/LiveFirestoreDocumentProvider.swift
import FirebaseAuth
import FirebaseFirestore
import Foundation

final class LiveFirestoreDocumentProvider: FirestoreDocumentProvider, @unchecked Sendable {
    private let db = Firestore.firestore()
    private var cachedFields: [String: Any] = [:]

    private var documentRef: DocumentReference? {
        guard let uid = Auth.auth().currentUser?.uid else { return nil }
        return db.collection("users").document(uid).collection("settings").document("preferences")
    }

    func setFields(_ fields: [String: Any]) {
        cachedFields = fields
        guard let ref = documentRef else { return }
        ref.setData(fields, merge: true)
    }

    func getFields() -> [String: Any] {
        cachedFields
    }

    func flush() {
        guard let ref = documentRef else { return }
        ref.setData(cachedFields, merge: true)
    }

    func startListening(onChange: @escaping @Sendable ([String: Any]) -> Void) {
        guard let ref = documentRef else { return }
        ref.addSnapshotListener { snapshot, _ in
            guard let data = snapshot?.data() else { return }
            self.cachedFields = data
            onChange(data)
        }
    }
}
