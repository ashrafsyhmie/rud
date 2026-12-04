# Challenge engine
Common lifecycle: generate/load -> present -> submit -> validate -> feedback -> emit result. Result includes challenge ID, skill, difficulty, correctness, attempts, elapsed time, hints and completion. Combat consumes result, not subject-specific logic. Seed generators for reproducible tests.
- Arithmetic: three distinct options, exactly one correct; addition first, then subtraction, multiplication and exact division; avoid division by zero.
- Patterns: arithmetic/geometric/repeating sequences; ensure unambiguous intended rule or accept valid alternatives.
- Brain puzzles: shape rotation, memory sequences, maze; validate completion.
- Science: virtual acid/base indicator, gas formation, states of matter, filtration, magnetism and buoyancy; scientifically review content; no real-world hazardous instructions.
- Sudoku: 4x4 with 2x2 boxes; verify unique solution and valid givens; optional 6x6 later.
- Visual differences: authored paired scenes with annotated target regions; avoid color-only cues; count each target once.
Adaptive proposal: use rolling accuracy, attempts and hints, with time only when enabled; increase/decrease one tier after sufficient observations; keep combat and learning tiers separate; avoid penalizing accessibility settings. Provide explanation after errors. Start with arithmetic, patterns and one logic puzzle.
