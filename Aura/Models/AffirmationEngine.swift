import Foundation

/// Offline affirmation generator. Turns a goal written in plain words
/// ("I want to earn 10k a month") into present-tense, first-person affirmations,
/// plus a curated bank per life area. Produces both bold and gentle "bridge" statements.
enum AffirmationEngine {

    // MARK: Public

    static func generateAll(goals: [Goal], name: String) -> [Affirmation] {
        var result: [Affirmation] = []
        var seen = Set<String>()
        func add(_ a: Affirmation) {
            let key = a.text.lowercased()
            guard !seen.contains(key) else { return }
            seen.insert(key)
            result.append(a)
        }
        let cats = Set(goals.map(\.category))
        for goal in goals { generate(for: goal, name: name).forEach(add) }
        for c in GoalCategory.allCases where cats.contains(c) { bank(for: c).forEach(add) }
        universal().forEach(add)
        return result
    }

    static func generate(for goal: Goal, name: String) -> [Affirmation] {
        let p = parse(goal.text)
        guard !p.base.isEmpty else { return [] }
        var bold: [String] = []
        var bridge: [String] = []
        let firstName = name.split(separator: " ").first.map(String.init) ?? ""

        if let t = p.becomeTarget {
            bold += [
                "I am \(t).",
                "I think, speak and act as someone who is \(t).",
                "Being \(t) comes naturally to me.",
                "Everyone around me can see that I am \(t).",
                "I fully embody the version of me who is \(t).",
            ]
            bridge += [
                "I am becoming \(t), day by day.",
                "I am open to seeing myself as \(t).",
                "Every choice I make today helps me become \(t).",
                "It is safe for me to become \(t).",
            ]
            if !firstName.isEmpty {
                bold.append("\(firstName), you are \(secondPerson(t)).")
                bridge.append("\(firstName), you are allowed to become \(secondPerson(t)).")
            }
        } else if p.isVerb {
            let vp = p.base
            let g = p.gerund
            bold += [
                "I \(vp) with ease and confidence.",
                "It feels completely natural for me to \(vp).",
                "I have everything I need to \(vp).",
                "Every day I am \(g), and it feels amazing.",
                "I was made to \(vp).",
                "Life is conspiring to help me \(vp).",
                "I celebrate myself for \(g).",
                "I am already the person who can \(vp).",
            ]
            bridge += [
                "I am open to \(g).",
                "I am learning how to \(vp), one step at a time.",
                "Each small action brings me closer to \(g).",
                "I give myself permission to \(vp).",
                "It is possible for me to \(vp), and I'm proving it.",
            ]
            if !firstName.isEmpty {
                bold.append("\(firstName), you are capable of \(secondPerson(g)).")
                bridge.append("\(firstName), you are allowed to \(secondPerson(vp)). Keep going.")
            }
        } else {
            let np = p.base
            bold += [
                "\(cap(np)) flows into my life with ease.",
                "I am worthy of \(np).",
                "I welcome \(np) into my life right now.",
                "I am so grateful that \(np) is part of my reality.",
                "I deserve \(np), and I receive it fully.",
                "\(cap(np)) is already mine.",
            ]
            bridge += [
                "I am open to receiving \(np).",
                "I am becoming the person who has \(np).",
                "Every day I take a step toward \(np).",
                "It is safe for me to want \(np).",
            ]
            if !firstName.isEmpty {
                bold.append("\(firstName), you deserve \(secondPerson(np)).")
            }
        }

        let why = clean(goal.why)
        if !why.isEmpty {
            bold.append("I stay committed because \(lowerFirst(why)).")
            bridge.append("When it gets hard, I remember why this matters: \(lowerFirst(why)).")
        }
        let obstacle = clean(goal.obstacle)
        let plan = clean(goal.plan)
        if !obstacle.isEmpty && !plan.isEmpty {
            bold.append("When \(lowerFirst(obstacle)), I \(lowerFirst(stripPrefixes(plan))).")
        }

        return bold.map { Affirmation(text: $0, category: goal.category, tone: .bold, goalID: goal.id) }
            + bridge.map { Affirmation(text: $0, category: goal.category, tone: .bridge, goalID: goal.id) }
    }

    /// Tidies user-written affirmations into present-tense positive statements.
    static func polish(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let swaps: [(String, String)] = [
            ("I will be ", "I am "), ("I'll be ", "I am "), ("I want to be ", "I am "),
            ("I'm going to be ", "I am "), ("I am going to be ", "I am "), ("I hope to be ", "I am "),
            ("I will ", "I "), ("I'll ", "I "), ("I want to ", "I "), ("I'm going to ", "I "),
            ("I am going to ", "I "), ("I hope to ", "I "), ("I wish I was ", "I am "), ("I wish I were ", "I am "),
            ("I try to ", "I "), ("I'm trying to ", "I "),
        ]
        for (from, to) in swaps {
            if let r = s.range(of: from, options: [.caseInsensitive]) { s.replaceSubrange(r, with: to) }
        }
        if let f = s.first, f.isLowercase { s = f.uppercased() + s.dropFirst() }
        if let l = s.last, !".!?".contains(l) { s += "." }
        return s
    }

    static let negativeWords = ["not", "don't", "never", "no", "stop", "won't", "can't", "quit", "lose", "hate", "afraid", "fear"]

    static func containsNegative(_ s: String) -> Bool {
        let words = s.lowercased().components(separatedBy: CharacterSet.letters.union(CharacterSet(charactersIn: "'")).inverted)
        return words.contains { negativeWords.contains($0) }
    }

    // MARK: Parsing

    struct Phrase {
        var isVerb: Bool
        var base: String
        var gerund: String
        var becomeTarget: String?
    }

    private static let prefixes = [
        "i would really like to ", "i would like to ", "i'd like to ", "i am going to ", "i'm going to ",
        "i really want to ", "my goal is to ", "my dream is to ", "i want to ", "i need to ", "i wish to ",
        "i hope to ", "i plan to ", "i will ", "i'll ", "i wanna ", "i gotta ", "i must ", "i should ",
        "i want ", "i need ", "to ",
    ]

    private static func clean(_ s: String) -> String {
        var t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        while let last = t.last, ".!?,;:".contains(last) { t.removeLast() }
        return t
    }

    private static func stripPrefixes(_ s: String) -> String {
        var t = s
        var changed = true
        while changed {
            changed = false
            let lower = t.lowercased()
            for p in prefixes where lower.hasPrefix(p) {
                t = String(t.dropFirst(p.count))
                changed = true
                break
            }
        }
        return t
    }

    static func parse(_ raw: String) -> Phrase {
        var s = clean(raw)
        let lower = s.lowercased()
        if lower.hasPrefix("i am ") { s = "be " + s.dropFirst(5) }
        else if lower.hasPrefix("i'm ") { s = "be " + s.dropFirst(4) }
        s = stripPrefixes(s)
        if s.lowercased().hasPrefix("i ") { s = String(s.dropFirst(2)) }
        s = lowerFirst(s)

        let words = s.split(separator: " ").map(String.init)
        guard let first = words.first?.lowercased() else {
            return Phrase(isVerb: false, base: "", gerund: "", becomeTarget: nil)
        }
        let rest = words.dropFirst().joined(separator: " ")
        if (first == "become" || first == "be"), !rest.isEmpty {
            return Phrase(isVerb: true, base: s, gerund: "becoming " + rest, becomeTarget: rest)
        }
        if verbs.contains(first) {
            // "lose 8 kg and build abs" -> "losing 8 kg and building abs"
            let g = words.enumerated().map { i, w -> String in
                let lw = w.lowercased()
                if i == 0 || (words[i - 1].lowercased() == "and" && verbs.contains(lw)) { return gerund(lw) }
                return w
            }.joined(separator: " ")
            return Phrase(isVerb: true, base: s, gerund: g, becomeTarget: nil)
        }
        return Phrase(isVerb: false, base: s, gerund: s, becomeTarget: nil)
    }

    private static let irregularGerunds: [String: String] = [
        "be": "being", "see": "seeing", "lie": "lying", "die": "dying", "tie": "tying", "run": "running",
        "get": "getting", "win": "winning", "stop": "stopping", "sit": "sitting", "put": "putting",
        "set": "setting", "begin": "beginning", "swim": "swimming", "plan": "planning", "shop": "shopping",
        "quit": "quitting", "hit": "hitting", "cut": "cutting", "let": "letting", "forget": "forgetting",
        "admit": "admitting", "jog": "jogging", "chat": "chatting", "skip": "skipping", "drop": "dropping",
        "slim": "slimming", "grab": "grabbing", "top": "topping", "ace": "acing", "free": "freeing",
        "agree": "agreeing", "flee": "fleeing", "shred": "shredding", "rob": "robbing", "dig": "digging",
    ]

    static func gerund(_ verb: String) -> String {
        if let g = irregularGerunds[verb] { return g }
        if verb.hasSuffix("ie") { return String(verb.dropLast(2)) + "ying" }
        if verb.hasSuffix("ee") || verb.hasSuffix("ye") || verb.hasSuffix("oe") { return verb + "ing" }
        if verb.hasSuffix("e") && verb.count > 2 { return String(verb.dropLast()) + "ing" }
        return verb + "ing"
    }

    private static let verbs = Set<String>([
        "earn", "make", "get", "become", "be", "lose", "gain", "build", "start", "find", "buy", "launch",
        "grow", "run", "write", "learn", "travel", "save", "pay", "quit", "stop", "move", "finish",
        "graduate", "land", "create", "feel", "sleep", "wake", "meditate", "read", "eat", "drink",
        "exercise", "work", "live", "have", "attract", "meet", "marry", "heal", "improve", "master",
        "speak", "play", "win", "reach", "hit", "achieve", "own", "open", "publish", "release", "sell",
        "close", "pass", "study", "train", "walk", "love", "trust", "believe", "practice", "practise",
        "design", "visit", "look", "stay", "keep", "overcome", "let", "forgive", "manifest", "scale",
        "double", "triple", "retire", "invest", "afford", "hire", "go", "do", "see", "apply", "join",
        "perform", "record", "complete", "develop", "lead", "inspire", "help", "support", "raise",
        "drop", "cut", "tone", "prioritize", "prioritise", "focus", "deepen", "connect", "express",
        "accept", "embrace", "enjoy", "glow", "clear", "fix", "ace", "crack", "score", "top", "qualify",
        "transform", "rebuild", "reconnect", "recover", "bulk", "shred", "fall", "get", "stand", "show",
        "take", "give", "spend", "sing", "dance", "draw", "paint", "code", "ship", "cook", "date",
        "attend", "finish", "beat", "break", "free", "wake", "lift", "bench", "squat", "deadlift",
        "swim", "cycle", "climb", "relax", "calm", "breathe", "pray", "journal", "begin", "earn",
    ])

    // MARK: Text helpers

    static func cap(_ s: String) -> String {
        guard let f = s.first else { return s }
        return f.uppercased() + s.dropFirst()
    }

    static func lowerFirst(_ s: String) -> String {
        guard let f = s.first else { return s }
        if s.hasPrefix("I ") || s == "I" || s.hasPrefix("I'") { return s }
        let second = s.dropFirst().first
        if let second, second.isUppercase { return s } // acronym like "MBA"
        return f.lowercased() + s.dropFirst()
    }

    static func secondPerson(_ s: String) -> String {
        let map = ["my": "your", "me": "you", "myself": "yourself", "mine": "yours", "i": "you",
                   "i'm": "you're", "am": "are", "our": "your", "we": "you", "ourselves": "yourselves"]
        return s.split(separator: " ", omittingEmptySubsequences: false).map { word -> String in
            let w = String(word)
            return map[w.lowercased()] ?? w
        }.joined(separator: " ")
    }

    // MARK: Banks

    private static func make(_ c: GoalCategory, bold: [String], bridge: [String]) -> [Affirmation] {
        bold.map { Affirmation(text: $0, category: c, tone: .bold) }
            + bridge.map { Affirmation(text: $0, category: c, tone: .bridge) }
    }

    static func universal() -> [Affirmation] {
        make(.selfLove, bold: [
            "I am enough, exactly as I am.",
            "I am the author of my life.",
            "I trust myself to make good decisions.",
            "My potential is limitless.",
        ], bridge: [
            "I am allowed to grow at my own pace.",
            "I choose progress over perfection.",
            "Today I keep one small promise to myself.",
        ])
    }

    static func bank(for c: GoalCategory) -> [Affirmation] {
        switch c {
        case .wealth:
            return make(c, bold: [
                "Money flows to me easily and abundantly.",
                "I am a magnet for wealth and opportunity.",
                "I deserve to be wealthy and I accept it fully.",
                "My income grows every single month.",
                "I make smart, confident decisions with money.",
                "Wealth is my natural state.",
                "I create value, and value returns to me multiplied.",
                "I am financially free.",
            ], bridge: [
                "I am open to new streams of income.",
                "I am learning to feel safe with money.",
                "Every day I'm building a healthier relationship with money.",
                "I am releasing old beliefs that kept me small.",
            ])
        case .career:
            return make(c, bold: [
                "I am excellent at what I do.",
                "Opportunities find me because I show up fully.",
                "I am recognized and rewarded for my work.",
                "I lead with confidence and clarity.",
                "My work makes a real impact.",
                "I attract the perfect career opportunities.",
                "Success is my natural direction.",
            ], bridge: [
                "I am growing my skills every single day.",
                "I am open to bigger roles and bigger challenges.",
                "Each project makes me better at what I do.",
            ])
        case .health:
            return make(c, bold: [
                "My body is healing, strong and full of energy.",
                "Every cell in my body vibrates with health.",
                "I treat my body with love and respect.",
                "I am vibrant, energetic and alive.",
                "I choose foods that nourish me.",
                "My immune system is powerful.",
            ], bridge: [
                "My body knows how to heal, and I support it.",
                "I am listening to what my body needs.",
                "Each healthy choice adds up.",
            ])
        case .fitness:
            return make(c, bold: [
                "I am strong, fit and powerful.",
                "I love moving my body.",
                "My body gets stronger every day.",
                "I never skip on my future self.",
                "Discipline is my superpower.",
                "I am proud of the body I'm building.",
            ], bridge: [
                "Every workout is a vote for the person I'm becoming.",
                "I'm learning to enjoy the process.",
                "Showing up is enough today.",
            ])
        case .love:
            return make(c, bold: [
                "I am worthy of deep, healthy love.",
                "Love flows to me and through me.",
                "I attract a partner who cherishes me.",
                "I am magnetic, warm and lovable.",
                "My relationship is built on trust and joy.",
                "I give and receive love freely.",
            ], bridge: [
                "I am open to love in all its forms.",
                "My heart is healing and opening.",
                "I am becoming someone who feels safe being loved.",
            ])
        case .selfLove:
            return make(c, bold: [
                "I love and accept myself completely.",
                "I am proud of who I am becoming.",
                "I am beautiful inside and out.",
                "My worth is not up for debate.",
                "I speak to myself with kindness.",
            ], bridge: [
                "I am learning to be my own best friend.",
                "I forgive myself and keep growing.",
                "I am allowed to take up space.",
            ])
        case .confidence:
            return make(c, bold: [
                "I am confident, bold and unstoppable.",
                "I walk into every room with confidence.",
                "My voice matters and I use it.",
                "I believe in myself completely.",
                "I radiate self-assurance.",
                "Fear does not control me. I act anyway.",
            ], bridge: [
                "I am growing more confident with every step.",
                "It's okay to feel nervous and still go for it.",
                "Every time I speak up, it gets easier.",
            ])
        case .peace:
            return make(c, bold: [
                "I am calm, centered and at peace.",
                "I release what I cannot control.",
                "My mind is clear and quiet.",
                "I am safe in this moment.",
                "Peace is my default state.",
            ], bridge: [
                "I can slow down and breathe.",
                "This feeling will pass, and I am okay.",
                "I am learning to let thoughts come and go.",
                "With each breath, I soften a little more.",
            ])
        case .focus:
            return make(c, bold: [
                "I am laser-focused on what matters.",
                "I do the hard things first.",
                "My discipline is stronger than my distractions.",
                "I finish what I start.",
                "Deep work comes easily to me.",
            ], bridge: [
                "I gently bring my attention back.",
                "Every focused minute counts.",
                "I am building my focus like a muscle.",
            ])
        case .spirituality:
            return make(c, bold: [
                "I am connected to something greater than myself.",
                "I am guided, protected and supported.",
                "My intuition is clear and trustworthy.",
                "I live in alignment with my highest self.",
                "Gratitude fills my heart.",
            ], bridge: [
                "I am open to signs and synchronicities.",
                "I am deepening my connection every day.",
                "I trust the timing of my life.",
            ])
        case .creativity:
            return make(c, bold: [
                "Ideas flow through me effortlessly.",
                "I am a powerful creator.",
                "My creativity is endless.",
                "I share my work boldly with the world.",
                "I finish and release my creations.",
            ], bridge: [
                "I give myself permission to create imperfectly.",
                "I show up for my craft, even in small ways.",
                "Inspiration finds me when I'm working.",
            ])
        case .relationships:
            return make(c, bold: [
                "I attract kind, supportive people.",
                "My relationships are loving and genuine.",
                "I communicate with honesty and care.",
                "I am a great friend, and great friends surround me.",
            ], bridge: [
                "I am open to deeper connection.",
                "I am learning to set healthy boundaries.",
                "I am letting the right people in.",
            ])
        case .learning:
            return make(c, bold: [
                "I learn quickly and remember easily.",
                "My mind is sharp and absorbent.",
                "I am smart and capable.",
                "Exams are my chance to shine.",
                "I enjoy learning new things.",
            ], bridge: [
                "I understand more every day.",
                "Mistakes help me learn faster.",
                "I am getting better with every study session.",
            ])
        case .sleep:
            return make(c, bold: [
                "I fall asleep easily and sleep deeply.",
                "My body knows how to rest.",
                "I wake up refreshed and full of energy.",
                "My mind is calm and ready for sleep.",
            ], bridge: [
                "I am letting go of today.",
                "It is safe to rest now.",
                "With each breath, I sink deeper into relaxation.",
            ])
        }
    }
}
