//
//  APIEndpoint.swift
//  AutodocNews
//
//  Created by Алексей Виноградов on 02.06.2026.
//

import Foundation

protocol APIEndpoint {
    var baseURL: String { get }
    var path: String { get }
    var method: String { get }
    var queryItems: [URLQueryItem]? { get }
}

extension APIEndpoint {
    var url: URL? {
        var components = URLComponents(string: baseURL + path)
        components?.queryItems = queryItems
        return components?.url
    }
}
