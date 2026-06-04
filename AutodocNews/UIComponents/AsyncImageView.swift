//
//  AsyncImageView.swift
//  AutodocNews
//
//  Created by Алексей Виноградов on 02.06.2026.
//


import UIKit

final class AsyncImageView: UIImageView {
    
    private var imageTask: Task<Void, Never>?
    
    var intendedContentMode: UIView.ContentMode = .scaleAspectFill {
        didSet {
            self.contentMode = intendedContentMode
        }
    }
    
    private let spinner: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.hidesWhenStopped = true
        indicator.translatesAutoresizingMaskIntoConstraints = false
        return indicator
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupSpinner()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupSpinner()
    }
    
    private func setupSpinner() {
        addSubview(spinner)
        NSLayoutConstraint.activate([
            spinner.centerXAnchor.constraint(equalTo: centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }
    
    func setImage(from urlString: String?, placeholder: UIImage? = nil) {
        imageTask?.cancel()
        
        self.image = placeholder
        self.contentMode = intendedContentMode
        
        guard let urlString = urlString else {
            spinner.stopAnimating()
            return
        }
        
        spinner.startAnimating()
        let loadStartTime = Date()
        
        imageTask = Task { @MainActor [weak self] in
            guard let self = self else { return }
            
            do {
                if let loadedImage = try await ImageLoader.shared.loadImage(from: urlString) {
                    if !Task.isCancelled {
                        self.spinner.stopAnimating()
                        
                        let timeTaken = Date().timeIntervalSince(loadStartTime)
                        if timeTaken > 0.05 {
                            UIView.transition(with: self, duration: 0.25, options: .transitionCrossDissolve, animations: {
                                self.image = loadedImage
                            })
                        } else {
                            self.image = loadedImage
                        }
                    }
                } else {
                    self.showErrorPlaceholder()
                }
            } catch {
                self.showErrorPlaceholder()

            }
        }
    }
    
    private func showErrorPlaceholder() {
        if !Task.isCancelled {
            self.spinner.stopAnimating()
            
            self.contentMode = .center
            
            let cameraIcon = UIImage(systemName: "camera.fill")?
                .withConfiguration(UIImage.SymbolConfiguration(pointSize: 40))
                .withTintColor(.systemGray3, renderingMode: .alwaysOriginal)
            
            self.image = cameraIcon
        }
    }
}
