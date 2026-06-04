//
//  ImageLoader.swift
//  AutodocNews
//
//  Created by Алексей Виноградов on 02.06.2026.
//

import UIKit


actor ImageLoader {
    
    static let shared = ImageLoader()
    private let memoryCache = NSCache<NSString, UIImage>()
    
    private let session: URLSession
    
    private init() {
        memoryCache.countLimit = 100
        
        let cacheSizeMemory = 50 * 1024 * 1024
        let cacheSizeDisk = 100 * 1024 * 1024
        let diskCache = URLCache(
            memoryCapacity: cacheSizeMemory,
            diskCapacity: cacheSizeDisk,
            diskPath: "AutodocNewsImageCache"
        )
        
        let config = URLSessionConfiguration.default
        config.urlCache = diskCache
        config.requestCachePolicy = .returnCacheDataElseLoad
        
        self.session = URLSession(configuration: config)
    }
    
    
    
    func loadImage(from urlString: String?) async throws -> UIImage? {
            guard let urlString = urlString, let url = URL(string: urlString) else {
                return nil
            }
            
            let cacheKey = NSString(string: urlString)
            
            if let cachedImage = memoryCache.object(forKey: cacheKey) {
                return cachedImage
            }
            
            let data: Data
            
            do {
                let (fetchedData, _) = try await session.data(from: url)
                data = fetchedData
            } catch {
                let isCancelled = (error as? URLError)?.code == .cancelled || error is CancellationError
                
                if !isCancelled {
                    print("⚠️ [ImageLoader] Ошибка сети: \(error.localizedDescription) | URL: \(urlString)")
                }
                
                throw error
            }
            
            guard let image = UIImage(data: data) else {
                return nil
            }
            
            let decodedImage = await image.byPreparingForDisplay() ?? image
            
            memoryCache.setObject(decodedImage, forKey: cacheKey)
            
            return decodedImage
        }
}
