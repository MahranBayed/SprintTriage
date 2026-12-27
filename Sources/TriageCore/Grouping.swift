import Foundation

extension Planner {
    // A small, inspectable fallback vocabulary for the two concerns in this demo.
    static func classify(_ text: String) -> Topic {
        let normalized = text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
                                      locale: Locale(identifier: "en_US_POSIX"))
            .replacingOccurrences(of: "ـ", with: "")
            .replacingOccurrences(of: "ى", with: "ي")
            .replacingOccurrences(of: "أ", with: "ا")
            .replacingOccurrences(of: "إ", with: "ا")
            .replacingOccurrences(of: "آ", with: "ا")
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber }).joined(separator: " ")
        func mentions(_ words: [String]) -> Bool { words.contains { normalized.contains($0) } }
        let reader = mentions(["voiceover", "voice over", "screen reader", "screenreader", "swipe focus",
                               "assistive", "accessibility", "قارئ الشاش", "قاري الشاش", "قارئ الصوت", "فويس اوفر",
                               "التعليق الصوتي", "المكفوف", "امكانية الوصول"])
        // A mention of VoiceOver or focus on its own is not a report of a failure.
        let blocked = mentions(["skip", "stuck", "block", "can t", "cannot", "fails", "unable", "doesn t",
                                "won t", "no focus", "focus jumps", "focus trap", "loses focus", "unreachable",
                                "inaccessible", "misses", "ignores", "silent", "never", "not read", "not reach",
                                "unlabeled", "unlabelled", "not announced", "not accessible", "not working",
                                "broken", "trapped", "omits", "bypasses", "unavailable", "fails to activate",
                                "يتخطي", "يتجاوز", "لا ", "معلق", "تخطي", "لاي", "تعذر", "عالق", "توقف",
                                "يتجاهل", "لم ", "يتعذر", "يفشل", "غير متاح", "يمنع", "يفوت"])
        let resolved = mentions(["works now", "works fine", "now works", "no longer", "no issues",
                                 "is fixed", "was fixed", "fixed now", "has been fixed", "resolved", "unblocked",
                                 "يعمل الان", "تم اصلاح", "تم حل", "حلت مشكل", "لم يعد", "يعمل بشكل صحيح"])
        if reader && blocked && !resolved { return .accessibility }
        if mentions(["dark mode", "night mode", "dark theme", "night theme", "dark appearance", "darker screen",
                     "dark background", "darker theme", "darker mode", "dark interface", "dark colors", "dark ui",
                     "الداكن", "الوضع الليلي", "وضع ليلي", "وضع داكن", "مظهر داكن", "خلفية داكنة", "الوضع المظلم",
                     "الثيم الاسود", "مظهر ليلي", "الوضع الاسود"]) { return .theme }
        return .other
    }
}
