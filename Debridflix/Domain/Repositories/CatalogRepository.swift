import Foundation

protocol CatalogRepository: Sendable {
    func trending() async throws -> [MediaItem]
    func popular(type: MediaType) async throws -> [MediaItem]
    func topRated(type: MediaType) async throws -> [MediaItem]
    func search(query: String) async throws -> [MediaItem]
    func details(id: String, type: MediaType) async throws -> MediaItem
    func seasons(seriesId: String) async throws -> [[Episode]]
}
