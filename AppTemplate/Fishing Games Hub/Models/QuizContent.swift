import Foundation

enum QuizContent {
    static let questions: [QuizQuestion] = [
        QuizQuestion(id: "ff-rtp", prompt: "What is the RTP of classic Fishin' Frenzy?", answers: ["94.50%", "96.12%", "97.80%"], correctIndex: 1),
        QuizQuestion(id: "ff-trigger", prompt: "Which symbol triggers the free spins bonus in Fishin' Frenzy?", answers: ["Fisherman", "Pelican", "Fishing boat"], correctIndex: 2),
        QuizQuestion(id: "ff-fisherman", prompt: "In Fishin' Frenzy, what does the fisherman symbol do during free spins?", answers: ["Increases multipliers", "Collects all visible fish values", "Awards extra free spins"], correctIndex: 1),
        QuizQuestion(id: "ice-segments", prompt: "How many segments are on the IceFishing wheel?", answers: ["45", "53", "64"], correctIndex: 1),
        QuizQuestion(id: "ice-types", prompt: "How many bonus round types are in IceFishing?", answers: ["2", "3", "4"], correctIndex: 1),
        QuizQuestion(id: "ice-high", prompt: "Which fish type in IceFishing offers the highest multipliers?", answers: ["Lil' Blues", "Big Oranges", "Huge Reds"], correctIndex: 2),
        QuizQuestion(id: "bass-rtp", prompt: "What is the RTP of Big Bass Bonanza?", answers: ["95.50%", "96.71%", "97.25%"], correctIndex: 1),
        QuizQuestion(id: "bass-levels", prompt: "How many multiplier progression levels are in Big Bass Bonanza?", answers: ["2", "3", "4"], correctIndex: 2),
        QuizQuestion(id: "bass-trigger", prompt: "What is needed to trigger the Big Bass Bonanza bonus?", answers: ["3 fisherman symbols", "3+ money fish symbols", "5 boat scatters"], correctIndex: 1),
        QuizQuestion(id: "frequency", prompt: "What is a typical bonus frequency in Fishin' Frenzy and Big Bass?", answers: ["Once in 50 spins", "Once in 150–200 spins", "Once in 500 spins"], correctIndex: 1),
        QuizQuestion(id: "retrigger", prompt: "What is a retrigger in a fishing slot?", answers: ["More scatters during free spins", "Buying the bonus again", "Doubling every win"], correctIndex: 0),
        QuizQuestion(id: "bonus-buy", prompt: "Why does a bonus buy not change the slot mathematics?", answers: ["It is only marketing", "RTP stays the same; access changes", "A bonus buy always loses"], correctIndex: 1),
        QuizQuestion(id: "volatility", prompt: "What volatility is common in fishing slots?", answers: ["Low", "Medium to high", "Extremely low"], correctIndex: 1),
        QuizQuestion(id: "pike", prompt: "Which fish is often called Europe's river wolf?", answers: ["Carp", "Perch", "Pike"], correctIndex: 2),
        QuizQuestion(id: "landing-net", prompt: "What is a landing net used for?", answers: ["Landing a large fish safely", "Keeping bait", "Measuring a fish"], correctIndex: 0),
        QuizQuestion(id: "auger", prompt: "What is an ice auger?", answers: ["A winter rod", "A tool for drilling ice holes", "A fishing net"], correctIndex: 1),
        QuizQuestion(id: "bite-time", prompt: "When is fish activity often strongest?", answers: ["At noon", "At dawn and dusk", "At midnight"], correctIndex: 1),
        QuizQuestion(id: "knot", prompt: "Which knot is commonly used to attach a hook to monofilament?", answers: ["Square knot", "Palomar or clinch", "Bowline"], correctIndex: 1),
        QuizQuestion(id: "lb", prompt: "What does “lb” indicate on fishing line?", answers: ["Length in meters", "Breaking strength in pounds", "UV resistance"], correctIndex: 1),
        QuizQuestion(id: "sonar", prompt: "What is a fish finder used for?", answers: ["Attracting fish with sound", "Finding depth and fish", "Casting automatically"], correctIndex: 1),
        QuizQuestion(id: "purpose", prompt: "What is the main purpose of the Fishing Games Hub app?", answers: ["To gamble with real money", "To track sessions and analyze performance", "To predict future wins"], correctIndex: 1),
        QuizQuestion(id: "responsible", prompt: "Which of these is a responsible gaming practice?", answers: ["Setting time and loss limits", "Chasing losses", "Playing without tracking"], correctIndex: 0),
        QuizQuestion(id: "bass-multiplier", prompt: "In Big Bass Bonanza, how do you increase the collection multiplier?", answers: ["Land more fisherman symbols", "Get retriggers", "Both are correct"], correctIndex: 2)
    ]

    static func dailyQuestions(for date: Date, calendar: Calendar = .current) -> [QuizQuestion] {
        let day = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        return questions
            .enumerated()
            .sorted { lhs, rhs in
                let left = (lhs.offset * 31 + day * 17) % questions.count
                let right = (rhs.offset * 31 + day * 17) % questions.count
                return left < right
            }
            .prefix(5)
            .map(\.element)
    }
}
