//
//  NewsItem.swift
//  AutodocNews
//
//  Created by Алексей Виноградов on 02.06.2026.
//


import Foundation

nonisolated struct NewsItem: Decodable, Hashable, @unchecked Sendable {
    let id: Int
    let title: String
    let description: String?
    let publishedDate: String?
    let titleImageUrl: String?
    let categoryType: String?
    let url: String?
    let fullUrl: String?
    
    var fullTextHtml: String? = nil
    var galleryImages: [String]? = nil
    
    var precomputedText: NSAttributedString? = nil
    
    enum CodingKeys: String, CodingKey {
        case id, title, description, publishedDate, titleImageUrl, categoryType, url, fullUrl
    }

    static func == (lhs: NewsItem, rhs: NewsItem) -> Bool {
        return lhs.id == rhs.id
    }
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
}

extension NewsItem {

    private static let formatterDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return formatter
    }()
    
    private static let displayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.doesRelativeDateFormatting = true
        return formatter
    }()
    

    var formattedDate: String {
        guard let publishedDate = publishedDate else { return "" }
        
        guard let date = NewsItem.formatterDate.date(from: publishedDate) else {
            return publishedDate
        }
        
        return NewsItem.displayFormatter.string(from: date)
    }
}

