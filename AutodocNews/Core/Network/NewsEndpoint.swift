//
//  NewsEndpoint.swift
//  AutodocNews
//
//  Created by Алексей Виноградов on 02.06.2026.
//



import Foundation

enum NewsEndpoint: APIEndpoint {
    case getNews(page: Int, limit: Int)
    case getNewsDetail(link: String)
    
    var baseURL: String {
        switch self {
        case .getNews: return "https://webapi.autodoc.ru"
        case .getNewsDetail: return "https://web.autodoc.ru"
        }
    }
    
    var path: String {
        switch self {
        case .getNews(let page, let limit): return "/api/news/\(page)/\(limit)"
        case .getNewsDetail: return "/api/company-service/news/item"
        }
    }
    
    var method: String {
        return "GET"
    }
    
    var queryItems: [URLQueryItem]? {
        switch self {
        case .getNews: return nil
        case .getNewsDetail(let link): return [URLQueryItem(name: "Link", value: link)]
        }
    }
}
