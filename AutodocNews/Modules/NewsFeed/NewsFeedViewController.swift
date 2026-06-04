//
//  NewsFeedViewController.swift
//  AutodocNews
//
//  Created by Алексей Виноградов on 02.06.2026.
//
import UIKit
import Combine


protocol NewsFeedCoordinatorDelegate: AnyObject {
    func showGallery(imageUrls: [String], startIndex: Int, onDismiss: @escaping (Int) -> Void)
    func showShareSheet(url: URL, sourceView: UIView)
}

final class NewsFeedViewController: UIViewController {
    
    weak var coordinator: NewsFeedCoordinatorDelegate?
    
    private typealias DataSource = UICollectionViewDiffableDataSource<NewsFeedSection, NewsItem>
    private typealias Snapshot = NSDiffableDataSourceSnapshot<NewsFeedSection, NewsItem>
    
    private let viewModel: NewsFeedViewModel
    private var dataSource: DataSource!
    private var cancellables = Set<AnyCancellable>()
    
    private var expandedItemIDs = Set<Int>()
    private var hasShownErrorAlert = false
    

    
    private lazy var refreshControl: UIRefreshControl = {
        let rc = UIRefreshControl()
        rc.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
        return rc
    }()
    
    private lazy var collectionView: UICollectionView = {
        let cv = UICollectionView(frame: .zero, collectionViewLayout: LayoutBuilder.createNewsFeedLayout())
        cv.backgroundColor = .systemBackground
        cv.translatesAutoresizingMaskIntoConstraints = false
        cv.delegate = self
        cv.register(NewsFeedCell.self, forCellWithReuseIdentifier: NewsFeedCell.reuseIdentifier)
        cv.register(LoadingFooterView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionFooter, withReuseIdentifier: LoadingFooterView.reuseIdentifier)
        
        cv.refreshControl = refreshControl
        return cv
    }()
    
    private lazy var loadingIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .large)
        indicator.hidesWhenStopped = true
        indicator.translatesAutoresizingMaskIntoConstraints = false
        return indicator
    }()
    
    private lazy var retryButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = "Повторить загрузку"
        config.image = UIImage(systemName: "arrow.clockwise")
        config.imagePadding = 8
        config.baseBackgroundColor = .systemGray5
        config.baseForegroundColor = .label
        config.cornerStyle = .medium
        
        let button = UIButton(configuration: config)
        button.isHidden = true
        button.addTarget(self, action: #selector(retryButtonTapped), for: .touchUpInside)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    

    init(viewModel: NewsFeedViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        configureDataSource()
        bindViewModel()
        
        viewModel.fetchInitialNews()
    }
    
    override var shouldAutorotate: Bool { return true }
    
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return UIDevice.current.userInterfaceIdiom == .pad ? .all : .portrait
    }
    
    private func setupUI() {
        title = "Новости"
        view.backgroundColor = .systemBackground
        
        view.addSubview(collectionView)
        view.addSubview(loadingIndicator)
        view.addSubview(retryButton)
        
        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            loadingIndicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            loadingIndicator.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            
            retryButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            retryButton.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }
    

    
    private func bindViewModel() {
        viewModel.$news
            .receive(on: DispatchQueue.main)
            .sink { [weak self] newsItems in
                self?.applySnapshot(with: newsItems)
            }
            .store(in: &cancellables)
        
        viewModel.$state
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                self?.handleState(state)
            }
            .store(in: &cancellables)
    }
    
    private func applySnapshot(with items: [NewsItem]) {
        var snapshot = Snapshot()
        snapshot.appendSections([.main])
        snapshot.appendItems(items)
        
        if #available(iOS 15.0, *) {
            snapshot.reconfigureItems(items)
        } else {
            snapshot.reloadItems(items)
        }
        
        dataSource.apply(snapshot, animatingDifferences: false)
    }
    
    private func handleState(_ state: NewsFeedState) {
        let footers = collectionView.visibleSupplementaryViews(ofKind: UICollectionView.elementKindSectionFooter)
        for footer in footers {
            if let f = footer as? LoadingFooterView {
                state == .paginating ? f.indicator.startAnimating() : f.indicator.stopAnimating()
            }
        }
        
        switch state {
        case .loading:
            if !refreshControl.isRefreshing {
                loadingIndicator.startAnimating()
                collectionView.isHidden = true
            }
            retryButton.isHidden = true
            hasShownErrorAlert = false
            
        case .loaded, .paginating:
            loadingIndicator.stopAnimating()
            refreshControl.endRefreshing()
            collectionView.isHidden = false
            retryButton.isHidden = true
            hasShownErrorAlert = false
            
        case .error(let message):
            loadingIndicator.stopAnimating()
            refreshControl.endRefreshing()
            
            if viewModel.news.isEmpty {
                collectionView.isHidden = true
                retryButton.isHidden = false
            } else {
                collectionView.isHidden = false
                retryButton.isHidden = true
            }
            
            if !hasShownErrorAlert {
                showErrorAlert(message: message)
                hasShownErrorAlert = true
            }
        case .idle: break
        }
    }
    
    private func showErrorAlert(message: String) {
        let alert = UIAlertController(title: "Ошибка", message: "Не удалось загрузить новости", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "ОК", style: .default))
        present(alert, animated: true)
    }
    
    // MARK: - Actions
    
    
    @objc private func handleRefresh() {
        expandedItemIDs.removeAll()
        hasShownErrorAlert = false
        viewModel.fetchInitialNews()
    }
    
    @objc private func retryButtonTapped() {
        hasShownErrorAlert = false
        viewModel.fetchInitialNews()
    }
}

// MARK: - Diffable Data Source
extension NewsFeedViewController {
    private func configureDataSource() {
        dataSource = DataSource(collectionView: collectionView) { [weak self] (collectionView, indexPath, newsItem) -> UICollectionViewCell? in
            guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: NewsFeedCell.reuseIdentifier, for: indexPath) as? NewsFeedCell,
                  let self = self else { return UICollectionViewCell() }
            
            cell.delegate = self
            let isExpanded = self.expandedItemIDs.contains(newsItem.id)
            
            cell.configure(with: newsItem, isExpanded: isExpanded)
            
            return cell
        }
        
        dataSource.supplementaryViewProvider = { [weak self] collectionView, kind, indexPath in
            guard kind == UICollectionView.elementKindSectionFooter else { return nil }
            let footer = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: LoadingFooterView.reuseIdentifier, for: indexPath) as? LoadingFooterView
            
            if self?.viewModel.state == .paginating {
                footer?.indicator.startAnimating()
            } else {
                footer?.indicator.stopAnimating()
            }
            return footer
        }
    }
}

// MARK: - CollectionView Delegate
extension NewsFeedViewController: UICollectionViewDelegate {
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        let offsetY = scrollView.contentOffset.y
        let contentHeight = scrollView.contentSize.height
        let height = scrollView.frame.size.height
        
        if offsetY > contentHeight - height * 1.5 {
            viewModel.loadNextPage()
        }
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
    }
}

// MARK: - Cell Delegate
extension NewsFeedViewController: NewsFeedCellDelegate {
    func didTapExpand(for cell: NewsFeedCell) {
        guard let indexPath = collectionView.indexPath(for: cell),
              let newsItem = dataSource.itemIdentifier(for: indexPath) else { return }
        
        if !expandedItemIDs.contains(newsItem.id) {
            expandedItemIDs.insert(newsItem.id)
            
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                var snapshot = self.dataSource.snapshot()
                if #available(iOS 15.0, *) {
                    snapshot.reconfigureItems([newsItem])
                } else {
                    snapshot.reloadItems([newsItem])
                }
                
                UIView.animate(withDuration: 0.5, delay: 0, usingSpringWithDamping: 0.6, initialSpringVelocity: 0.8, options: .curveEaseInOut, animations: {
                    self.dataSource.apply(snapshot, animatingDifferences: true)
                }, completion: nil)
            }
        }
    }
    
    func didTapImage(for cell: NewsFeedCell, imageUrls: [String], tappedIndex: Int) {
        coordinator?.showGallery(imageUrls: imageUrls, startIndex: tappedIndex) { [weak cell] finalIndex in
            cell?.scrollToPage(finalIndex)
        }
    }
    
    func didTapShare(url: URL) {
        coordinator?.showShareSheet(url: url, sourceView: self.view)
    }
    
    func didTapCopyLink() {
        showToast(message: "Ссылка скопирована")
    }
}

// MARK: - Toast Logic
extension NewsFeedViewController {
    private func showToast(message: String) {
        let toastContainer = UIView()
        toastContainer.backgroundColor = UIColor.black.withAlphaComponent(0.7)
        toastContainer.layer.cornerRadius = 20
        toastContainer.clipsToBounds = true
        toastContainer.translatesAutoresizingMaskIntoConstraints = false
        toastContainer.alpha = 0.0
        
        let toastLabel = UILabel()
        toastLabel.textColor = .white
        toastLabel.font = .systemFont(ofSize: 14, weight: .medium)
        toastLabel.textAlignment = .center
        toastLabel.text = message
        toastLabel.translatesAutoresizingMaskIntoConstraints = false
        
        toastContainer.addSubview(toastLabel)
        view.addSubview(toastContainer)
        
        NSLayoutConstraint.activate([
            toastContainer.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            toastContainer.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20),
            toastLabel.topAnchor.constraint(equalTo: toastContainer.topAnchor, constant: 10),
            toastLabel.bottomAnchor.constraint(equalTo: toastContainer.bottomAnchor, constant: -10),
            toastLabel.leadingAnchor.constraint(equalTo: toastContainer.leadingAnchor, constant: 20),
            toastLabel.trailingAnchor.constraint(equalTo: toastContainer.trailingAnchor, constant: -20)
        ])
        
        UIView.animate(withDuration: 0.3, animations: { toastContainer.alpha = 1.0 }) { _ in
            UIView.animate(withDuration: 0.3, delay: 2.0, options: .curveEaseOut, animations: {
                toastContainer.alpha = 0.0
            }) { _ in
                toastContainer.removeFromSuperview()
            }
        }
    }
}
