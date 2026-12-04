# Lesson format (v2)

Lessons live in `Sources/ASVABPrep/Resources/content/lessons/<sub>-lessons.json`.
Each file holds exactly three lessons, ids `<sub>-1`, `<sub>-2`, `<sub>-3`.

```json
{
  "subtest": "mk",
  "lessons": [
    {
      "id": "mk-1",
      "title": "Numbers, Fractions and Percents",
      "summary": "Rewrite any fraction, decimal or percent as the form the question needs.",
      "minutes": 12,
      "plainEnglish": "A fraction, a decimal and a percent are three ways of writing the same amount. Pick whichever one makes the question easy, then convert at the end if you have to.",
      "analogy": "Think of a pizza: 1/2, 0.5 and 50% are the same slice described three ways.",
      "visual": {
        "kind": "fraction",
        "title": "3/5 of the bar is shaded",
        "values": [3, 5],
        "labels": ["3 shaded", "5 equal parts"]
      },
      "commonMistakes": [
        "Adding denominators: 1/2 + 1/3 is not 2/5.",
        "Converting a percent to a decimal by moving the point the wrong way."
      ],
      "sections": [
        { "heading": "...", "body": "Paragraph one.\n\nParagraph two." }
      ],
      "keyFacts": ["..."],
      "formula": "a/b = a ÷ b",
      "example": { "prompt": "...", "steps": ["..."], "answer": "..." },
      "checkIds": ["mk-c-01", "mk-c-02", "mk-c-03", "mk-c-04"]
    }
  ]
}
```

## Required fields

| Field | Rule |
|---|---|
| `plainEnglish` | 2–3 sentences, 8th-grade reading level, no jargon. Answers "what is this really saying?" |
| `analogy` | One sentence comparing the idea to something from ordinary life. |
| `visual` | One diagram object (below). Every lesson needs one. |
| `commonMistakes` | 2–3 specific errors this lesson prevents. Plain language. |
| `sections` | 5–8 sections. Bodies 200–420 characters, short sentences, concrete numbers. |
| `keyFacts` | 4–6 short, testable statements. |
| `example` | One worked example whose steps a beginner can follow. |

`id`, `title`, `minutes` and `checkIds` stay exactly as they are; do not rename or
reorder ids. `formula` stays where it already exists.

Writing rules: explain before naming, one idea per paragraph, use "you", give a
number in almost every section, never write Markdown (`**`, `#`, `-` bullets) inside a
body, and do not copy textbook phrasing.

## Visual kinds and their values

`values` and `labels` are arrays; use only what the kind needs.

| kind | values | labels |
|---|---|---|
| `fraction` | [numerator, denominator] | ["3 shaded", "5 equal parts"] |
| `percentBar` | [percent 0–100] | ["40%"] |
| `numberLine` | [min, max, step] | ["-5", "0", "5"] |
| `rightTriangle` | [legA, legB] | ["3", "4", "c"] (leg, leg, hypotenuse) |
| `circle` | [radius] | ["r = 6"] |
| `lever` | [loadArm, effortArm] | ["load 200 lb", "effort ?"] |
| `pulley` | [ropeCount] | ["2 supporting ropes"] |
| `gear` | [teethA, teethB] | ["12 teeth", "36 teeth"] |
| `circuit` | [] | ["series"] or ["parallel"] |
| `incline` | [angleDegrees] | ["30°"] |
| `hydraulic` | [areaSmall, areaLarge] | ["2 in²", "10 in²"] |
| `wave` | [] | ["wavelength", "amplitude"] |
| `atom` | [protons, neutrons] | ["nucleus", "2 electrons"] |
| `cell` | [] | ["nucleus", "membrane"] |
| `scale` | [mapInches, milesPerInch] | ["1 in = 25 mi"] |
| `areaGrid` | [rows, cols] | ["3 × 4 = 12"] |
| `angles` | [degrees] | ["120°"] |
| `balance` | [left, right] | ["left", "right"] |

The diagram is a teaching aid, not decoration: choose the kind that shows the
relationship the lesson is about, and put the real numbers from the example in it.
