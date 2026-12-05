# Content format

Lessons live in `Sources/ASVABPrep/Resources/content/lessons/<sub>-lessons.json`.
Questions live in `Sources/ASVABPrep/Resources/content/questions/<sub>-questions.json`.
File names must be globally unique because SwiftPM flattens the resource bundle.
Subtest codes: `gs ar wk pc mk ei ai si mc ao`.

## Lesson file

```json
{
  "subtest": "ar",
  "lessons": [
    {
      "id": "ar-1",
      "title": "Translating Words into Equations",
      "summary": "One sentence describing what the lesson fixes.",
      "minutes": 12,
      "sections": [
        { "heading": "Start with the unknown", "body": "Paragraph one.\n\nParagraph two." }
      ],
      "keyFacts": ["A rate needs a matching time unit."],
      "formula": "distance = rate × time",
      "example": {
        "prompt": "A car travels 150 miles in 3 hours. What is its average speed?",
        "steps": ["Write what is known: distance 150, time 3.", "Divide: 150 ÷ 3 = 50."],
        "answer": "50 miles per hour"
      },
      "checkIds": ["ar-c-01", "ar-c-02", "ar-c-03", "ar-c-04"]
    }
  ]
}
```

`formula` is optional. Everything else is required. Exactly three lessons per subtest,
ids `<sub>-1`, `<sub>-2`, `<sub>-3`, and exactly four check ids per lesson.

## Question file

```json
{
  "subtest": "ar",
  "questions": [
    {
      "id": "ar-001",
      "lesson": "ar-1",
      "difficulty": 2,
      "check": false,
      "prompt": "A crew paves 3/5 of a road on Monday and 1/4 on Tuesday. What fraction remains?",
      "options": ["3/20", "7/20", "13/20", "17/20"],
      "answer": 0,
      "explanation": "3/5 + 1/4 = 12/20 + 5/20 = 17/20 done, so 3/20 remains."
    }
  ]
}
```

- `check` is `false` for practice-bank items and `true` for the four lesson checks.
- Check ids: `<sub>-c-01` … `<sub>-c-04` per lesson, in lesson order.
- Bank ids: `<sub>-001` upward, `difficulty` 1–4, spread roughly 31/26/25/19 across the bank.
  Every subtest needs at least a few difficulty-1 items: a session opens at hidden level 1
  and draws the nearest item, so a bank that starts at 2 opens on band 2.
- Exactly four `options`, `answer` is the 0-based index of the correct one.
- `prompt` under 240 characters; each option under 90; `explanation` under 320.
- Assembling Objects items omit `options` and carry a `figure` object instead,
  with `answer` selecting which generated variant is correct.

## Style

Plain text, no Markdown. Paragraphs separated by `\n\n`. Explanation says why the
answer is right, not just that it is. No copied test-prep questions.
