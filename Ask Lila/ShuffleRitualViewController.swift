//
//  ShuffleRitualViewController.swift
//  Ask Lila
//
//  Interactive Tarot Shuffle Ritual
//  Simulates authentic ceremonial shuffling:
//  - 3 rounds of shuffle
//  - Each round: cut deck into 3 piles
//  - User participates with left-hand tap
//  - User chooses which pile to reverse
//

import UIKit

// Protocol to communicate shuffled deck back to the calling view controller
protocol ShuffleRitualDelegate: AnyObject {
    func shuffleRitualDidComplete(shuffledDeck: [ChurchOfLightTarotCard])
    func shuffleRitualDidCompleteRiderWaite(shuffledDeck: [RiderWaiteTarotCard])
}

class ShuffleRitualViewController: UIViewController {

    // MARK: - Properties
    weak var delegate: ShuffleRitualDelegate?

    private var churchOfLightDeck: [ChurchOfLightTarotCard] = []
    private var riderWaiteDeck: [RiderWaiteTarotCard] = []
    private var currentDeckType: TarotDeckType = .churchOfLight

    private var currentRound = 0 // 0, 1, 2 for 3 rounds
    private var pile1: [Any] = []
    private var pile2: [Any] = []
    private var pile3: [Any] = []

    private var shufflePhase: ShufflePhase = .intro

    // MARK: - UI Elements
    private let titleLabel = UILabel()
    private let instructionLabel = UILabel()
    private let roundLabel = UILabel()

    private let deckImageView = UIImageView() // Visual representation of deck
    private let pile1ImageView = UIImageView()
    private let pile2ImageView = UIImageView()
    private let pile3ImageView = UIImageView()

    private let leftHandButton = UIButton(type: .system)
    private let pile1Button = UIButton(type: .system)
    private let pile2Button = UIButton(type: .system)
    private let pile3Button = UIButton(type: .system)

    private let progressView = UIProgressView(progressViewStyle: .default)

    // MARK: - Initialization
    init(churchOfLightDeck: [ChurchOfLightTarotCard]? = nil,
         riderWaiteDeck: [RiderWaiteTarotCard]? = nil,
         deckType: TarotDeckType) {
        super.init(nibName: nil, bundle: nil)

        self.currentDeckType = deckType

        if let colDeck = churchOfLightDeck {
            self.churchOfLightDeck = colDeck
        } else if deckType == .churchOfLight {
            self.churchOfLightDeck = ChurchOfLightDeckLibrary.fullDeck()
        }

        if let rwDeck = riderWaiteDeck {
            self.riderWaiteDeck = rwDeck
        } else if deckType == .riderWaite {
            let manager = RiderWaiteDeckManager()
            self.riderWaiteDeck = manager.deck
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.systemBackground
        title = "Shuffle Ritual"
        setupUI()
        updateUIForCurrentPhase()
    }

    // MARK: - Setup UI
    private func setupUI() {
        // Title
        titleLabel.text = "🔮 Tarot Shuffle Ritual"
        titleLabel.font = UIFont.systemFont(ofSize: 28, weight: .bold)
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(titleLabel)

        // Round indicator
        roundLabel.text = "Round 1 of 3"
        roundLabel.font = UIFont.systemFont(ofSize: 18, weight: .semibold)
        roundLabel.textAlignment = .center
        roundLabel.textColor = .systemPurple
        roundLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(roundLabel)

        // Instructions
        instructionLabel.text = "Prepare to shuffle the cards with intention"
        instructionLabel.font = UIFont.systemFont(ofSize: 16)
        instructionLabel.textAlignment = .center
        instructionLabel.numberOfLines = 0
        instructionLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(instructionLabel)

        // Progress bar
        progressView.progress = 0.0
        progressView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(progressView)

        // Deck image (visual representation)
        let backImageName = currentDeckType == .churchOfLight ? "col_cardBack" : "rw_cardBack"
        deckImageView.image = UIImage(named: backImageName)
        deckImageView.contentMode = .scaleAspectFit
        deckImageView.layer.cornerRadius = 12
        deckImageView.clipsToBounds = true
        deckImageView.layer.shadowColor = UIColor.black.cgColor
        deckImageView.layer.shadowOpacity = 0.3
        deckImageView.layer.shadowOffset = CGSize(width: 0, height: 4)
        deckImageView.layer.shadowRadius = 8
        deckImageView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(deckImageView)

        // Pile images (initially hidden)
        setupPileImageView(pile1ImageView, tag: 1)
        setupPileImageView(pile2ImageView, tag: 2)
        setupPileImageView(pile3ImageView, tag: 3)

        // Left hand button (for ceremonial cutting)
        leftHandButton.setTitle("✋ Tap with Left Hand to Cut", for: .normal)
        leftHandButton.titleLabel?.font = UIFont.systemFont(ofSize: 18, weight: .semibold)
        leftHandButton.backgroundColor = .systemIndigo
        leftHandButton.setTitleColor(.white, for: .normal)
        leftHandButton.layer.cornerRadius = 12
        leftHandButton.translatesAutoresizingMaskIntoConstraints = false
        leftHandButton.addTarget(self, action: #selector(leftHandTapped), for: .touchUpInside)
        leftHandButton.isHidden = true
        view.addSubview(leftHandButton)

        // Pile selection buttons
        setupPileButton(pile1Button, title: "Pile 1", tag: 1)
        setupPileButton(pile2Button, title: "Pile 2", tag: 2)
        setupPileButton(pile3Button, title: "Pile 3", tag: 3)

        // Layout constraints
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            titleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            roundLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
            roundLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            progressView.topAnchor.constraint(equalTo: roundLabel.bottomAnchor, constant: 10),
            progressView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 40),
            progressView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -40),
            progressView.heightAnchor.constraint(equalToConstant: 8),

            instructionLabel.topAnchor.constraint(equalTo: progressView.bottomAnchor, constant: 20),
            instructionLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 30),
            instructionLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -30),

            deckImageView.topAnchor.constraint(equalTo: instructionLabel.bottomAnchor, constant: 30),
            deckImageView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            deckImageView.widthAnchor.constraint(equalToConstant: 120),
            deckImageView.heightAnchor.constraint(equalToConstant: 180),

            // Pile images arranged horizontally
            pile1ImageView.topAnchor.constraint(equalTo: deckImageView.bottomAnchor, constant: 40),
            pile1ImageView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 30),
            pile1ImageView.widthAnchor.constraint(equalToConstant: 90),
            pile1ImageView.heightAnchor.constraint(equalToConstant: 135),

            pile2ImageView.centerYAnchor.constraint(equalTo: pile1ImageView.centerYAnchor),
            pile2ImageView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            pile2ImageView.widthAnchor.constraint(equalToConstant: 90),
            pile2ImageView.heightAnchor.constraint(equalToConstant: 135),

            pile3ImageView.centerYAnchor.constraint(equalTo: pile1ImageView.centerYAnchor),
            pile3ImageView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -30),
            pile3ImageView.widthAnchor.constraint(equalToConstant: 90),
            pile3ImageView.heightAnchor.constraint(equalToConstant: 135),

            // Left hand button
            leftHandButton.topAnchor.constraint(equalTo: deckImageView.bottomAnchor, constant: 30),
            leftHandButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            leftHandButton.widthAnchor.constraint(equalToConstant: 280),
            leftHandButton.heightAnchor.constraint(equalToConstant: 60),

            // Pile buttons below pile images
            pile1Button.topAnchor.constraint(equalTo: pile1ImageView.bottomAnchor, constant: 12),
            pile1Button.centerXAnchor.constraint(equalTo: pile1ImageView.centerXAnchor),
            pile1Button.widthAnchor.constraint(equalToConstant: 100),
            pile1Button.heightAnchor.constraint(equalToConstant: 50),

            pile2Button.topAnchor.constraint(equalTo: pile2ImageView.bottomAnchor, constant: 12),
            pile2Button.centerXAnchor.constraint(equalTo: pile2ImageView.centerXAnchor),
            pile2Button.widthAnchor.constraint(equalToConstant: 100),
            pile2Button.heightAnchor.constraint(equalToConstant: 50),

            pile3Button.topAnchor.constraint(equalTo: pile3ImageView.bottomAnchor, constant: 12),
            pile3Button.centerXAnchor.constraint(equalTo: pile3ImageView.centerXAnchor),
            pile3Button.widthAnchor.constraint(equalToConstant: 100),
            pile3Button.heightAnchor.constraint(equalToConstant: 50),
        ])
    }

    private func setupPileImageView(_ imageView: UIImageView, tag: Int) {
        let backImageName = currentDeckType == .churchOfLight ? "col_cardBack" : "rw_cardBack"
        imageView.image = UIImage(named: backImageName)
        imageView.contentMode = .scaleAspectFit
        imageView.layer.cornerRadius = 8
        imageView.clipsToBounds = true
        imageView.layer.borderWidth = 2
        imageView.layer.borderColor = UIColor.clear.cgColor
        imageView.tag = tag
        imageView.alpha = 0.0 // Hidden initially
        imageView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(imageView)
    }

    private func setupPileButton(_ button: UIButton, title: String, tag: Int) {
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        button.backgroundColor = .systemPurple
        button.setTitleColor(.white, for: .normal)
        button.layer.cornerRadius = 8
        button.tag = tag
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(pileSelected(_:)), for: .touchUpInside)
        button.isHidden = true
        view.addSubview(button)
    }

    // MARK: - Shuffle Phases
    enum ShufflePhase {
        case intro
        case readyToCut
        case pilesDisplayed
        case selectPileToReverse
        case shuffling
        case complete
    }

    // MARK: - Update UI Based on Phase
    private func updateUIForCurrentPhase() {
        switch shufflePhase {
        case .intro:
            roundLabel.text = "Round \(currentRound + 1) of 3"
            instructionLabel.text = "Focus on your question.\nWhen ready, you will cut the deck into three piles."
            progressView.setProgress(Float(currentRound) / 3.0, animated: true)

            // Show deck, hide everything else
            deckImageView.alpha = 1.0
            leftHandButton.isHidden = true
            hidePiles()

            // Auto-advance after 2 seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
                self?.shufflePhase = .readyToCut
                self?.updateUIForCurrentPhase()
            }

        case .readyToCut:
            instructionLabel.text = "Place your left hand on the screen\nand tap to cut the deck into three piles"
            leftHandButton.isHidden = false
            animatePulse(leftHandButton)

        case .pilesDisplayed:
            instructionLabel.text = "The deck has been cut into three piles.\nChoose which pile to reverse for this round."
            leftHandButton.isHidden = true
            showPiles()

        case .selectPileToReverse:
            instructionLabel.text = "Tap a pile to reverse it"
            showPileButtons()

        case .shuffling:
            instructionLabel.text = "Gathering the cards back together..."
            hidePileButtons()
            animateGatherPiles()

        case .complete:
            instructionLabel.text = "The shuffle ritual is complete.\nYour cards are ready."
            progressView.setProgress(1.0, animated: true)

            // Dismiss after 1.5 seconds and send deck back
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                self?.completeRitual()
            }
        }
    }

    // MARK: - Actions
    @objc private func leftHandTapped() {
        // Perform the cut
        cutDeckIntoThreePiles()
        shufflePhase = .pilesDisplayed
        updateUIForCurrentPhase()

        // After a moment, prompt pile selection
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.shufflePhase = .selectPileToReverse
            self?.updateUIForCurrentPhase()
        }
    }

    @objc private func pileSelected(_ sender: UIButton) {
        let pileNumber = sender.tag

        // Highlight selected pile
        highlightPile(pileNumber)

        // Reverse the selected pile
        reversePile(pileNumber)

        // Gather piles back together
        shufflePhase = .shuffling
        updateUIForCurrentPhase()
    }

    // MARK: - Shuffle Logic
    private func cutDeckIntoThreePiles() {
        // Perform initial shuffle for this round
        let deckToShuffle: [Any]
        if currentDeckType == .churchOfLight {
            churchOfLightDeck.shuffle()
            deckToShuffle = churchOfLightDeck
        } else {
            riderWaiteDeck.shuffle()
            deckToShuffle = riderWaiteDeck
        }

        // Cut into 3 roughly equal piles
        let deckCount = deckToShuffle.count
        let pile1Count = deckCount / 3
        let pile2Count = deckCount / 3
        let pile3Count = deckCount - pile1Count - pile2Count

        pile1 = Array(deckToShuffle[0..<pile1Count])
        pile2 = Array(deckToShuffle[pile1Count..<(pile1Count + pile2Count)])
        pile3 = Array(deckToShuffle[(pile1Count + pile2Count)..<deckCount])

        print("🔮 Cut deck into 3 piles: \(pile1Count), \(pile2Count), \(pile3Count)")
    }

    private func reversePile(_ pileNumber: Int) {
        // Reverse all cards in the selected pile
        switch pileNumber {
        case 1:
            if currentDeckType == .churchOfLight {
                pile1 = (pile1 as! [ChurchOfLightTarotCard]).map { card in
                    ChurchOfLightTarotCard(
                        name: card.name,
                        arcanum: card.arcanum,
                        astrological: card.astrological,
                        hebrew: card.hebrew,
                        color: card.color,
                        element: card.element,
                        metal: card.metal,
                        divinatory: card.divinatory,
                        innerMeaning: card.innerMeaning,
                        suit: card.suit,
                        isReversed: !card.isReversed
                    )
                }
            } else {
                pile1 = (pile1 as! [RiderWaiteTarotCard]).map { card in
                    RiderWaiteTarotCard(
                        name: card.name,
                        arcanum: card.arcanum,
                        element: card.element,
                        astrological: card.astrological,
                        keywords: card.keywords,
                        meaning: card.meaning,
                        reversedMeaning: card.reversedMeaning,
                        suit: card.suit,
                        isReversed: !card.isReversed
                    )
                }
            }
        case 2:
            if currentDeckType == .churchOfLight {
                pile2 = (pile2 as! [ChurchOfLightTarotCard]).map { card in
                    ChurchOfLightTarotCard(
                        name: card.name,
                        arcanum: card.arcanum,
                        astrological: card.astrological,
                        hebrew: card.hebrew,
                        color: card.color,
                        element: card.element,
                        metal: card.metal,
                        divinatory: card.divinatory,
                        innerMeaning: card.innerMeaning,
                        suit: card.suit,
                        isReversed: !card.isReversed
                    )
                }
            } else {
                pile2 = (pile2 as! [RiderWaiteTarotCard]).map { card in
                    RiderWaiteTarotCard(
                        name: card.name,
                        arcanum: card.arcanum,
                        element: card.element,
                        astrological: card.astrological,
                        keywords: card.keywords,
                        meaning: card.meaning,
                        reversedMeaning: card.reversedMeaning,
                        suit: card.suit,
                        isReversed: !card.isReversed
                    )
                }
            }
        case 3:
            if currentDeckType == .churchOfLight {
                pile3 = (pile3 as! [ChurchOfLightTarotCard]).map { card in
                    ChurchOfLightTarotCard(
                        name: card.name,
                        arcanum: card.arcanum,
                        astrological: card.astrological,
                        hebrew: card.hebrew,
                        color: card.color,
                        element: card.element,
                        metal: card.metal,
                        divinatory: card.divinatory,
                        innerMeaning: card.innerMeaning,
                        suit: card.suit,
                        isReversed: !card.isReversed
                    )
                }
            } else {
                pile3 = (pile3 as! [RiderWaiteTarotCard]).map { card in
                    RiderWaiteTarotCard(
                        name: card.name,
                        arcanum: card.arcanum,
                        element: card.element,
                        astrological: card.astrological,
                        keywords: card.keywords,
                        meaning: card.meaning,
                        reversedMeaning: card.reversedMeaning,
                        suit: card.suit,
                        isReversed: !card.isReversed
                    )
                }
            }
        default:
            break
        }

        print("🔮 Reversed pile \(pileNumber)")
    }

    private func gatherPilesBackTogether() {
        // Combine piles back into deck
        if currentDeckType == .churchOfLight {
            churchOfLightDeck = (pile1 as! [ChurchOfLightTarotCard]) +
                                 (pile2 as! [ChurchOfLightTarotCard]) +
                                 (pile3 as! [ChurchOfLightTarotCard])
        } else {
            riderWaiteDeck = (pile1 as! [RiderWaiteTarotCard]) +
                             (pile2 as! [RiderWaiteTarotCard]) +
                             (pile3 as! [RiderWaiteTarotCard])
        }

        // Clear piles
        pile1 = []
        pile2 = []
        pile3 = []

        // Move to next round or complete
        currentRound += 1
        if currentRound < 3 {
            shufflePhase = .intro
            updateUIForCurrentPhase()
        } else {
            shufflePhase = .complete
            updateUIForCurrentPhase()
        }
    }

    private func completeRitual() {
        // Send shuffled deck back to caller
        if currentDeckType == .churchOfLight {
            delegate?.shuffleRitualDidComplete(shuffledDeck: churchOfLightDeck)
        } else {
            delegate?.shuffleRitualDidCompleteRiderWaite(shuffledDeck: riderWaiteDeck)
        }

        dismiss(animated: true, completion: nil)
    }

    // MARK: - Animations
    private func showPiles() {
        UIView.animate(withDuration: 0.5, delay: 0, options: .curveEaseOut) {
            self.deckImageView.alpha = 0.0
            self.pile1ImageView.alpha = 1.0
            self.pile2ImageView.alpha = 1.0
            self.pile3ImageView.alpha = 1.0
        }
    }

    private func hidePiles() {
        pile1ImageView.alpha = 0.0
        pile2ImageView.alpha = 0.0
        pile3ImageView.alpha = 0.0
        pile1ImageView.layer.borderColor = UIColor.clear.cgColor
        pile2ImageView.layer.borderColor = UIColor.clear.cgColor
        pile3ImageView.layer.borderColor = UIColor.clear.cgColor
    }

    private func showPileButtons() {
        pile1Button.isHidden = false
        pile2Button.isHidden = false
        pile3Button.isHidden = false
    }

    private func hidePileButtons() {
        pile1Button.isHidden = true
        pile2Button.isHidden = true
        pile3Button.isHidden = true
    }

    private func highlightPile(_ pileNumber: Int) {
        // Reset all borders
        pile1ImageView.layer.borderColor = UIColor.clear.cgColor
        pile2ImageView.layer.borderColor = UIColor.clear.cgColor
        pile3ImageView.layer.borderColor = UIColor.clear.cgColor

        // Highlight selected
        let selectedColor = UIColor.systemGreen.cgColor
        switch pileNumber {
        case 1:
            pile1ImageView.layer.borderColor = selectedColor
        case 2:
            pile2ImageView.layer.borderColor = selectedColor
        case 3:
            pile3ImageView.layer.borderColor = selectedColor
        default:
            break
        }
    }

    private func animateGatherPiles() {
        UIView.animate(withDuration: 0.8, delay: 0.3, options: .curveEaseInOut, animations: {
            self.pile1ImageView.alpha = 0.0
            self.pile2ImageView.alpha = 0.0
            self.pile3ImageView.alpha = 0.0
            self.deckImageView.alpha = 1.0
        }) { _ in
            self.gatherPilesBackTogether()
        }
    }

    private func animatePulse(_ view: UIView) {
        UIView.animate(withDuration: 0.6, delay: 0, options: [.autoreverse, .repeat]) {
            view.transform = CGAffineTransform(scaleX: 1.05, y: 1.05)
        }
    }
}
