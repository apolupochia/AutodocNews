//
//  NewsDetailResponse.swift
//  AutodocNews
//
//  Created by Алексей Виноградов on 02.06.2026.
//

nonisolated struct NewsDetailResponse: Decodable, Sendable {
    
    let text: String?
    let images: [String]?
    
    let date: String?
    let description: String?
    let url: String?
    let id: Int
}


