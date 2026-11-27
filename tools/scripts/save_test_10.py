import json
import os

model_test_10 = {
    "model_test_number": 10,
    "title": "BRAC University Admission Model Test 10",
    "source_pages": [
        "page_074.jpg",
        "page_075.jpg",
        "page_076.jpg",
        "page_077.jpg",
        "page_078.jpg",
        "page_079.jpg",
        "page_080.jpg",
        "page_081.jpg",
        "page_082.jpg"
    ],
    "sections": {
        "section_a": {
            "section_title": "Section A: English Language",
            "cloze_test": {
                "instructions": "Read the following text and fill in the blanks with the most suitable answer from the box below:",
                "passage": "Forests have a great floral (1) _______. There are large trees, creepers and climbers, grasses, bushes, shrubs and plants that grow in forests. Forests are also habitats to many wildlife species. A large variety of animals, birds, reptiles and insects (2) _______ in forests.\n\nIn the forest we can hear the roaring of the lion, the (3) _______ of the elephant, the chattering of monkeys and the sweet calls and songs of birds. We can see many colourful birds, many beautiful butterflies flitting around and many small insects and reptiles in the forest. For all these (4) _______ species; the forest is their home.\n\nNatural and semi-natural forests are (5) _______ all over the world. Although data sources remain (6) _______ and sometimes inaccurate, research by the UN Food and Agriculture Organization (FAO) suggests that forest cover is decreasing in almost all the tropical and subtropical countries of Africa, Asia and Latin America, and also in much of Oceania. Net (7) _______ occurred in at least 75 countries in 1990, and in 46 the rate of loss increased during the 1980s.\n\n(8) _______ can and should play a beneficial role in helping to maintain high quality forests. Unfortunately, in practice, the (9) _______ is often true, and forestry operations are destroying natural forests, establishing environmentally damaging plantations and (10) _______ the management of semi-natural forests to the extent that other forest functions are lost.",
                "questions": [
                    {
                        "question_number": 1,
                        "options": {"A": "uniformity", "B": "diversity", "C": "conformity", "D": "sameness"},
                        "correct_answer": "B",
                        "explanation": "\"Diversity\" means variety"
                    },
                    {
                        "question_number": 2,
                        "options": {"A": "live", "B": "static", "C": "inert", "D": "dormant"},
                        "correct_answer": "A",
                        "explanation": "\"Live\" means dwell/ exist"
                    },
                    {
                        "question_number": 3,
                        "options": {"A": "trumpeton", "B": "trumpeting", "C": "suppressing", "D": "concealing"},
                        "correct_answer": "B",
                        "explanation": "\"Trumpeting\" means the natural sound elephants make using their trunks"
                    },
                    {
                        "question_number": 4,
                        "options": {"A": "wildlife", "B": "domestic life", "C": "captive life", "D": "tamed life"},
                        "correct_answer": "A",
                        "explanation": "\"Wildlife species\" means all the animals that lives freely in nature"
                    },
                    {
                        "question_number": 5,
                        "options": {"A": "destructive", "B": "destroying", "C": "being destroyed", "D": "destruction"},
                        "correct_answer": "C",
                        "explanation": "\"Being destroyed\" means being diminished/removed"
                    },
                    {
                        "question_number": 6,
                        "options": {"A": "satisfying", "B": "sufficient", "C": "ample", "D": "inadequate"},
                        "correct_answer": "D",
                        "explanation": "\"Inadequate\" here indicates not enough"
                    },
                    {
                        "question_number": 7,
                        "options": {"A": "losses", "B": "gains", "C": "benefits", "D": "assets"},
                        "correct_answer": "A",
                        "explanation": "\"Losses\" means failing to keep something"
                    },
                    {
                        "question_number": 8,
                        "options": {"A": "Urban development", "B": "Forestry", "C": "Degradation", "D": "Forestation"},
                        "correct_answer": "B",
                        "explanation": "\"Forestry\" means the natural region filled with trees"
                    },
                    {
                        "question_number": 9,
                        "options": {"A": "extraversion", "B": "disclosure", "C": "reverse", "D": "candour"},
                        "correct_answer": "C",
                        "explanation": "\"Reverse\" means the opposite"
                    },
                    {
                        "question_number": 10,
                        "options": {"A": "intensifying", "B": "abating", "C": "intensified", "D": "alleviation"},
                        "correct_answer": "A",
                        "explanation": "\"Intensifying\" means making it more extreme"
                    }
                ]
            },
            "grammar_and_vocabulary": {
                "instructions": "Read the questions carefully and answer them. Each question contains 1 mark.",
                "questions": [
                    {
                        "question_number": 11,
                        "question": "_______ he was tired and exhausted, John decided to finish _______ homework.",
                        "options": {
                            "A": "Though, her",
                            "B": "Even if, his",
                            "C": "Although, his",
                            "D": "Despite, their"
                        },
                        "correct_answer": "C",
                        "explanation": "\"Although\" is used to show the relationship between two clauses. \"His\" is being used as a possessive determiner which is referring to the noun \"homework\"."
                    },
                    {
                        "question_number": 12,
                        "question": "Which of the following punctuation forms is correct?",
                        "options": {
                            "A": "She bought everything for the party: decorations, food, drinks, and party favors; yet, she forgot to invite half of the guests.",
                            "B": "She bought everything for the party decorations: food, drinks, and party favors; yet, she forgot to invite half of the guests",
                            "C": "She bought everything for the party: decorations, food, drinks, and party favors yet she forgot to invite half of the guests.",
                            "D": "She bought everything for the party: decorations food drinks, and party favors; yet, she forgot to invite half of the guests."
                        },
                        "correct_answer": "A",
                        "explanation": "(:) for category points (,) for separation (;) for adding 2 separate but related clauses."
                    },
                    {
                        "question_number": 13,
                        "question": "Which of the following statements is correct?",
                        "options": {
                            "A": "When have you pass your HSC?",
                            "B": "He wants admission to Dhaka College",
                            "C": "Neither of these buses goes past this historic monument",
                            "D": "He casted his vote for you"
                        },
                        "correct_answer": "C",
                        "explanation": "Singular verb (goes) for neither, correct tense. Correct answer for incorrect options: (A) When did you pass your HSC?, (B) He wants to get admitted in Dhaka College, (D) He cast his vote for you."
                    },
                    {
                        "question_number": 14,
                        "question": "The dog suddenly jumped _______ the fence and disappeared _______ the bushes.",
                        "options": {
                            "A": "On, in",
                            "B": "To, into",
                            "C": "At, between",
                            "D": "Over, into"
                        },
                        "correct_answer": "D",
                        "explanation": "\"Over the fence\" and \"disappeared into\" are appropriate prepositions."
                    },
                    {
                        "question_number": 15,
                        "question": "He gave her _______ piece of advice before _______ meeting with _______ manager.",
                        "options": {
                            "A": "An, a, the",
                            "B": "The, the, the",
                            "C": "A, the, an",
                            "D": "A, the, the"
                        },
                        "correct_answer": "D",
                        "explanation": "\"A\" or \"an\" is used to indicate something non-specific; \"The\" is used to indicate a specific event, person, or place."
                    }
                ]
            },
            "reading_comprehension": {
                "passage": "The atmosphere forms a gaseous, protective envelope around Earth. It protects the planet from the cold of space, from harmful ultraviolet light, and from all but the largest meteors. After travelling over 93 million miles, solar energy strikes the atmosphere and Earth's surface, warming the planet and creating what is known as the biosphere, the region of Earth capable of sustaining life. Solar radiation in combination with the planet's rotation causes the atmosphere to circulate. Atmospheric circulation is one important reason that life on Earth can exist at higher latitudes because equatorial heat is transported poleward, moderating the climate.\n\nThe equatorial region is the warmest part of the earth because it receives the most direct and, therefore, strongest solar radiation. The plane in which the earth revolves around the sun is called the ecliptic. Earth's axis is inclined 23.44 degrees with respect to the ecliptic. This inclined axis is responsible for our changing seasons because, as seen from the earth, the sun oscillates back and forth across the equator in an annual cycle. On or about June 21 each year, the sun reaches the Tropic of Cancer, 23.5 degrees north latitude. This is the northernmost point where the sun can be directly overhead. On or about December 21 of each year, the sun reaches the Tropic of Capricorn, 66.5 degrees south latitude. This is the southernmost point at which the sun can be directly overhead. The polar regions are the coldest parts of the earth because they receive the least direct and, therefore, the weakest solar radiation. Here solar radiation strikes at a very oblique angle and thus spreads the same amount of energy over a greater area than in the equatorial regions. A static envelope of air surrounding the earth would produce an extremely hot, uninhabitable equatorial region, while the polar regions would remain inhospitably cold.\n\nThe transport of water vapour in the atmosphere is an important mechanism by which heat energy is redistributed poleward. When water evaporates into the air and becomes water vapour, it absorbs energy. At the equator, air saturated with water vapour rises high into the atmosphere where winds aloft carry it poleward. As this moist air approaches the polar regions, it cools and sinks back to earth. At some point, the water vapour condenses out of the air as rain or snow, releasing energy in the process. The now-dry polar air flows back toward the equator to repeat the convection cycle. In this way, heat energy absorbed at the equator is deposited at the poles and the temperature gradient between these regions is reduced.\n\nThe circulation of the atmosphere and the weather it generates is but one example of the many complex, interdependent events of nature. The web of life depends on the proper functioning of these natural mechanisms for its continued existence. Global warming, the hole in the atmosphere's ozone layer, and increasing air and water pollution pose serious, long-term threats to the biosphere. Given the high degree of nature's interconnectedness, it is quite possible that the most serious threats have yet to be recognized.",
                "questions": [
                    {
                        "question_number": 16,
                        "question": "Which best defines the word 'Sustaining' as it is used in the first paragraph?",
                        "options": {
                            "A": "Ignoring",
                            "B": "Preserving",
                            "C": "Negligence",
                            "D": "Damage"
                        },
                        "correct_answer": "B",
                        "explanation": "\"Sustaining\" means \"Preserving\" i.e. keeping something going."
                    },
                    {
                        "question_number": 17,
                        "question": "What is called the plane in which the earth revolves around the sun?",
                        "options": {
                            "A": "Celestial",
                            "B": "Equatorial",
                            "C": "Ecliptic",
                            "D": "Longitudinal plane"
                        },
                        "correct_answer": "C",
                        "explanation": "Mentioned in paragraph 2, sentence 2: 'The plane in which the earth revolves around the sun is called the ecliptic.'"
                    },
                    {
                        "question_number": 18,
                        "question": "Which of the following statements is correct?",
                        "options": {
                            "A": "The atmosphere is in plasma form",
                            "B": "The equatorial region is the coldest part of the earth",
                            "C": "After travelling over 903 million miles, solar energy strikes the atmosphere",
                            "D": "The polar regions are the coldest parts of the earth"
                        },
                        "correct_answer": "D",
                        "explanation": "Mentioned in paragraph 2, lines 8-9: 'The polar regions are the coldest parts of the earth'."
                    },
                    {
                        "question_number": 19,
                        "question": "What is the most suitable TITLE for this passage?",
                        "options": {
                            "A": "Equatorial region of Earth",
                            "B": "The Earth's Atmosphere",
                            "C": "The circulation of the Atmosphere",
                            "D": "The polar regions of Atmosphere"
                        },
                        "correct_answer": "B",
                        "explanation": "Because it describes all aspects of climate, structure, and regions of the Earth's atmosphere."
                    },
                    {
                        "question_number": 20,
                        "question": "Why does an equivalent amount of energy spread over a larger area than it does in the equatorial regions?",
                        "options": {
                            "A": "Because the solar radiation strikes in",
                            "B": "Because the solar radiation strikes in the same angle",
                            "C": "Because of the polar regions",
                            "D": "Because the solar radiation strikes at a very oblique angle"
                        },
                        "correct_answer": "D",
                        "explanation": "Mentioned in paragraph 2, lines 9-10: 'Here solar radiation strikes at a very oblique angle and thus spreads the same amount of energy over a greater area'."
                    }
                ]
            }
        },
        "section_b": {
            "section_title": "Section B: English Composition",
            "instructions": "Write a composition, not exceeding 200 words, expressing your opinion about the topic below.",
            "topics": [
                {
                    "topic_number": 1,
                    "prompt": "\"Justice cannot be for one side alone, but must be for both.\" - Eleanor Roosevelt. Do you think the justice system is truly impartial?"
                },
                {
                    "topic_number": 2,
                    "prompt": "Mental health awareness has increased in recent years, but negative attitudes and misconceptions about mental illness still persist in many societies. Do you think more needs to be done to address mental health issues and combat these negative attitudes? Discuss your perspective, providing reasoning and examples."
                }
            ]
        },
        "section_c": {
            "section_title": "Section C: Mathematics",
            "questions": [
                {
                    "question_number": 1,
                    "question": "If log(m/n) + log(n/m) = log(1/m - 1/n), then:",
                    "options": {
                        "A": "m - n + mn = 0",
                        "B": "m + n + mn = 0",
                        "C": "m + n + mn = 1",
                        "D": "m - n + mn = -1"
                    },
                    "correct_answer": "A",
                    "explanation": "log(m/n) + log(n/m) = log((m/n) · (n/m)) = log(1) = 0. So log(1/m - 1/n) = 0 => 1/m - 1/n = 1 => (n - m)/mn = 1 => n - m = mn => m - n + mn = 0."
                },
                {
                    "question_number": 2,
                    "question": "Find the union of the sets {a, b, c} and {c, d, e}?",
                    "options": {
                        "A": "{a, b, c, c, d, e}",
                        "B": "{a, b, c, d, e}",
                        "C": "{c}",
                        "D": "{d, e}"
                    },
                    "correct_answer": "B",
                    "explanation": "{a, b, c} ∪ {c, d, e} = {a, b, c, d, e}."
                },
                {
                    "question_number": 3,
                    "question": "If the area of ΔABC is 15, then what's the area of ΔDEF? [AB = 6, DB = 2, BE = 3]",
                    "diagram_description": "Parallel lines CF and ABE. Line CF on top, base ABE at bottom. Triangle ABC has base AB = 6, and triangle DEF has base DE = DB + BE = 2 + 3 = 5, both between the same parallels having equal height h.",
                    "options": {
                        "A": "15",
                        "B": "12.5",
                        "C": "17.5",
                        "D": "none"
                    },
                    "correct_answer": "B",
                    "explanation": "Area(ΔABC) = 1/2 · AB · h = 15 => 1/2 · 6 · h = 15 => h = 5. Now DE = DB + BE = 2 + 3 = 5. Area(ΔDEF) = 1/2 · DE · h = 1/2 · 5 · 5 = 12.5."
                },
                {
                    "question_number": 4,
                    "question": "If any two sides of a triangle are not equal, then what type of triangle can it be-",
                    "options": {
                        "A": "scalene",
                        "B": "equilateral",
                        "C": "right angle",
                        "D": "both a & c"
                    },
                    "correct_answer": "D",
                    "explanation": "Scalene triangles and scalene right-angled triangles both have unequal sides, so it can be scalene or right-angled (both a & c)."
                },
                {
                    "question_number": 5,
                    "question": "If the radius of the circle is 6, then find the area of the shaded region?",
                    "diagram_description": "Circle of radius 6 inscribed in a square, with the four corner regions outside the circle shaded.",
                    "options": {
                        "A": "124 - 12π",
                        "B": "112π - 144",
                        "C": "104 - 24π",
                        "D": "144 - 12π"
                    },
                    "correct_answer": "B",
                    "explanation": "Diameter = 2 × 6 = 12 = side of square. Area of shaded region = Area of square - Area of circle = 12^2 - π(6)^2 = 144 - 36π. (Note: Solution key marked B with text indicating square minus circle area calculation)."
                },
                {
                    "question_number": 6,
                    "question": "If a^3 - b^3 = 0 and a^2 + ab + b^2 = 5 then (a - b) = ?",
                    "options": {
                        "A": "3",
                        "B": "2",
                        "C": "1",
                        "D": "0"
                    },
                    "correct_answer": "D",
                    "explanation": "a^3 - b^3 = (a - b)(a^2 + ab + b^2) = 0 => (a - b) · 5 = 0 => a - b = 0."
                },
                {
                    "question_number": 7,
                    "question": "x^2 + x + 1 = 0 is an equation and a, b are the roots [মূল] of it. Find equation whose roots [মূল] are (a - 5) and (b - 5).",
                    "options": {
                        "A": "x^2 + 11x + 31 = 0",
                        "B": "x^2 + 9x + 21 = 0",
                        "C": "x^2 - 21x + 9 = 0",
                        "D": "None"
                    },
                    "correct_answer": "A",
                    "explanation": "Let y = x - 5 => x = y + 5. Substitute into original equation: (y + 5)^2 + (y + 5) + 1 = 0 => y^2 + 10y + 25 + y + 5 + 1 = 0 => y^2 + 11y + 31 = 0."
                },
                {
                    "question_number": 8,
                    "question": "tan 3θ = sin 6θ when θ = ?",
                    "options": {
                        "A": "10°",
                        "B": "15°",
                        "C": "30°",
                        "D": "None"
                    },
                    "correct_answer": "B",
                    "explanation": "For θ = 15°: tan(3 × 15°) = tan 45° = 1; sin(6 × 15°) = sin 90° = 1. Therefore, tan 3θ = sin 6θ."
                },
                {
                    "question_number": 9,
                    "question": "e^0 is a/an -",
                    "options": {
                        "A": "rational number",
                        "B": "irrational number",
                        "C": "natural number",
                        "D": "both a & c"
                    },
                    "correct_answer": "D",
                    "explanation": "e^0 = 1, which is both a natural number (N) and a rational number (Q)."
                },
                {
                    "question_number": 10,
                    "question": "(3 · 2^n - 4 · 2^(n-2)) / (2^n - 2^(n-1)) = ?",
                    "options": {
                        "A": "3",
                        "B": "4",
                        "C": "5",
                        "D": "6"
                    },
                    "correct_answer": "B",
                    "explanation": "Numerator: 3 · 2^n - 4 · 2^n · 2^-2 = 3 · 2^n - 2^n = 2 · 2^n. Denominator: 2^n - 2^n · 2^-1 = 2^n(1 - 1/2) = (1/2) · 2^n. Value = (2 · 2^n) / ((1/2) · 2^n) = 2 / (1/2) = 4."
                },
                {
                    "question_number": 11,
                    "question": "x^2 + 1/x^2 = 2, then x - 1/x = ?",
                    "options": {
                        "A": "1",
                        "B": "0",
                        "C": "3",
                        "D": "2"
                    },
                    "correct_answer": "B",
                    "explanation": "(x - 1/x)^2 = x^2 + 1/x^2 - 2 = 2 - 2 = 0 => x - 1/x = 0."
                },
                {
                    "question_number": 12,
                    "question": "sec(60 + θ) - cosec(30 - θ) + tan(50 + θ) - cot(40 - θ) = ?",
                    "options": {
                        "A": "√3 / 2",
                        "B": "1",
                        "C": "0",
                        "D": "1/2"
                    },
                    "correct_answer": "C",
                    "explanation": "cosec(30 - θ) = cosec(90 - (60 + θ)) = sec(60 + θ), so sec(60 + θ) - cosec(30 - θ) = 0. Similarly, cot(40 - θ) = cot(90 - (50 + θ)) = tan(50 + θ), so tan(50 + θ) - cot(40 - θ) = 0. Total = 0."
                },
                {
                    "question_number": 13,
                    "question": "If g(x) = 1/(4x + 3) then what is g^-1(x)?",
                    "options": {
                        "A": "(1 - 3x)/4x",
                        "B": "(1 + 3x)/4x",
                        "C": "(3x - 1)/4x",
                        "D": "(-1 - 3x)/4x"
                    },
                    "correct_answer": "A",
                    "explanation": "y = 1/(4x + 3) => 4x + 3 = 1/y => 4x = 1/y - 3 = (1 - 3y)/y => x = (1 - 3y)/(4y). So g^-1(x) = (1 - 3x)/(4x)."
                },
                {
                    "question_number": 14,
                    "question": "If 2x < -5 then which one of the following is correct?",
                    "options": {
                        "A": "4x > -10",
                        "B": "-4x > 10",
                        "C": "4x > 10",
                        "D": "-4x < 10"
                    },
                    "correct_answer": "B",
                    "explanation": "Multiplying both sides by -2 reverses the inequality: 2x · (-2) > -5 · (-2) => -4x > 10."
                },
                {
                    "question_number": 15,
                    "question": "If f(x) = √(x - 1) and g(x) = 1/(x - 1), then what's the domain of gof(x)) = ?",
                    "options": {
                        "A": "x ∈ [1, 2) ∪ (2, ∞)",
                        "B": "x > 1",
                        "C": "x < 1",
                        "D": "x ≤ 1"
                    },
                    "correct_answer": "A",
                    "explanation": "gof(x) = g(f(x)) = 1 / (√(x - 1) - 1). For f(x) to be real, x - 1 ≥ 0 => x ≥ 1. For denominator ≠ 0, √(x - 1) - 1 ≠ 0 => √(x - 1) ≠ 1 => x - 1 ≠ 1 => x ≠ 2. Hence domain is [1, 2) ∪ (2, ∞)."
                }
            ]
        },
        "section_d": {
            "section_title": "Section D: Higher Mathematics & Physics",
            "questions": [
                {
                    "question_number": 1,
                    "subject": "Higher Mathematics",
                    "question": "What is the value of ∫ dx?",
                    "options": {
                        "A": "1",
                        "B": "c",
                        "C": "x + c",
                        "D": "x^2"
                    },
                    "correct_answer": "C",
                    "explanation": "∫ 1 dx = x + c."
                },
                {
                    "question_number": 2,
                    "subject": "Higher Mathematics",
                    "question": "What is the value of d/dx [ln(e^x)]?",
                    "options": {
                        "A": "e^x / lnx",
                        "B": "e^x",
                        "C": "1",
                        "D": "0"
                    },
                    "correct_answer": "C",
                    "explanation": "d/dx [ln(e^x)] = d/dx [x] = 1 (or via chain rule: (1/e^x) · e^x = 1)."
                },
                {
                    "question_number": 3,
                    "subject": "Higher Mathematics",
                    "question": "What is the value of lim_{x->∞} (2x / (x + 1))?",
                    "options": {
                        "A": "1",
                        "B": "2",
                        "C": "0",
                        "D": "-1"
                    },
                    "correct_answer": "B",
                    "explanation": "lim_{x->∞} 2x / (x + 1) = lim_{x->∞} 2 / (1 + 1/x) = 2 / (1 + 0) = 2."
                },
                {
                    "question_number": 4,
                    "subject": "Higher Mathematics",
                    "question": "∫_1^2 4x(1 - x^2) dx = ?",
                    "options": {
                        "A": "-9",
                        "B": "-8",
                        "C": "5",
                        "D": "2"
                    },
                    "correct_answer": "A",
                    "explanation": "∫_1^2 (4x - 4x^3) dx = [2x^2 - x^4]_1^2 = (2(4) - 16) - (2(1) - 1) = (8 - 16) - (2 - 1) = -8 - 1 = -9."
                },
                {
                    "question_number": 5,
                    "subject": "Higher Mathematics",
                    "question": "If f(x) = (3x + 2)/(4x + 5) then which one of the following will be f^-1(x)?",
                    "options": {
                        "A": "(5x + 2)/(4x + 3)",
                        "B": "(-5x + 2)/(4x - 3)",
                        "C": "(5x - 2)/(4x + 5)",
                        "D": "(5x - 2)/(4x - 3)"
                    },
                    "correct_answer": "B",
                    "explanation": "y = (3x + 2)/(4x + 5) => 4xy + 5y = 3x + 2 => 5y - 2 = 3x - 4xy = x(3 - 4y) => x = (5y - 2)/(3 - 4y) = (-5y + 2)/(4y - 3). Thus f^-1(x) = (-5x + 2)/(4x - 3)."
                },
                {
                    "question_number": 6,
                    "subject": "Physics",
                    "question": "Which one is correct?",
                    "options": {
                        "A": "g' = g - ω^2 R cos^2 θ",
                        "B": "g' = g - ω R cos^2 θ",
                        "C": "g' = g - ω^2 R cos θ",
                        "D": "g' = g + ω^2 R cos^2 θ"
                    },
                    "correct_answer": "A",
                    "explanation": "Effective acceleration due to gravity at latitude θ is reduced by centrifugal acceleration: g' = g - ω^2 R cos^2 θ."
                },
                {
                    "question_number": 7,
                    "subject": "Physics",
                    "question": "The position vector [অবস্থান ভেক্টর] of the point (1, 2, 0) is-",
                    "options": {
                        "A": "i + j + k",
                        "B": "i + 2j + 2k",
                        "C": "i + 2j",
                        "D": "2j + k"
                    },
                    "correct_answer": "C",
                    "explanation": "For coordinates (x, y, z) = (1, 2, 0), position vector r = 1·i + 2·j + 0·k = i + 2j."
                },
                {
                    "question_number": 8,
                    "subject": "Physics",
                    "question": "A 500 kg car is moving with a velocity of 18 km/h and it has an object of mass 99kg tied up on its roof. Find the momentum [ভরবেগ].",
                    "options": {
                        "A": "1995 kgms^-1",
                        "B": "2995 kgms^-1",
                        "C": "3995 kgms^-1",
                        "D": "29895 kgms^-1"
                    },
                    "correct_answer": "B",
                    "explanation": "Total mass M = 500 + 99 = 599 kg. Velocity v = 18 km/h = 18 × (5/18) = 5 ms^-1. Momentum P = M · v = 599 × 5 = 2995 kgms^-1."
                },
                {
                    "question_number": 9,
                    "subject": "Physics",
                    "question": "A book of mass 1 kg is lifted to a height of 2 m. What is the potential energy [বিভব শক্তি] of the book?",
                    "options": {
                        "A": "2 J",
                        "B": "9.8 J",
                        "C": "19.6 J",
                        "D": "20 J"
                    },
                    "correct_answer": "C",
                    "explanation": "Potential energy Ep = mgh = 1 kg × 9.8 ms^-2 × 2 m = 19.6 J."
                },
                {
                    "question_number": 10,
                    "subject": "Physics",
                    "question": "The scale of temperature [তাপমাত্রার স্কেল] in which the temperature is only positive is?",
                    "options": {
                        "A": "Farenheit",
                        "B": "Celcius",
                        "C": "Kelvin",
                        "D": "Reaumur"
                    },
                    "correct_answer": "C",
                    "explanation": "The Kelvin scale starts at absolute zero (0 K) and has no negative values."
                }
            ]
        },
        "section_e": {
            "section_title": "Section E: Biology & Chemistry",
            "questions": [
                {
                    "question_number": 1,
                    "subject": "Biology",
                    "question": "What is the protein storage leucoplast called?",
                    "options": {
                        "A": "Chromoplast",
                        "B": "Chloroplast",
                        "C": "Elaioplast",
                        "D": "Aleuroplast"
                    },
                    "correct_answer": "D",
                    "explanation": "Aleuroplasts (or proteinoplasts) are specialized leucoplasts that store protein."
                },
                {
                    "question_number": 2,
                    "subject": "Biology",
                    "question": "Which of the following shapes represents the telocentric arrangement of chromosomes?",
                    "options": {
                        "A": "V",
                        "B": "L",
                        "C": "J",
                        "D": "I"
                    },
                    "correct_answer": "D",
                    "explanation": "During anaphase, metacentric chromosomes appear V-shaped, submetacentric L-shaped, acrocentric J-shaped, and telocentric I-shaped (rod-like)."
                },
                {
                    "question_number": 3,
                    "subject": "Biology",
                    "question": "How much energy is produced by breaking down glucose in anaerobic respiration?",
                    "options": {
                        "A": "786",
                        "B": "686",
                        "C": "2",
                        "D": "389"
                    },
                    "correct_answer": "C",
                    "explanation": "Anaerobic respiration yields a net gain of 2 ATP molecules per molecule of glucose."
                },
                {
                    "question_number": 4,
                    "subject": "Biology",
                    "question": "Red blood cells are destroyed in which of the following organs?",
                    "options": {
                        "A": "Thymus",
                        "B": "Spleen",
                        "C": "Stomach",
                        "D": "Kidney"
                    },
                    "correct_answer": "B",
                    "explanation": "Old and damaged red blood cells (erythrocytes) are broken down and recycled primarily in the spleen (graveyard of RBCs)."
                },
                {
                    "question_number": 5,
                    "subject": "Biology",
                    "question": "How many bones are there in the skull?",
                    "options": {
                        "A": "23",
                        "B": "33",
                        "C": "29",
                        "D": "17"
                    },
                    "correct_answer": "C",
                    "explanation": "The human skull (including cranium: 8, face: 14, auditory ossicles: 6, and hyoid: 1) contains a total of 29 bones."
                },
                {
                    "question_number": 6,
                    "subject": "Chemistry",
                    "question": "What is the oxidation number of Mn in KMnO4?",
                    "options": {
                        "A": "+2",
                        "B": "+3",
                        "C": "+7",
                        "D": "+6"
                    },
                    "correct_answer": "C",
                    "explanation": "In KMnO4: (+1) + x + 4(-2) = 0 => x - 7 = 0 => x = +7."
                },
                {
                    "question_number": 7,
                    "subject": "Chemistry",
                    "question": "Electronic configuration of \"Mo\"-",
                    "options": {
                        "A": "[Kr] 4d^5 5s^2",
                        "B": "[Kr] 4d^5 5s^1",
                        "C": "[Kr] 4d^4 5s^2",
                        "D": "[Kr] 4d^6 5s^1"
                    },
                    "correct_answer": "B",
                    "explanation": "Molybdenum (Mo, atomic number 42) has an exceptional electronic configuration [Kr] 4d^5 5s^1 due to the extra stability of half-filled d-subshell."
                },
                {
                    "question_number": 8,
                    "subject": "Chemistry",
                    "question": "Which is the functional group of aldehydes?",
                    "options": {
                        "A": "-COOH",
                        "B": "-OH",
                        "C": "-CO",
                        "D": "-CHO"
                    },
                    "correct_answer": "D",
                    "explanation": "-CHO is the formyl/aldehyde functional group."
                },
                {
                    "question_number": 9,
                    "subject": "Chemistry",
                    "question": "What is the product of Hoffman degradation reaction?",
                    "options": {
                        "A": "Primary amine",
                        "B": "Secondary amine",
                        "C": "Tertiary amine",
                        "D": "Acid amine"
                    },
                    "correct_answer": "A",
                    "explanation": "The Hoffmann bromamide degradation converts primary amides into primary amines with one less carbon atom."
                },
                {
                    "question_number": 10,
                    "subject": "Chemistry",
                    "question": "Which of the following equations is balanced correctly?",
                    "options": {
                        "A": "2H2 + O2 -> 2H2O",
                        "B": "H2 + O2 -> H2O",
                        "C": "2H2 + O2 -> H2O",
                        "D": "H2 + 2O2 -> H2O2"
                    },
                    "correct_answer": "A",
                    "explanation": "2H2 + O2 -> 2H2O has 4 H atoms and 2 O atoms on both reactant and product sides."
                }
            ]
        },
        "section_f": {
            "section_title": "Section F: Drawing",
            "questions": [
                {
                    "question_number": 1,
                    "type": "freehand_sketching",
                    "instructions": "Draw the topic described below. Show your imagination using your free-hand sketching ability, proportioning, etc.",
                    "topic": "A bookshelf corner in your house."
                },
                {
                    "question_number": 2,
                    "type": "narrative_description",
                    "instructions": "Write a brief narration in Bangla or English about the topic below to describe in your own words.",
                    "topic": "A paddy field."
                }
            ]
        }
    }
}

with open(r"D:\Prep404\extracted_bracu_data\tests\model_test_10.json", "w", encoding="utf-8") as f:
    json.dump(model_test_10, f, indent=2, ensure_ascii=False)
print("Saved Model Test 10 successfully!")
