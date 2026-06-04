//
//  NewsFeedViewModel.swift
//  AutodocNews
//
//  Created by Алексей Виноградов on 02.06.2026.
//

import Foundation
import Combine
import UIKit

enum NewsFeedState: Equatable {
    case idle
    case loading
    case loaded
    case error(String)
    case paginating
}

@MainActor
final class NewsFeedViewModel {
    
    @Published private(set) var state: NewsFeedState = .idle
    @Published private(set) var news: [NewsItem] = []
    
    private let networkService: NetworkServiceProtocol
    private var currentPage = 1
    private let limit = 15
    private var isFetching = false
    private var canLoadMore = true
    
    init(networkService: NetworkServiceProtocol) {
        self.networkService = networkService
    }
    
    func fetchInitialNews() {
        guard !isFetching else { return }
        currentPage = 1
        canLoadMore = true
        
        state = .loading
        
        Task { await loadData(isPagination: false) }
    }
    
    func loadNextPage() {
        guard !isFetching, canLoadMore else { return }
        currentPage += 1
        state = .paginating
        
        Task { await loadData(isPagination: true) }
    }
    
    private func loadData(isPagination: Bool) async {
        isFetching = true
        
        do {
            let response: NewsResponse = try await networkService.request(endpoint: NewsEndpoint.getNews(page: currentPage, limit: limit))
            var fetchedItems = response.news
            
            let service = self.networkService
            
            
            fetchedItems = await withTaskGroup(of: (Int, NewsDetailResponse?).self) { group in
                for index in fetchedItems.indices {
                    guard let link = fetchedItems[index].url else { continue }
                    group.addTask {
                        let detail: NewsDetailResponse? = try? await service.request(endpoint: NewsEndpoint.getNewsDetail(link: link))
                        return (index, detail)
                    }
                }
                
                var updatedItems = fetchedItems
                for await (index, detail) in group {
                    if let detail = detail {
                        updatedItems[index].fullTextHtml = detail.text
                        updatedItems[index].galleryImages = detail.images
                    }
                }
                return updatedItems
            }
            
            
            for i in 0..<fetchedItems.count {
                if let html = fetchedItems[i].fullTextHtml {
                    fetchedItems[i].precomputedText = html.htmlToAttributedString(font: .systemFont(ofSize: 15), color: .label)
                }
            }
            
            
            if isPagination {
                let uniqueNewItems = fetchedItems.filter { newItem in
                    !self.news.contains(where: { $0.id == newItem.id })
                }
                self.news.append(contentsOf: uniqueNewItems)
            } else {
                self.news = fetchedItems
            }
            
            canLoadMore = fetchedItems.count == limit
            state = .loaded
            
        } catch {
            if isPagination { currentPage -= 1 }
            state = .error(error.localizedDescription)
        }
        
        isFetching = false
    }
}
