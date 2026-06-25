import Foundation

final class MockCatalogRepository: CatalogRepository, Sendable {
    private let items: [MediaItem] = [
        MediaItem(
            id: "tt0111161",
            title: "The Shawshank Redemption",
            overview: "Imprisoned in the 1940s for the double murder of his wife and her lover, upstanding banker Andy Dufresne begins a new life at the Shawshank prison.",
            posterPath: "/9cjIGRnKoRKJpzjfpGErmf9sLTz.jpg",
            backdropPath: "/kXfqcdQKsToO0OUXHcrrNCHDBzO.jpg",
            mediaType: .movie,
            releaseYear: 1994,
            voteAverage: 8.7,
            genreIds: [18, 80]
        ),
        MediaItem(
            id: "tt0068646",
            title: "The Godfather",
            overview: "Spanning the years 1945 to 1955, a chronicle of the fictional Italian-American Corleone crime family.",
            posterPath: "/3bhkrj58Vtu7enYsRolD1fZdja1.jpg",
            backdropPath: "/tmU7GeKVybMWFButWEGl2M4GeiP.jpg",
            mediaType: .movie,
            releaseYear: 1972,
            voteAverage: 8.7,
            genreIds: [18, 80]
        ),
        MediaItem(
            id: "tt0903747",
            title: "Breaking Bad",
            overview: "A high school chemistry teacher diagnosed with inoperable lung cancer turns to manufacturing and selling methamphetamine.",
            posterPath: "/ggFHVNu6YYI5L9pCfOacjizRGt.jpg",
            backdropPath: "/tsRy63Mu5cu8etL1X7ZLyf7UP1M.jpg",
            mediaType: .series,
            releaseYear: 2008,
            voteAverage: 8.9,
            genreIds: [18, 80]
        ),
        MediaItem(
            id: "tt0944947",
            title: "Game of Thrones",
            overview: "Seven noble families fight for control of the mythical land of Westeros.",
            posterPath: "/1XS1oqL89opfnbLl8WnZY1O1uJx.jpg",
            backdropPath: "/suopoADq0k8YZr4dQXcU6pToj6s.jpg",
            mediaType: .series,
            releaseYear: 2011,
            voteAverage: 8.4,
            genreIds: [10765, 18, 10759]
        ),
        MediaItem(
            id: "tt1375666",
            title: "Inception",
            overview: "A thief who steals corporate secrets through the use of dream-sharing technology is given the inverse task of planting an idea.",
            posterPath: "/oYuLEt3zVCKq57qu2F8dT7NIa6f.jpg",
            backdropPath: "/s3TBrRGB1iav7gFOCNx3H31MoES.jpg",
            mediaType: .movie,
            releaseYear: 2010,
            voteAverage: 8.4,
            genreIds: [28, 878, 12]
        ),
        MediaItem(
            id: "tt5180504",
            title: "The Witcher",
            overview: "Geralt of Rivia, a solitary monster hunter, struggles to find his place in a world where people often prove more wicked than beasts.",
            posterPath: "/7vjaCdMw15FEbXyLQTVa04URsPm.jpg",
            backdropPath: "/jBJWaqoSCiARWtfV0GlqHrcdidd.jpg",
            mediaType: .series,
            releaseYear: 2019,
            voteAverage: 8.1,
            genreIds: [10765, 18, 10759]
        ),
    ]

    func trending() async throws -> [MediaItem] {
        try await Task.sleep(for: .milliseconds(500))
        return items
    }

    func popular(type: MediaType) async throws -> [MediaItem] {
        try await Task.sleep(for: .milliseconds(500))
        return items.filter { $0.mediaType == type }
    }

    func topRated(type: MediaType) async throws -> [MediaItem] {
        try await Task.sleep(for: .milliseconds(500))
        return items.filter { $0.mediaType == type }
    }

    func search(query: String) async throws -> [MediaItem] {
        try await Task.sleep(for: .milliseconds(500))
        let lowered = query.lowercased()
        return items.filter { $0.title.lowercased().contains(lowered) }
    }

    func details(id: String, type: MediaType) async throws -> MediaItem {
        try await Task.sleep(for: .milliseconds(500))
        guard let item = items.first(where: { $0.id == id }) else {
            throw CatalogError.notFound
        }
        return item
    }

    func seasons(seriesId: String) async throws -> [[Episode]] {
        try await Task.sleep(for: .milliseconds(500))
        return [
            [
                Episode(id: "1", name: "Pilot", overview: "The beginning.", seasonNumber: 1, episodeNumber: 1, stillPath: nil, airDate: "2008-01-20"),
                Episode(id: "2", name: "Cat's in the Bag...", overview: "Aftermath.", seasonNumber: 1, episodeNumber: 2, stillPath: nil, airDate: "2008-01-27"),
                Episode(id: "3", name: "...And the Bag's in the River", overview: "Decisions.", seasonNumber: 1, episodeNumber: 3, stillPath: nil, airDate: "2008-02-10"),
            ]
        ]
    }

    func genres(type: MediaType) async throws -> [Genre] {
        [Genre(id: 28, name: "Action"), Genre(id: 35, name: "Comedy")]
    }

    func discover(genreId: Int, type: MediaType, yearFilter: YearFilter?, page: Int) async throws -> [MediaItem] {
        []
    }
}

enum CatalogError: Error, Sendable {
    case notFound
}
