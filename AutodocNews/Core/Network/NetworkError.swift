//
//  NetworkError.swift
//  AutodocNews
//
//  Created by Алексей Виноградов on 02.06.2026.
//

import Foundation

enum NetworkError: Error {
    case invalidURL
    case noData
    case decodingError(Error)
    

    case unauthorized
    case clientError(statusCode: Int)
    case serverError(statusCode: Int)
    case unknownError
    case unknown(Error)
}
