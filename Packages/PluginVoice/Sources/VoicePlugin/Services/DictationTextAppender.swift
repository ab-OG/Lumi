import Foundation

/// Pure text-assembly helpers for dictation.
///
/// Dictation appends recognized speech to the composer's existing draft.
/// The boundary rule: Latin/digit boundaries get a single space; CJK text
/// is joined without spaces (Chinese/Japanese do not use inter-word spaces).
enum DictationTextAppender {

    /// Appends `addition` to `existing`, inserting a separator when needed.
    static func append(_ addition: String, to existing: String) -> String {
        let trimmedAddition = addition.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedAddition.isEmpty else { return existing }

        let trimmedExisting = existing.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedExisting.isEmpty else { return trimmedAddition }

        let needsSpace = needsSeparator(between: trimmedExisting.last!, and: trimmedAddition.first!)
        return trimmedExisting + (needsSpace ? " " : "") + trimmedAddition
    }

    /// Replaces the previously dictated portion with the latest transcript
    /// (partial results stream repeatedly; the draft keeps the user's own text).
    static func replaceDictated(
        _ addition: String,
        in draft: String,
        dictatedRangeLength: Int
    ) -> (draft: String, dictatedLength: Int) {
        let headLength = max(draft.count - dictatedRangeLength, 0)
        let head = String(draft.prefix(headLength))
        let combined = append(addition, to: head)
        let dictatedLength = combined.count - head.count
        return (combined, dictatedLength)
    }

    private static func needsSeparator(between lhs: Character, and rhs: Character) -> Bool {
        !(isCJKScript(lhs) && isCJKScript(rhs))
    }

    /// Characters from space-less scripts (Han, Kana, Hangul) join without
    /// a separator; everything else gets a space at the boundary.
    private static func isCJKScript(_ character: Character) -> Bool {
        character.unicodeScalars.allSatisfy { scalar in
            switch scalar.value {
            case 0x2E80...0x9FFF,      // CJK radicals, Kangxi, CJK ideographs, Kana
                 0x3400...0x4DBF,      // CJK extension A
                 0xF900...0xFAFF,      // CJK compatibility ideographs
                 0xAC00...0xD7AF,      // Hangul syllables
                 0x20000...0x2FA1F:    // CJK extensions B–F
                return true
            default:
                return false
            }
        }
    }
}
