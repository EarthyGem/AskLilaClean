import UIKit

class WishSpreadViewController: UIViewController, UIScrollViewDelegate, ShuffleRitualDelegate {
    private let questionField = UITextField()
    private let askButton = UIButton(type: .system)
    private let resultLabel = UILabel()
    private let serviceSelector = UISegmentedControl(items: ["OpenAI", "Claude", "HuggingFace"])
    private let deckTypeSelector = UISegmentedControl(items: ["Church of Light", "Rider-Waite"])

    private var cardViews = [UIImageView]()
    private var currentDeckType: TarotDeckType = .churchOfLight
    private var dealtCards: [ChurchOfLightTarotCard] = []
    private var dealtRiderWaiteCards: [RiderWaiteTarotCard] = []
    private var deckManager = ChurchOfLightDeckManager()
    private var riderWaiteDeckManager = RiderWaiteDeckManager()
    private var question: String = ""
    private var shuffledDeck: [ChurchOfLightTarotCard] = []
    private var shuffledRiderWaiteDeck: [RiderWaiteTarotCard] = []

    private let scrollView = UIScrollView()
    private let spreadContainer = UIView()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        title = "Wish Spread"

        for _ in 0..<15 {
            let cardView = UIImageView()
            cardView.image = UIImage(named: "col_cardBack")
            cardView.contentMode = .scaleAspectFit
            cardView.layer.cornerRadius = 8
            cardView.clipsToBounds = true
            cardViews.append(cardView)
        }

        setupUI()
        layoutWishCards(in: spreadContainer)
    }

    private func setupUI() {
        scrollView.delegate = self
        scrollView.minimumZoomScale = 1.0
        scrollView.maximumZoomScale = 3.0
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        spreadContainer.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(spreadContainer)
        view.addSubview(scrollView)

        serviceSelector.selectedSegmentIndex = 0
        serviceSelector.addTarget(self, action: #selector(serviceChanged), for: .valueChanged)
        deckTypeSelector.selectedSegmentIndex = 0
        deckTypeSelector.addTarget(self, action: #selector(deckTypeChanged), for: .valueChanged)
        serviceSelector.translatesAutoresizingMaskIntoConstraints = false
        deckTypeSelector.translatesAutoresizingMaskIntoConstraints = false
        questionField.placeholder = "Enter your wish for the Wish Spread"
        questionField.borderStyle = .roundedRect
        askButton.setTitle("Ask the Cards", for: .normal)
        questionField.translatesAutoresizingMaskIntoConstraints = false
        askButton.translatesAutoresizingMaskIntoConstraints = false
        resultLabel.translatesAutoresizingMaskIntoConstraints = false
        resultLabel.numberOfLines = 0
        resultLabel.textAlignment = .left
        resultLabel.font = UIFont.systemFont(ofSize: 16)
        askButton.addTarget(self, action: #selector(handleAsk), for: .touchUpInside)

        [serviceSelector, deckTypeSelector, questionField, askButton, resultLabel].forEach {
            view.addSubview($0)
        }

        NSLayoutConstraint.activate([
            serviceSelector.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            serviceSelector.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),

            deckTypeSelector.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            deckTypeSelector.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            deckTypeSelector.leadingAnchor.constraint(equalTo: serviceSelector.trailingAnchor, constant: 10),

            questionField.topAnchor.constraint(equalTo: serviceSelector.bottomAnchor, constant: 10),
            questionField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            questionField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),

            askButton.topAnchor.constraint(equalTo: questionField.bottomAnchor, constant: 10),
            askButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            scrollView.topAnchor.constraint(equalTo: askButton.bottomAnchor, constant: 10),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            spreadContainer.widthAnchor.constraint(equalTo: scrollView.widthAnchor),
            spreadContainer.heightAnchor.constraint(equalToConstant: 500)
        ])
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        return spreadContainer
    }

    private func layoutWishCards(in container: UIView) {
        let cardWidth: CGFloat = 30
        let cardHeight: CGFloat = 50
        let spacing: CGFloat = 8

        let centerX = UIScreen.main.bounds.width / 2
        let startY: CGFloat = 30

        func placeCard(_ i: Int, x: CGFloat, y: CGFloat) {
            let card = cardViews[i]
            card.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview(card)
            NSLayoutConstraint.activate([
                card.widthAnchor.constraint(equalToConstant: cardWidth),
                card.heightAnchor.constraint(equalToConstant: cardHeight),
                card.centerXAnchor.constraint(equalTo: container.leadingAnchor, constant: x),
                card.topAnchor.constraint(equalTo: container.topAnchor, constant: y)
            ])
        }

        // 4–5–6 (wish intention, top)
        for i in 3...5 {
            let offset = CGFloat(i - 4)
            placeCard(i, x: centerX + offset * (cardWidth + spacing), y: startY)
        }

        // 13–14–15 (what will be realized) — drop lower
        let middleY = startY + cardHeight + 70
        for i in 12...14 {
            let offset = CGFloat(i - 13)
            placeCard(i, x: centerX + offset * (cardWidth + spacing), y: middleY)
        }

        // Wish card (W) — overlapping 4–5–6 and above 13–14–15
        let wishCard = UIImageView()
        wishCard.image = UIImage(named: "wish_card") ?? UIImage(named: "col_cardBack")
        wishCard.contentMode = .scaleAspectFit
        wishCard.layer.cornerRadius = 8
        wishCard.clipsToBounds = true
        container.addSubview(wishCard)
        wishCard.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            wishCard.widthAnchor.constraint(equalToConstant: cardWidth),
            wishCard.heightAnchor.constraint(equalToConstant: cardHeight),
            wishCard.centerXAnchor.constraint(equalTo: container.leadingAnchor, constant: centerX),
            wishCard.bottomAnchor.constraint(equalTo: cardViews[13].topAnchor, constant: 10) // slight overlap
        ])

        // 1–2–3 (surrounding you) — to the left, higher and spaced away from center
        let sideY = middleY - cardHeight * 0.4
        let leftGroupOffset: CGFloat = 4.4
        for i in 0...2 {
            let offset = CGFloat(2 - i)
            placeCard(i, x: centerX - (cardWidth + spacing) * leftGroupOffset + offset * (cardWidth + spacing), y: sideY)
        }
        // 7–8–9 (opposition) — to the right
        for i in 6...8 {
            let offset = CGFloat(i - 7)
            placeCard(i, x: centerX + (cardWidth + spacing) * 3.4 + offset * (cardWidth + spacing), y: sideY)
        }

        // 10–11–12 (comes to your home) — below center
        let bottomY = middleY + cardHeight + 40
        for i in 9...11 {
            let offset = CGFloat(i - 10)
            placeCard(i, x: centerX + offset * (cardWidth + spacing), y: bottomY)
        }
    }


    @objc private func handleAsk() {
        view.endEditing(true)
        question = questionField.text ?? ""
        guard !question.isEmpty else {
            resultLabel.text = "Please enter your wish."
            return
        }

        // Reset cards to show backs
        let backImageName = currentDeckType == .churchOfLight ? "col_cardBack" : "rw_cardBack"
        for cardView in cardViews {
            cardView.image = UIImage(named: backImageName)
            cardView.transform = .identity
        }

        resultLabel.text = "Preparing shuffle ritual..."
        launchShuffleRitual()
    }

    private func launchShuffleRitual() {
        let shuffleVC: ShuffleRitualViewController

        switch currentDeckType {
        case .churchOfLight:
            deckManager = ChurchOfLightDeckManager()
            shuffleVC = ShuffleRitualViewController(
                churchOfLightDeck: deckManager.deck,
                deckType: .churchOfLight
            )
        case .riderWaite:
            riderWaiteDeckManager = RiderWaiteDeckManager()
            shuffleVC = ShuffleRitualViewController(
                riderWaiteDeck: riderWaiteDeckManager.deck,
                deckType: .riderWaite
            )
        }

        shuffleVC.delegate = self
        shuffleVC.modalPresentationStyle = .fullScreen
        present(shuffleVC, animated: true, completion: nil)
    }

    @objc private func serviceChanged() {
        switch serviceSelector.selectedSegmentIndex {
        case 0:
            TarotAIServiceManager.shared.currentProvider = .openAI
        case 1:
            TarotAIServiceManager.shared.currentProvider = .claude
        case 2:
            TarotAIServiceManager.shared.currentProvider = .huggingFace
        default:
            break
        }
    }

    @objc private func deckTypeChanged() {
        currentDeckType = deckTypeSelector.selectedSegmentIndex == 0 ? .churchOfLight : .riderWaite
        let backImageName = currentDeckType == .churchOfLight ? "col_cardBack" : "rw_cardBack"
        for cardView in cardViews {
            cardView.image = UIImage(named: backImageName)
            cardView.transform = .identity
        }
    }

    // MARK: - ShuffleRitualDelegate
    func shuffleRitualDidComplete(shuffledDeck: [ChurchOfLightTarotCard]) {
        self.shuffledDeck = shuffledDeck
        dealtCards = Array(shuffledDeck.prefix(15))
        resultLabel.text = "Reading..."
        dealAndInterpretCards()
    }

    func shuffleRitualDidCompleteRiderWaite(shuffledDeck: [RiderWaiteTarotCard]) {
        self.shuffledRiderWaiteDeck = shuffledDeck
        dealtRiderWaiteCards = Array(shuffledDeck.prefix(15))
        resultLabel.text = "Reading..."
        dealAndInterpretRiderWaiteCards()
    }

    private func dealAndInterpretCards() {
        // Flip cards with animation
        for (i, card) in dealtCards.enumerated() {
            let cardView = cardViews[i]
            let imageName = getChurchOfLightImageName(for: card)

            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.15) {
                UIView.transition(with: cardView, duration: 0.3, options: .transitionFlipFromLeft) {
                    cardView.image = UIImage(named: imageName)
                    if card.isReversed {
                        cardView.transform = CGAffineTransform(rotationAngle: .pi)
                    }
                }
            }
        }

        // Interpret after all cards are dealt
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(dealtCards.count) * 0.15 + 0.5) {
            self.interpretWishSpreadChurchOfLight()
        }
    }

    private func dealAndInterpretRiderWaiteCards() {
        // Flip cards with animation
        for (i, card) in dealtRiderWaiteCards.enumerated() {
            let cardView = cardViews[i]
            let imageName = getRiderWaiteImageName(for: card)

            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.15) {
                UIView.transition(with: cardView, duration: 0.3, options: .transitionFlipFromLeft) {
                    cardView.image = UIImage(named: imageName)
                    if card.isReversed {
                        cardView.transform = CGAffineTransform(rotationAngle: .pi)
                    }
                }
            }
        }

        // Interpret after all cards are dealt
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(dealtRiderWaiteCards.count) * 0.15 + 0.5) {
            self.interpretWishSpreadRiderWaite()
        }
    }

    private func interpretWishSpreadChurchOfLight() {
        let cardNames = dealtCards.map { "\($0.name)\($0.isReversed ? " (Reversed)" : "")" }
        let promptBuilder = WishPromptBuilder()
        let prompt = promptBuilder.buildPrompt(question: question, cardNames: cardNames, deckType: .churchOfLight)

        TarotAIServiceManager.shared.currentService.generateTarotReading(prompt: prompt) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let answer):
                    self?.resultLabel.text = answer.trimmingCharacters(in: .whitespacesAndNewlines)
                case .failure(let error):
                    self?.resultLabel.text = "Error: \(error.localizedDescription)"
                }
            }
        }
    }

    private func interpretWishSpreadRiderWaite() {
        let cardNames = dealtRiderWaiteCards.map { "\($0.name)\($0.isReversed ? " (Reversed)" : "")" }
        let promptBuilder = WishPromptBuilder()
        let prompt = promptBuilder.buildPrompt(question: question, cardNames: cardNames, deckType: .riderWaite)

        TarotAIServiceManager.shared.currentService.generateTarotReading(prompt: prompt) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let answer):
                    self?.resultLabel.text = answer.trimmingCharacters(in: .whitespacesAndNewlines)
                case .failure(let error):
                    self?.resultLabel.text = "Error: \(error.localizedDescription)"
                }
            }
        }
    }

    // Image name mapping (same as other view controllers)
    private func getChurchOfLightImageName(for card: ChurchOfLightTarotCard) -> String {
        guard let arcanum = card.arcanum else { return "col_cardBack" }

        if arcanum.contains(where: { $0.isNumber || $0 == "0" }) {
            // Major Arcana
            let number = arcanum.trimmingCharacters(in: .letters).trimmingCharacters(in: .whitespaces)
            if let num = Int(number) {
                return String(format: "col_major%02d", num)
            } else if arcanum == "0" {
                return "col_major00"
            }
        }

        // Minor Arcana
        if let suit = card.suit {
            let suitLetter: String
            switch suit.lowercased() {
            case "scepters", "wands": suitLetter = "w"
            case "cups": suitLetter = "c"
            case "coins", "pentacles": suitLetter = "p"
            case "swords": suitLetter = "s"
            default: return "col_cardBack"
            }

            let name = card.name.lowercased()
            if name.contains("king") {
                return "col_\(suitLetter)k"
            } else if name.contains("queen") {
                return "col_\(suitLetter)q"
            } else if name.contains("knight") || name.contains("prince") {
                return "col_\(suitLetter)n"
            } else if name.contains("page") || name.contains("youth") {
                return "col_\(suitLetter)p"
            } else if name.contains("ace") {
                return "col_\(suitLetter)01"
            } else {
                for i in 2...10 {
                    if name.contains(String(i)) || name.contains(numberWord(i)) {
                        return String(format: "col_%@%02d", suitLetter, i)
                    }
                }
            }
        }

        return "col_cardBack"
    }

    private func getRiderWaiteImageName(for card: RiderWaiteTarotCard) -> String {
        guard let arcanum = card.arcanum else { return "rw_cardBack" }

        if let arcanumNum = Int(arcanum), arcanumNum >= 0 && arcanumNum <= 21 {
            return String(format: "rw_major%02d", arcanumNum)
        }

        if let suit = card.suit {
            let suitLetter: String
            switch suit.lowercased() {
            case "wands": suitLetter = "w"
            case "cups": suitLetter = "c"
            case "pentacles", "coins": suitLetter = "p"
            case "swords": suitLetter = "s"
            default: return "rw_cardBack"
            }

            let name = card.name.lowercased()
            if name.contains("king") {
                return "rw_\(suitLetter)k"
            } else if name.contains("queen") {
                return "rw_\(suitLetter)q"
            } else if name.contains("knight") {
                return "rw_\(suitLetter)n"
            } else if name.contains("page") || name.contains("youth") {
                return "rw_\(suitLetter)p"
            } else if name.contains("ace") {
                return "rw_\(suitLetter)01"
            } else {
                for i in 2...10 {
                    if name.contains(String(i)) || name.contains(numberWord(i)) {
                        return String(format: "rw_%@%02d", suitLetter, i)
                    }
                }
            }
        }

        return "rw_cardBack"
    }

    private func numberWord(_ num: Int) -> String {
        let words = ["", "", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
        return num < words.count ? words[num] : ""
    }
}

class WishPromptBuilder {
    func buildPrompt(question: String, cardNames: [String], deckType: TarotDeckType) -> String {
        var prompt = """
        # WISH SPREAD TAROT READING

        ## Question
        "\(question)"

        ## Spread
        The Wish Spread (15 cards + 1 optional significator)

        ## Interpretation Instructions:

        - **Cards 1–2–3** (Left): "This is what surrounds you."
        - **Cards 4–5–6** (Top): "This is your wish."
        - **Cards 7–8–9** (Right): "This is what opposes you."
        - **Cards 10–11–12** (Bottom): "This is what comes to your home."
        - **Cards 13–14–15** (Center): "This is what you will realize."

        ## Cards:
        """

        for (i, name) in cardNames.enumerated() {
            prompt += "\n- Card \(i + 1): \(name)"
        }

        prompt += """

        ## Special Rule:

        - If the **Nine of Cups** appears *outside cards 7–9*, the wish may be fulfilled.
        - If it appears in cards 7–9, the wish may be denied. The cards will show why.
        - If it is absent, interpret based on the general tone (positive = likely fulfilled, negative = not).

        ## Guidance:

        Read the spread with elegance and insight. Weave a narrative showing the querent's emotional journey, inner dynamics, and ultimate realization. Close with a reflection on the nature of their wish and the energies that support or challenge its manifestation.
        """

        return prompt
    }
}
