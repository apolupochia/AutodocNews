//
//  NewsResponse.swift
//  AutodocNews
//
//  Created by Алексей Виноградов on 02.06.2026.
//

import Foundation

nonisolated struct NewsResponse: Decodable, Sendable {
    let news: [NewsItem]
    let totalCount: Int?
}
