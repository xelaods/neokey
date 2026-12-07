import UIKit

private final class KeyButton: UIButton {
    var keyValue = ""

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesBegan(touches, with: event)
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        layer.shadowColor = UIColor.white.cgColor
        layer.shadowRadius = 11
        layer.shadowOpacity = 0.26
        layer.shadowOffset = .zero
        UIView.animate(withDuration: 0.11, delay: 0, options: [.allowUserInteraction, .curveEaseOut]) {
            self.transform = CGAffineTransform(scaleX: 0.94, y: 0.93)
            self.backgroundColor = UIColor.white.withAlphaComponent(0.27)
        }
        if let touch = touches.first { ripple(at: touch.location(in: self)) }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesEnded(touches, with: event)
        releaseFeedback()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesCancelled(touches, with: event)
        releaseFeedback()
    }

    private func releaseFeedback() {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        UIView.animate(withDuration: 0.22, delay: 0, usingSpringWithDamping: 0.72,
                       initialSpringVelocity: 0.4, options: [.allowUserInteraction]) {
            self.transform = .identity
            self.backgroundColor = UIColor.white.withAlphaComponent(
                ["地球儀", "ABC", "あいう", "123", "⇧", "⌫", "↵", "゛゜小"].contains(self.keyValue) ? 0.10 : 0.16)
            self.layer.shadowOpacity = 0
        }
    }

    private func ripple(at point: CGPoint) {
        guard bounds.width > 0 else { return }
        let ring = CAShapeLayer()
        let start = UIBezierPath(arcCenter: point, radius: 1, startAngle: 0,
                                 endAngle: 2 * .pi, clockwise: true).cgPath
        let finish = UIBezierPath(arcCenter: point, radius: max(bounds.width, bounds.height),
                                  startAngle: 0, endAngle: 2 * .pi, clockwise: true).cgPath
        ring.path = finish
        ring.fillColor = UIColor.clear.cgColor
        ring.strokeColor = UIColor.white.withAlphaComponent(0.35).cgColor
        ring.lineWidth = 1.5
        layer.addSublayer(ring)
        let expansion = CABasicAnimation(keyPath: "path")
        expansion.fromValue = start
        expansion.toValue = finish
        expansion.duration = 0.32
        expansion.timingFunction = CAMediaTimingFunction(name: .easeOut)
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0.8
        fade.toValue = 0
        fade.duration = 0.32
        let group = CAAnimationGroup()
        group.animations = [expansion, fade]
        group.duration = 0.32
        ring.add(group, forKey: "press")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { ring.removeFromSuperlayer() }
    }
}

final class KeyboardViewController: UIInputViewController {
    private enum Mode { case kana, letters, symbols }
    private var mode: Mode = .kana
    private var shifted = false
    private var composing = ""
    private var candidateStack = UIStackView()
    private var keyboardStack = UIStackView()
    private var heightConstraint: NSLayoutConstraint?
    private let ambient = CAGradientLayer()

    // Center, left, up, right, down. This table deliberately stays local to the extension.
    private let kana: [String: [String]] = [
        "あ": ["あ", "い", "う", "え", "お"], "か": ["か", "き", "く", "け", "こ"],
        "さ": ["さ", "し", "す", "せ", "そ"], "た": ["た", "ち", "つ", "て", "と"],
        "な": ["な", "に", "ぬ", "ね", "の"], "は": ["は", "ひ", "ふ", "へ", "ほ"],
        "ま": ["ま", "み", "む", "め", "も"], "や": ["や", "", "ゆ", "", "よ"],
        "ら": ["ら", "り", "る", "れ", "ろ"], "わ": ["わ", "を", "ん", "ー", "〜"],
        "。": ["。", "、", "？", "！", "・"]
    ]
    // Compact starter lexicon; not a full Japanese IME.
    private let lexicon: [String: [String]] = [
        "こんにちは": ["今日は"], "ありがとう": ["有難う"], "おはよう": ["お早う"],
        "こんばんは": ["今晩は"], "わたし": ["私"], "ぼく": ["僕"], "あなた": ["貴方"],
        "きょう": ["今日"], "あした": ["明日"], "きのう": ["昨日"], "いま": ["今"],
        "じかん": ["時間"], "にほん": ["日本"], "にほんご": ["日本語"],
        "とうきょう": ["東京"], "だいがく": ["大学"], "がっこう": ["学校"],
        "でんしゃ": ["電車"], "えき": ["駅"], "ともだち": ["友達"], "かぞく": ["家族"],
        "なまえ": ["名前"], "へんじ": ["返事"], "れんらく": ["連絡"],
        "よろしく": ["宜しく"], "おねがい": ["お願い"], "だいじょうぶ": ["大丈夫"],
        "すごい": ["凄い"], "たのしい": ["楽しい"], "かわいい": ["可愛い"],
        "すき": ["好き"], "きらい": ["嫌い"], "みる": ["見る"], "いく": ["行く"],
        "かう": ["買う"], "たべる": ["食べる"], "のむ": ["飲む"],
        "つくる": ["作る"], "できる": ["出来る"], "おもう": ["思う"],
        "ほん": ["本"], "ひと": ["人"], "こと": ["事"], "もの": ["物"],
        "しごと": ["仕事"], "かいしゃ": ["会社"], "かね": ["金"],
        "げつようび": ["月曜日"], "かようび": ["火曜日"], "すいようび": ["水曜日"],
        "もくようび": ["木曜日"], "きんようび": ["金曜日"],
        "どようび": ["土曜日"], "にちようび": ["日曜日"]
    ]

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.075, green: 0.085, blue: 0.105, alpha: 1)
        ambient.type = .radial
        ambient.colors = [UIColor(red: 0.38, green: 0.43, blue: 0.53, alpha: 0.14).cgColor,
                          UIColor.clear.cgColor]
        ambient.locations = [0, 1]
        ambient.startPoint = CGPoint(x: 0.5, y: 0.5)
        ambient.endPoint = CGPoint(x: 1, y: 1)
        view.layer.insertSublayer(ambient, at: 0)
        buildBase()
        render()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        ambient.frame = CGRect(x: 0, y: 0, width: max(view.bounds.width, 1),
                               height: max(view.bounds.height, 1))
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        let drift = CABasicAnimation(keyPath: "startPoint")
        drift.fromValue = CGPoint(x: 0.25, y: 0.4)
        drift.toValue = CGPoint(x: 0.75, y: 0.6)
        drift.duration = 9
        drift.autoreverses = true
        drift.repeatCount = .infinity
        drift.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        ambient.add(drift, forKey: "ambientDrift")
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        ambient.removeAnimation(forKey: "ambientDrift")
    }

    private func buildBase() {
        let root = UIStackView()
        root.axis = .vertical
        root.spacing = 6
        root.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(root)
        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 5),
            root.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -5),
            root.topAnchor.constraint(equalTo: view.topAnchor, constant: 6),
            root.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -5)
        ])
        let bar = UIScrollView()
        bar.showsHorizontalScrollIndicator = false
        bar.heightAnchor.constraint(equalToConstant: 38).isActive = true
        candidateStack.axis = .horizontal
        candidateStack.spacing = 6
        candidateStack.alignment = .fill
        candidateStack.translatesAutoresizingMaskIntoConstraints = false
        bar.addSubview(candidateStack)
        NSLayoutConstraint.activate([
            candidateStack.leadingAnchor.constraint(equalTo: bar.contentLayoutGuide.leadingAnchor, constant: 3),
            candidateStack.trailingAnchor.constraint(equalTo: bar.contentLayoutGuide.trailingAnchor, constant: -3),
            candidateStack.topAnchor.constraint(equalTo: bar.contentLayoutGuide.topAnchor),
            candidateStack.bottomAnchor.constraint(equalTo: bar.contentLayoutGuide.bottomAnchor),
            candidateStack.heightAnchor.constraint(equalTo: bar.frameLayoutGuide.heightAnchor)
        ])
        root.addArrangedSubview(bar)
        keyboardStack.axis = .vertical
        keyboardStack.spacing = 5
        keyboardStack.distribution = .fillEqually
        root.addArrangedSubview(keyboardStack)
        heightConstraint = view.heightAnchor.constraint(equalToConstant: 305)
        heightConstraint?.priority = .defaultHigh
        heightConstraint?.isActive = true
    }

    private func render() {
        keyboardStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        switch mode {
        case .kana:
            for labels in [["あ", "か", "さ"], ["た", "な", "は"],
                           ["ま", "や", "ら"], ["゛゜小", "わ", "。"]] {
                keyboardStack.addArrangedSubview(row(labels, flick: true))
            }
            keyboardStack.addArrangedSubview(row(["地球儀", "ABC", "空白", "⌫", "↵"]))
        case .letters:
            for letters in ["qwertyuiop", "asdfghjkl"] {
                keyboardStack.addArrangedSubview(row(letters.map(String.init)))
            }
            keyboardStack.addArrangedSubview(row(["⇧"] + "zxcvbnm".map(String.init) + ["⌫"]))
            keyboardStack.addArrangedSubview(row(["地球儀", "あいう", "123", "space", ".", "↵"]))
        case .symbols:
            keyboardStack.addArrangedSubview(row("1234567890".map(String.init)))
            keyboardStack.addArrangedSubview(row(["@", "#", "$", "%", "&", "-", "+", "(", ")", "/"]))
            keyboardStack.addArrangedSubview(row(["*", "\"", "'", ":", ";", "!", "?", ",", ".", "⌫"]))
            keyboardStack.addArrangedSubview(row(["地球儀", "あいう", "ABC", "space", "↵"]))
        }
        updateCandidates()
    }

    private func row(_ values: [String], flick: Bool = false) -> UIView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 5
        stack.distribution = .fillEqually
        for value in values {
            let key = KeyButton(type: .custom)
            key.keyValue = value
            let accent = ["地球儀", "ABC", "あいう", "123", "⇧", "⌫", "↵", "゛゜小"].contains(value)
            key.backgroundColor = accent ? UIColor.white.withAlphaComponent(0.10) : UIColor.white.withAlphaComponent(0.16)
            key.layer.cornerRadius = 11
            key.layer.borderWidth = 0.65
            key.layer.borderColor = UIColor.white.withAlphaComponent(0.18).cgColor
            key.setTitle(value == "地球儀" ? "◎" : value, for: .normal)
            key.setTitleColor(.white.withAlphaComponent(0.95), for: .normal)
            key.titleLabel?.font = .systemFont(ofSize: value == "゛゜小" ? 14 : 20, weight: .medium)
            if flick && kana[value] != nil {
                let pan = UIPanGestureRecognizer(target: self, action: #selector(flickKey(_:)))
                key.addGestureRecognizer(pan)
            }
            key.addTarget(self, action: #selector(tapKey(_:)), for: .touchUpInside)
            stack.addArrangedSubview(key)
        }
        return stack
    }

    @objc private func flickKey(_ gesture: UIPanGestureRecognizer) {
        guard gesture.state == .ended, let key = gesture.view as? KeyButton,
              let variants = kana[key.keyValue] else { return }
        let offset = gesture.translation(in: key)
        guard max(abs(offset.x), abs(offset.y)) > 17 else { return }
        let index = abs(offset.x) > abs(offset.y) ? (offset.x < 0 ? 1 : 3) : (offset.y < 0 ? 2 : 4)
        let character = variants[index]
        if !character.isEmpty { appendKana(character) }
    }

    @objc private func tapKey(_ sender: KeyButton) {
        let key = sender.keyValue
        if let character = kana[key]?.first, mode == .kana {
            appendKana(character)
            return
        }
        switch key {
        case "地球儀":
            commitComposition()
            advanceToNextInputMode()
        case "ABC":
            commitComposition()
            mode = .letters; render()
        case "あいう":
            mode = .kana; render()
        case "123": mode = .symbols; render()
        case "⇧": shifted.toggle(); render()
        case "⌫":
            if !composing.isEmpty { composing.removeLast(); updateCandidates() }
            else { textDocumentProxy.deleteBackward() }
        case "゛゜小": modifyLastKana()
        case "空白":
            if composing.isEmpty { textDocumentProxy.insertText("　") }
            else { commitComposition() }
        case "space": textDocumentProxy.insertText(" ")
        case "↵": commitComposition(); textDocumentProxy.insertText("\n")
        default:
            if mode == .letters {
                textDocumentProxy.insertText(shifted ? key.uppercased() : key)
                if shifted { shifted = false; render() }
            } else { textDocumentProxy.insertText(key) }
        }
    }

    private func appendKana(_ value: String) {
        composing += value
        updateCandidates()
        UIDevice.current.playInputClick()
    }

    private func commitComposition() {
        guard !composing.isEmpty else { return }
        textDocumentProxy.insertText(composing)
        composing = ""
        updateCandidates()
    }

    private func modifyLastKana() {
        guard let last = composing.last else { return }
        let pairs: [Character: String] = [
            "か":"が", "き":"ぎ", "く":"ぐ", "け":"げ", "こ":"ご",
            "さ":"ざ", "し":"じ", "す":"ず", "せ":"ぜ", "そ":"ぞ",
            "た":"だ", "ち":"ぢ", "つ":"づ", "て":"で", "と":"ど",
            "は":"ば", "ひ":"び", "ふ":"ぶ", "へ":"べ", "ほ":"ぼ",
            "ば":"ぱ", "び":"ぴ", "ぶ":"ぷ", "べ":"ぺ", "ぼ":"ぽ",
            "あ":"ぁ", "い":"ぃ", "う":"ぅ", "え":"ぇ", "お":"ぉ",
            "や":"ゃ", "ゆ":"ゅ", "よ":"ょ", "っ":"つ"
        ]
        let reverse: [Character: String] = [
            "が":"か", "ぎ":"き", "ぐ":"く", "げ":"け", "ご":"こ",
            "ざ":"さ", "じ":"し", "ず":"す", "ぜ":"せ", "ぞ":"そ",
            "だ":"た", "ぢ":"ち", "づ":"つ", "で":"て", "ど":"と",
            "ぱ":"は", "ぴ":"ひ", "ぷ":"ふ", "ぺ":"へ", "ぽ":"ほ",
            "ぁ":"あ", "ぃ":"い", "ぅ":"う", "ぇ":"え", "ぉ":"お",
            "ゃ":"や", "ゅ":"ゆ", "ょ":"よ"
        ]
        let replacement = pairs[last] ?? reverse[last] ?? String(last)
        composing.removeLast()
        composing += replacement
        updateCandidates()
    }

    private func updateCandidates() {
        candidateStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if composing.isEmpty {
            let label = UILabel()
            label.text = "neo.  /  静かに、速く。"
            label.textColor = UIColor.white.withAlphaComponent(0.43)
            label.font = .systemFont(ofSize: 13, weight: .medium)
            candidateStack.addArrangedSubview(label)
            return
        }
        let options = [composing] + (lexicon[composing] ?? [])
        for option in options {
            let button = KeyButton(type: .system)
            button.keyValue = option
            button.setTitle(option, for: .normal)
            button.setTitleColor(.white, for: .normal)
            button.titleLabel?.font = .systemFont(ofSize: 16, weight: .medium)
            button.contentEdgeInsets = UIEdgeInsets(top: 2, left: 13, bottom: 2, right: 13)
            button.backgroundColor = UIColor.white.withAlphaComponent(0.10)
            button.layer.cornerRadius = 9
            button.addTarget(self, action: #selector(selectCandidate(_:)), for: .touchUpInside)
            candidateStack.addArrangedSubview(button)
            if !UIAccessibility.isReduceMotionEnabled {
                button.alpha = 0
                button.transform = CGAffineTransform(translationX: 0, y: 3)
                UIView.animate(withDuration: 0.16, delay: 0, options: [.allowUserInteraction, .curveEaseOut]) {
                    button.alpha = 1
                    button.transform = .identity
                }
            }
        }
    }

    @objc private func selectCandidate(_ sender: KeyButton) {
        textDocumentProxy.insertText(sender.keyValue)
        composing = ""
        updateCandidates()
    }
}
