//
//  FullScreenImageViewController.swift
//  AutodocNews
//
//  Created by Алексей Виноградов on 02.06.2026.
//


import UIKit

final class FullScreenGalleryViewController: UIViewController {
    
    var onDismiss: ((Int) -> Void)?
    

    private let swipeDistanceThreshold: CGFloat = 80.0
    private let swipeVelocityThreshold: CGFloat = 500.0
    private let dismissAnimationDuration: TimeInterval = 0.15
    

    private let imageUrls: [String]
    private var currentPageIndex: Int
    private var zoomableViews: [ZoomableScrollView] = []
    

    private var isFirstLayout = true
    private var isRotating = false
    

    private lazy var mainScrollView: UIScrollView = {
        let sv = UIScrollView()
        sv.isPagingEnabled = true
        sv.showsHorizontalScrollIndicator = false
        sv.showsVerticalScrollIndicator = false
        sv.translatesAutoresizingMaskIntoConstraints = false
        sv.alwaysBounceVertical = false
        sv.delegate = self
        sv.contentInsetAdjustmentBehavior = .never
        return sv
    }()
    
    private let pageControl: UIPageControl = {
        let pc = UIPageControl()
        pc.currentPageIndicatorTintColor = .white
        pc.pageIndicatorTintColor = UIColor.white.withAlphaComponent(0.5)
        pc.hidesForSinglePage = true
        pc.translatesAutoresizingMaskIntoConstraints = false
        return pc
    }()
    
    private let stackView: UIStackView = {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.distribution = .fillEqually
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()
    
    private lazy var closeButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Готово", for: .normal)
        button.setTitleColor(.systemRed, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        button.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
 
    init(imageUrls: [String], startIndex: Int) {
        self.imageUrls = imageUrls
        self.currentPageIndex = startIndex
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
  
    override var shouldAutorotate: Bool { return true }
    
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return UIDevice.current.userInterfaceIdiom == .pad ? .all : .allButUpsideDown
    }
    

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        
        view.addSubview(mainScrollView)
        mainScrollView.addSubview(stackView)
        view.addSubview(closeButton)
        view.addSubview(pageControl)
        
        setupConstraints()
        setupGallery()
        setupPanGesture()
        
        pageControl.numberOfPages = imageUrls.count
        pageControl.currentPage = currentPageIndex
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        
        if isFirstLayout {
            isFirstLayout = false
            let expectedOffset = view.bounds.width * CGFloat(currentPageIndex)
            mainScrollView.setContentOffset(CGPoint(x: expectedOffset, y: 0), animated: false)
        }
    }
    

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        
        if isRotating {
            let expectedOffset = view.bounds.width * CGFloat(currentPageIndex)
            mainScrollView.contentOffset = CGPoint(x: expectedOffset, y: 0)
        }
    }
    
    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        
        isRotating = true
        zoomableViews.forEach { $0.setZoomScale(1.0, animated: false) }
        
        coordinator.animate(alongsideTransition: { [weak self] _ in
            guard let self = self else { return }
            let newOffset = size.width * CGFloat(self.currentPageIndex)
            self.mainScrollView.contentOffset = CGPoint(x: newOffset, y: 0)
            self.view.layoutIfNeeded()
        }, completion: { [weak self] _ in
            guard let self = self else { return }
            self.isRotating = false
            
            let finalOffset = self.mainScrollView.bounds.width * CGFloat(self.currentPageIndex)
            self.mainScrollView.setContentOffset(CGPoint(x: finalOffset, y: 0), animated: false)
        })
    }
    

    private func setupConstraints() {
        NSLayoutConstraint.activate([
            mainScrollView.topAnchor.constraint(equalTo: view.topAnchor),
            mainScrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            mainScrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            mainScrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            stackView.topAnchor.constraint(equalTo: mainScrollView.contentLayoutGuide.topAnchor),
            stackView.leadingAnchor.constraint(equalTo: mainScrollView.contentLayoutGuide.leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: mainScrollView.contentLayoutGuide.trailingAnchor),
            stackView.bottomAnchor.constraint(equalTo: mainScrollView.contentLayoutGuide.bottomAnchor),
            stackView.heightAnchor.constraint(equalTo: mainScrollView.frameLayoutGuide.heightAnchor),
            
            closeButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            closeButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            
            pageControl.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20),
            pageControl.centerXAnchor.constraint(equalTo: view.centerXAnchor)
        ])
    }
    
    private func setupGallery() {
        for url in imageUrls {
            let zoomView = ZoomableScrollView(imageUrl: url)
            zoomableViews.append(zoomView)
            stackView.addArrangedSubview(zoomView)
            zoomView.widthAnchor.constraint(equalTo: mainScrollView.frameLayoutGuide.widthAnchor).isActive = true
        }
    }
    
    // MARK: - Gestures
    private func setupPanGesture() {
        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(handlePanGesture(_:)))
        panGesture.delegate = self
        view.addGestureRecognizer(panGesture)
    }
    
    private var isCurrentPageZoomed: Bool {
        guard currentPageIndex >= 0 && currentPageIndex < zoomableViews.count else { return false }
        return zoomableViews[currentPageIndex].zoomScale > 1.0
    }
    
    @objc private func handlePanGesture(_ gesture: UIPanGestureRecognizer) {
        guard !isCurrentPageZoomed else { return }
        
        let translation = gesture.translation(in: view)
        let velocity = gesture.velocity(in: view)
        let percentage = min(1.0, abs(translation.y) / (view.bounds.height / 2))
        
        switch gesture.state {
        case .changed:
            mainScrollView.transform = CGAffineTransform(translationX: 0, y: translation.y)
            let alpha = max(0.0, 1.0 - percentage)
            view.backgroundColor = UIColor.black.withAlphaComponent(alpha)
            closeButton.alpha = alpha
            
        case .ended, .cancelled:
            if abs(translation.y) > swipeDistanceThreshold || abs(velocity.y) > swipeVelocityThreshold {
                let isMovingDown = translation.y > 0 || velocity.y > 0
                let offScreenY = isMovingDown ? view.bounds.height : -view.bounds.height
                
                UIView.animate(withDuration: dismissAnimationDuration, delay: 0, options: .curveLinear, animations: {
                    self.mainScrollView.transform = CGAffineTransform(translationX: 0, y: offScreenY)
                    self.view.backgroundColor = .clear
                    self.closeButton.alpha = 0
                }) { _ in
                    self.onDismiss?(self.currentPageIndex)
                    self.dismiss(animated: false)
                }
            } else {
                UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.8, initialSpringVelocity: 1, options: .curveEaseInOut, animations: {
                    self.mainScrollView.transform = .identity
                    self.view.backgroundColor = .black
                    self.closeButton.alpha = 1.0
                })
            }
        default: break
        }
    }
    
    // MARK: - Actions
    @objc private func closeTapped() {
        onDismiss?(currentPageIndex)
        dismiss(animated: true)
    }
}

// MARK: - UIScrollViewDelegate
extension FullScreenGalleryViewController: UIScrollViewDelegate {
    
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard !isRotating else { return }
        
        let pageWidth = scrollView.bounds.width
        guard pageWidth > 0 else { return }
        
        let newPage = Int(round(scrollView.contentOffset.x / pageWidth))
        
        if newPage != currentPageIndex && newPage >= 0 && newPage < imageUrls.count {
            currentPageIndex = newPage
            pageControl.currentPage = currentPageIndex
        }
    }
}

// MARK: - UIGestureRecognizerDelegate
extension FullScreenGalleryViewController: UIGestureRecognizerDelegate {
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return true }
        let velocity = pan.velocity(in: view)
        return abs(velocity.y) > abs(velocity.x)
    }
}
