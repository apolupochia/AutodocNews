//
//  NewsFeedCell.swift
//  AutodocNews
//
//  Created by Алексей Виноградов on 02.06.2026.
//

import UIKit


protocol NewsFeedCellDelegate: AnyObject {
    func didTapExpand(for cell: NewsFeedCell)
    func didTapImage(for cell: NewsFeedCell, imageUrls: [String], tappedIndex: Int)
    func didTapCopyLink()
    func didTapShare(url: URL)
}


final class NewsFeedCell: UICollectionViewCell {
    static let reuseIdentifier = "NewsFeedCell"
    
    weak var delegate: NewsFeedCellDelegate?
    private var currentImageUrls: [String] = []
    
    private var previousSize: CGSize = .zero
    
    
    private var isExpanded = false
    private var hasExternalFullText = false
    

    private let containerView: UIView = {
        let view = UIView()
        view.backgroundColor = .secondarySystemBackground
        view.layer.cornerRadius = 16
        view.clipsToBounds = true
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    private let categoryContainer: UIView = {
        let view = UIView()
        view.layer.cornerRadius = 14
        view.layer.borderWidth = 1.0
        view.layer.borderColor = UIColor.systemGray4.cgColor
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    private let categoryLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 13, weight: .medium)
        label.textColor = .secondaryLabel
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private lazy var categoryWrapper: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [categoryContainer, UIView()])
        stack.axis = .horizontal
        return stack
    }()
    
    private lazy var optionsButton: UIButton = {
        let button = UIButton(type: .system)
        button.setImage(UIImage(systemName: "ellipsis.circle.fill"), for: .normal)
        button.tintColor = .tertiaryLabel
        button.showsMenuAsPrimaryAction = true
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        return button
    }()
    
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 18, weight: .bold)
        label.numberOfLines = 0
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return label
    }()
    
    private let dateLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 13, weight: .regular)
        label.textColor = .secondaryLabel
        return label
    }()
    
    private lazy var descriptionTextView: UITextView = {
        let textView = UITextView()
        textView.font = .systemFont(ofSize: 15, weight: .regular)
        textView.textColor = .label
        textView.backgroundColor = .clear
        textView.isEditable = false
        textView.isScrollEnabled = false
        textView.textContainerInset = .zero
        textView.textContainer.lineFragmentPadding = 0
        textView.dataDetectorTypes = .link
        textView.linkTextAttributes = [.foregroundColor: UIColor.systemBlue]
        textView.delegate = self
        
        textView.textContainer.maximumNumberOfLines = 3
        textView.textContainer.lineBreakMode = .byTruncatingTail
        
        return textView
    }()
    
    private lazy var expandButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Показать полностью...", for: .normal)
        button.setTitleColor(.systemRed, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        button.contentHorizontalAlignment = .left
        
        var config = UIButton.Configuration.plain()
        config.contentInsets = .zero
        button.configuration = config
        button.addTarget(self, action: #selector(expandTapped), for: .touchUpInside)
        return button
    }()
    

    private let galleryContainerView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    private lazy var galleryScrollView: UIScrollView = {
        let sv = UIScrollView()
        sv.isPagingEnabled = true
        sv.showsHorizontalScrollIndicator = false
        sv.layer.cornerRadius = 12
        sv.clipsToBounds = true
        sv.delegate = self
        sv.translatesAutoresizingMaskIntoConstraints = false
        return sv
    }()
    
    private let galleryStackView: UIStackView = {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.distribution = .fillEqually
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()
    
    private let pageControl: UIPageControl = {
        let pc = UIPageControl()
        pc.currentPageIndicatorTintColor = .white
        pc.pageIndicatorTintColor = UIColor.white.withAlphaComponent(0.5)
        pc.hidesForSinglePage = true
        pc.translatesAutoresizingMaskIntoConstraints = false
        return pc
    }()
    
    private let contentStackView: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()
    

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    

    
    override func layoutSubviews() {
        super.layoutSubviews()
        layoutCollection()
        layoutDescriptionText()
        
    }
    
    private func layoutCollection()
    {
        guard !currentImageUrls.isEmpty else { return }
        guard !galleryScrollView.isDragging && !galleryScrollView.isDecelerating else { return }
        
        let currentWidth = self.contentView.bounds.width - 32
        guard currentWidth > 0 else { return }
        
        if previousSize.width != currentWidth {
            previousSize = self.contentView.bounds.size
            
            UIView.performWithoutAnimation {
                
                self.galleryScrollView.isPagingEnabled = false
                
                self.galleryScrollView.layoutIfNeeded()
                self.galleryStackView.layoutIfNeeded()
                
                let expectedOffset = currentWidth * CGFloat(self.pageControl.currentPage)
                
                self.galleryScrollView.contentOffset = CGPoint(x: expectedOffset, y: 0)
                
                self.galleryScrollView.isPagingEnabled = true
            }
        }
    }
    
    private func layoutDescriptionText()
    {
        let textViewWidth = self.contentView.bounds.width - 32
        if textViewWidth > 0 {
            let padding = descriptionTextView.textContainer.lineFragmentPadding * 2
            let targetWidth = textViewWidth - padding
            let maxSize = CGSize(width: targetWidth, height: .greatestFiniteMagnitude)
            
            let totalTextHeight: CGFloat
            if let attributedText = descriptionTextView.attributedText {
                totalTextHeight = attributedText.boundingRect(with: maxSize, options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil).height
            } else {
                let font = descriptionTextView.font ?? UIFont.systemFont(ofSize: 16)
                let text = descriptionTextView.text ?? ""
                totalTextHeight = (text as NSString).boundingRect(with: maxSize, options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: [.font: font], context: nil).height
            }
            
            let font = descriptionTextView.font ?? UIFont.systemFont(ofSize: 16)
            let heightOfFourLines = font.lineHeight * 4
            
            let textExceedsFourLines = totalTextHeight > (heightOfFourLines + 2)
            
            let hasMoreText = textExceedsFourLines || hasExternalFullText
            
            expandButton.isHidden = isExpanded || !hasMoreText
        }
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        titleLabel.text = nil
        descriptionTextView.text = nil
        descriptionTextView.attributedText = nil
        
        galleryStackView.arrangedSubviews.forEach { view in
            if let iv = view as? AsyncImageView {
                iv.setImage(from: nil)
                iv.isHidden = true
            }
        }
        currentImageUrls.removeAll()
        
        galleryScrollView.contentOffset = .zero
        pageControl.currentPage = 0
    }
    

    private func setupUI() {
        contentView.backgroundColor = .clear
        contentView.addSubview(containerView)
        containerView.addSubview(contentStackView)
        
        categoryContainer.addSubview(categoryLabel)
        NSLayoutConstraint.activate([
            categoryLabel.topAnchor.constraint(equalTo: categoryContainer.topAnchor, constant: 6),
            categoryLabel.bottomAnchor.constraint(equalTo: categoryContainer.bottomAnchor, constant: -6),
            categoryLabel.leadingAnchor.constraint(equalTo: categoryContainer.leadingAnchor, constant: 12),
            categoryLabel.trailingAnchor.constraint(equalTo: categoryContainer.trailingAnchor, constant: -12)
        ])
        
        let headerStack = UIStackView(arrangedSubviews: [titleLabel, optionsButton])
        headerStack.axis = .horizontal
        headerStack.alignment = .top
        headerStack.spacing = 12
        
        galleryContainerView.addSubview(galleryScrollView)
        galleryContainerView.addSubview(pageControl)
        galleryScrollView.addSubview(galleryStackView)
        
        NSLayoutConstraint.activate([
            galleryScrollView.topAnchor.constraint(equalTo: galleryContainerView.topAnchor),
            galleryScrollView.leadingAnchor.constraint(equalTo: galleryContainerView.leadingAnchor),
            galleryScrollView.trailingAnchor.constraint(equalTo: galleryContainerView.trailingAnchor),
            galleryScrollView.bottomAnchor.constraint(equalTo: galleryContainerView.bottomAnchor),
            
            galleryStackView.topAnchor.constraint(equalTo: galleryScrollView.contentLayoutGuide.topAnchor),
            galleryStackView.leadingAnchor.constraint(equalTo: galleryScrollView.contentLayoutGuide.leadingAnchor),
            galleryStackView.trailingAnchor.constraint(equalTo: galleryScrollView.contentLayoutGuide.trailingAnchor),
            galleryStackView.bottomAnchor.constraint(equalTo: galleryScrollView.contentLayoutGuide.bottomAnchor),
            galleryStackView.heightAnchor.constraint(equalTo: galleryScrollView.frameLayoutGuide.heightAnchor),
            
            pageControl.bottomAnchor.constraint(equalTo: galleryContainerView.bottomAnchor, constant: -8),
            pageControl.centerXAnchor.constraint(equalTo: galleryContainerView.centerXAnchor)
        ])
        
        contentStackView.addArrangedSubview(headerStack)
        contentStackView.addArrangedSubview(dateLabel)
        contentStackView.addArrangedSubview(descriptionTextView)
        contentStackView.addArrangedSubview(expandButton)
        contentStackView.addArrangedSubview(galleryContainerView)
        contentStackView.addArrangedSubview(categoryWrapper)
        
        contentStackView.setCustomSpacing(4, after: headerStack)
        contentStackView.setCustomSpacing(12, after: dateLabel)
        contentStackView.setCustomSpacing(8, after: descriptionTextView)
        contentStackView.setCustomSpacing(16, after: expandButton)
        contentStackView.setCustomSpacing(16, after: galleryContainerView)
        
        NSLayoutConstraint.activate([
            containerView.topAnchor.constraint(equalTo: contentView.topAnchor),
            containerView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            containerView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            containerView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            
            contentStackView.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 16),
            contentStackView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 16),
            contentStackView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -16),
            contentStackView.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -16),
            
            galleryContainerView.heightAnchor.constraint(equalTo: galleryScrollView.widthAnchor, multiplier: 0.6)
        ])
    }
    
    // MARK: - Configuration
    func configure(with item: NewsItem, isExpanded: Bool) {
        
        self.isExpanded = isExpanded
        self.hasExternalFullText = item.fullTextHtml != nil
        
        titleLabel.text = item.title
        dateLabel.text = item.formattedDate
        
        if let attrStr = item.precomputedText {
            descriptionTextView.attributedText = attrStr
        } else if let desc = item.description {
            descriptionTextView.attributedText = nil
            descriptionTextView.text = desc
        } else {
            descriptionTextView.attributedText = nil
            descriptionTextView.text = ""
        }
        
        descriptionTextView.textContainer.maximumNumberOfLines = isExpanded ? 0 : 4
        descriptionTextView.invalidateIntrinsicContentSize()
        
        if let category = item.categoryType, !category.isEmpty {
            categoryWrapper.isHidden = false
            categoryLabel.text = category
        } else {
            categoryWrapper.isHidden = true
        }
        
        setupContextMenu(url: item.fullUrl)
        configureGallery(with: item)
        
        setNeedsLayout()
    }
    
    private func configureGallery(with item: NewsItem) {
        let urls: [String]
        if let gallery = item.galleryImages, !gallery.isEmpty {
            urls = gallery
        } else if let mainUrl = item.titleImageUrl {
            urls = [mainUrl]
        } else {
            urls = []
        }
        
        currentImageUrls = urls
        
        if urls.isEmpty {
            galleryContainerView.isHidden = true
            pageControl.isHidden = true
        } else {
            galleryContainerView.isHidden = false
            pageControl.isHidden = false
            pageControl.numberOfPages = urls.count
            pageControl.currentPage = 0
            galleryScrollView.setContentOffset(.zero, animated: false)
            
            while galleryStackView.arrangedSubviews.count < urls.count {
                let iv = AsyncImageView(frame: .zero)
                iv.intendedContentMode = .scaleAspectFill
                iv.clipsToBounds = true
                iv.backgroundColor = .systemGray5
                iv.isUserInteractionEnabled = true
                
                let tap = UITapGestureRecognizer(target: self, action: #selector(imageTapped(_:)))
                iv.addGestureRecognizer(tap)
                
                galleryStackView.addArrangedSubview(iv)
                iv.widthAnchor.constraint(equalTo: galleryScrollView.widthAnchor).isActive = true
            }
            
            for (index, view) in galleryStackView.arrangedSubviews.enumerated() {
                guard let iv = view as? AsyncImageView else { continue }
                
                if index < urls.count {
                    iv.isHidden = false
                    iv.tag = index
                    iv.setImage(from: urls[index])
                } else {
                    iv.isHidden = true
                    iv.image = nil
                    iv.setImage(from: nil)
                }
            }
        }
    }
    
    // MARK: - Public Methods
    func scrollToPage(_ index: Int) {
        guard index < currentImageUrls.count else { return }
        
        pageControl.currentPage = index
        
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            self.layoutIfNeeded()
            
            let pageWidth = self.galleryScrollView.bounds.width
            guard pageWidth > 0 else { return }
            
            let expectedOffset = pageWidth * CGFloat(index)
            self.galleryScrollView.setContentOffset(CGPoint(x: expectedOffset, y: 0), animated: false)
        }
    }
    
    
    // MARK: - Private Methods
    private func setupContextMenu(url: String?) {
        guard let url = url, let validUrl = URL(string: url) else { return }
        
        let copyAction = UIAction(title: "Скопировать ссылку", image: UIImage(systemName: "link")) { [weak self] _ in
            UIPasteboard.general.url = validUrl
            self?.delegate?.didTapCopyLink()
        }
        
        let shareAction = UIAction(title: "Поделиться", image: UIImage(systemName: "square.and.arrow.up")) { [weak self] _ in
            self?.delegate?.didTapShare(url: validUrl)
        }
        
        optionsButton.menu = UIMenu(title: "", children: [copyAction, shareAction])
    }
    
    // MARK: - Actions
    @objc private func expandTapped() {
        delegate?.didTapExpand(for: self)
    }
    
    @objc private func imageTapped(_ sender: UITapGestureRecognizer) {
        guard let index = sender.view?.tag else { return }
        delegate?.didTapImage(for: self, imageUrls: currentImageUrls, tappedIndex: index)
    }
}

// MARK: - UIScrollViewDelegate
extension NewsFeedCell: UIScrollViewDelegate {
    func scrollViewDidScroll(_ scrollView: UIScrollView) {

        guard scrollView.isDragging || scrollView.isDecelerating else { return }
        
        let pageWidth = scrollView.bounds.width
        guard pageWidth > 0 else { return }
        
        
        let currentPage = Int(round(scrollView.contentOffset.x / pageWidth))
        
        if pageControl.currentPage != currentPage {
            pageControl.currentPage = currentPage
        }
    }
}
// MARK: - UITextViewDelegate
extension NewsFeedCell: UITextViewDelegate {
    func textView(_ textView: UITextView, shouldInteractWith URL: URL, in characterRange: NSRange, interaction: UITextItemInteraction) -> Bool {
        UIApplication.shared.open(URL)
        return false
    }
}
