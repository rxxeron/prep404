import json
import os

model_test_30 = {
    "model_test_number": 30,
    "title": "BRAC University Admission Model Test 30",
    "source_pages": [
        "page_230.jpg",
        "page_231.jpg",
        "page_232.jpg",
        "page_233.jpg",
        "page_234.jpg",
        "page_235.jpg",
        "page_236.jpg"
    ],
    "sections": {
        "section_a": {
            "section_title": "Section A: English Language",
            "cloze_test": {
                "instructions": "Read the following text and fill in the blanks with the most suitable answer from the box below:",
                "passage": "All human beings as well as plants and animals operate with a 24-hour cycle called the (1) ______, also known as the sleep/wake cycle. This cycle (2) ______ by daylight and environmental temperature. Circadian rhythms are important in determining the sleeping and (3) ______ patterns of all living beings. All biological activities like hormone production and cell (4) ______ are linked with this daily cycle. The growth hormone, essential for the repair and (5) ______ processes of the body, is secreted during sleep. This is a natural repair (6) ______ of the body which happens while we are sleeping. Another hormone secreted during sleep is testosterone, the male hormone. So fitness aficionados (7) ______ in mind that at least 6-7 hours of sleep is as essential for muscle building as cardio muscle building exercises and diet.\n\nPoor sleep can lead to weight gain. People who do not get a good night's sleep always feel that they are low in energy and so are unable to follow any exercise regime during the day. Sleep (8) ______ disrupts the daily fluctuations in appetite hormones and is believed to disrupt appetite regulation. The feeling of low energy also leads to making wrong food choices, like foods rich in fats and sugar. (9) ______ of any physical activity and increased calorie intake weight gain happens. Inadequate sleep also causes levels of the stress hormone cortisol to rise. High cortisol levels and systemic (10) ______ can trigger or worsen insulin resistance which leads to diabetes and heart disease. Prolonged sleep loss can also lead to elevated blood pressure.",
                "questions": [
                    {
                        "question_number": 1,
                        "options": {
                            "A": "circadian rhythm",
                            "B": "irregular schedule",
                            "C": "Unpatterned cycle",
                            "D": "sporadic sleep"
                        },
                        "correct_answer": "A",
                        "explanation": "Circadian rhythm - the 24-hour internal clock in our brain that regulates the sleep-wake cycle."
                    },
                    {
                        "question_number": 2,
                        "options": {
                            "A": "will influence",
                            "B": "is influenced",
                            "C": "influenced",
                            "D": "influencing"
                        },
                        "correct_answer": "B",
                        "explanation": "Is influenced - is affected, is swayed, impacted."
                    },
                    {
                        "question_number": 3,
                        "options": {
                            "A": "feeding",
                            "B": "refraining",
                            "C": "abstaining",
                            "D": "demeaning"
                        },
                        "correct_answer": "A",
                        "explanation": "Feeding - eating, providing food, nourishing."
                    },
                    {
                        "question_number": 4,
                        "options": {
                            "A": "deterioration",
                            "B": "degeneration",
                            "C": "regeneration",
                            "D": "retrogression"
                        },
                        "correct_answer": "C",
                        "explanation": "Regeneration - renewal, restoration of cells or tissues."
                    },
                    {
                        "question_number": 5,
                        "options": {
                            "A": "decay",
                            "B": "degradation",
                            "C": "ruination",
                            "D": "restoration"
                        },
                        "correct_answer": "D",
                        "explanation": "Restoration - repair, recovery, returning to original condition."
                    },
                    {
                        "question_number": 6,
                        "options": {
                            "A": "mechanism",
                            "B": "ambiguity",
                            "C": "intuition",
                            "D": "disorder"
                        },
                        "correct_answer": "A",
                        "explanation": "Mechanism - process, system."
                    },
                    {
                        "question_number": 7,
                        "options": {
                            "A": "should release",
                            "B": "should keep",
                            "C": "abandon",
                            "D": "disclose"
                        },
                        "correct_answer": "B",
                        "explanation": "Should keep in mind - ought to be aware of, need to keep following."
                    },
                    {
                        "question_number": 8,
                        "options": {
                            "A": "plentitude",
                            "B": "sufficiency",
                            "C": "deprivation",
                            "D": "affluence"
                        },
                        "correct_answer": "C",
                        "explanation": "Deprivation - lack, absence, or loss."
                    },
                    {
                        "question_number": 9,
                        "options": {
                            "A": "In presence",
                            "B": "In addition",
                            "C": "In absence",
                            "D": "In addition to"
                        },
                        "correct_answer": "C",
                        "explanation": "In absence - when something is not present."
                    },
                    {
                        "question_number": 10,
                        "options": {
                            "A": "serenity",
                            "B": "tranquillity",
                            "C": "calmness",
                            "D": "inflammation"
                        },
                        "correct_answer": "D",
                        "explanation": "Inflammation - swelling, redness."
                    }
                ]
            },
            "grammar_and_vocabulary": {
                "instructions": "Read the questions carefully and answer them. Each question contains 1 mark.",
                "questions": [
                    {
                        "question_number": 11,
                        "question": "Which of the following statements is correct?",
                        "options": {
                            "A": "He suggested to go there",
                            "B": "We proceeded forward",
                            "C": "We came to a conclusion",
                            "D": "The is the reason why he did it"
                        },
                        "correct_answer": "C",
                        "explanation": "Came to a conclusion - to reach a decision or judgment."
                    },
                    {
                        "question_number": 12,
                        "question": "He works as ______ salesman at ______ store near the bridge.",
                        "options": {
                            "A": "A, an",
                            "B": "A, the",
                            "C": "The, a",
                            "D": "An, a"
                        },
                        "correct_answer": "B",
                        "explanation": "A - used before words starting with a consonant sound; The - indicates a specific store."
                    },
                    {
                        "question_number": 13,
                        "question": "The instructor had to prepare the question sets ______ so that they were ______ from one another.",
                        "options": {
                            "A": "Discretely, discreet",
                            "B": "Discreetly, discreet",
                            "C": "Discretely, discrete",
                            "D": "Discreetly, discrete"
                        },
                        "correct_answer": "D",
                        "explanation": "Discreetly - carefully; Discrete - individually separate."
                    },
                    {
                        "question_number": 14,
                        "question": "Participants in the survey could ______ choose from a list of possible answers ______ write in their own responses.",
                        "options": {
                            "A": "Either, or",
                            "B": "Either, nor",
                            "C": "Neither, or",
                            "D": "Either, but"
                        },
                        "correct_answer": "A",
                        "explanation": "\"Either...or\" is a correlative conjunction."
                    },
                    {
                        "question_number": 15,
                        "question": "She has been working ______ the company ______ last year.",
                        "options": {
                            "A": "For, since",
                            "B": "Since, for",
                            "C": "In, for",
                            "D": "For, in"
                        },
                        "correct_answer": "A",
                        "explanation": "Working for - having paid employment; Since - from a point in time."
                    }
                ]
            },
            "reading_comprehension": {
                "passage": "Hummingbirds, which are little, colourful birds with slender beaks, got their name from the humming sound they make when they flap their wings quickly. Hummingbirds are primarily found in the Americas and belong to the Trochilidae family, which is also their scientific name. The beautiful hummingbird comes in 350 different species, including the Bee, Anna, Ruby-Throated, and Topaz. The list, however, is updated each year as new varieties are identified. Hummingbirds, any of roughly 320 species of small, typically brightly coloured birds belonging to the Trochilidae family, which are normally classified with swifts in the order Apodiformes but are sometimes classified separately in the order Trochiliformes. Many species have dazzling, sparkling colours and finely developed feathers, which are normally only seen in males.\n\nHummingbirds of many species, such as the Bee, Anna, Topaz, and Ruby-Throated Hummingbirds, can be found in many parts of the world. Because these birds prefer warmth, getting closer to the equator is the quickest method to find one of these rare and distinctive species. One can still see almost half of the known species that live just near the equator over Mexico. The bird watchers can experience a wide variety of types of hummingbirds even in southern areas. The Southwestern states of California, Arizona, Texas, and New Mexico are some of the regions where these little birds can be found. Hummingbird sightings are common in these locales, such as the Davis Mountains State Park in Texas and even in the Ramsey Canyon Preserve in Arizona.\n\nOne of the most recognisable features of a hummingbird is its small size, in fact, several hummingbird species are the world's tiniest birds. Other species, on the other hand, are larger and more robust, though still small in comparison to most other birds. Hummingbirds may differ from other bird species in appearance, but they always have a distinctive form that makes them easily identifiable. Every hummingbird's shape includes a small streamlined body, long wings, and a long, thin bill. A hummingbird's most distinguishing physical feature is its needle-like bill. The bill is unusually long and thin in comparison to the bird's overall size, and it serves as a conduit for the bird's long and agile tongue to drink nectar from flowers, sap wells, and feeders.\n\nMany birds are hostile and will chase intruders out of their territory, but hummingbirds are among the most dangerous. This is even more incredible when you consider their diminutive size. Hummingbirds have been witnessed pushing many larger birds away from their favoured feeders and flowers, and these little birds will even attack other animals and humans, according to many birders.",
                "questions": [
                    {
                        "question_number": 16,
                        "question": "Which TITLE best expresses the author's main purpose in writing this text?",
                        "options": {
                            "A": "Hummingbird",
                            "B": "Hummingbird: A bee",
                            "C": "Hummingbird: Tiny & Colourful",
                            "D": "A bird named Hummingbird"
                        },
                        "correct_answer": "C",
                        "explanation": "It can be inferred by reading the entire passage."
                    },
                    {
                        "question_number": 17,
                        "question": "Which of this doesn't belong in the hummingbird category?",
                        "options": {
                            "A": "Ant",
                            "B": "Bee",
                            "C": "Anna",
                            "D": "Ruby-throat"
                        },
                        "correct_answer": "A",
                        "explanation": "\"Ant\" is not mentioned in line 1 of paragraph 2."
                    },
                    {
                        "question_number": 18,
                        "question": "Which best defines the word 'Dazzling' as it is used in the first paragraph?",
                        "options": {
                            "A": "Dull",
                            "B": "Sombre",
                            "C": "Obscure",
                            "D": "Shimmering"
                        },
                        "correct_answer": "D",
                        "explanation": "\"Dazzling\" means something that is extremely bright, shimmering."
                    },
                    {
                        "question_number": 19,
                        "question": "Which characteristics of Hummingbird's are mentioned in the final paragraph?",
                        "options": {
                            "A": "Qualities",
                            "B": "Behaviours & Gestures",
                            "C": "Food cycle",
                            "D": "Circulatory system"
                        },
                        "correct_answer": "B",
                        "explanation": "It is stated in lines 3-4 of the final paragraph."
                    },
                    {
                        "question_number": 20,
                        "question": "Which of the following statements is accurate?",
                        "options": {
                            "A": "They are the largest of all birds",
                            "B": "Hummingbirds are our native birds",
                            "C": "Ants are one type of hummingbirds",
                            "D": "The most distinctive physical characteristic of a hummingbird is its needle-like bill."
                        },
                        "correct_answer": "D",
                        "explanation": "It is stated in the 5th line of the 3rd paragraph."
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
                    "prompt": "Describe a skill you learned that has practical applications in your everyday life. Discuss the impact of this skill on your daily routines, relationships, or productivity, and how it has enhanced your quality of life."
                },
                {
                    "topic_number": 2,
                    "prompt": "Public transportation systems are crucial for reducing traffic congestion and air pollution in urban areas. Do you support government investment in expanding public transportation infrastructure? Discuss your perspective, providing reasoning and examples."
                }
            ]
        },
        "section_c": {
            "section_title": "Section C: Mathematics",
            "questions": [
                {
                    "question_number": 1,
                    "question": "If sinα = 0.5 then what will be cotα?",
                    "options": {
                        "A": "1/√3",
                        "B": "1",
                        "C": "√3",
                        "D": "Undefined"
                    },
                    "correct_answer": "C",
                    "explanation": "sin α = 0.5 ⇒ α = sin⁻¹(0.5) ⇒ α = 30°. Now, cot 30° = √3."
                },
                {
                    "question_number": 2,
                    "question": "Which of the following graph represents y = cosx?",
                    "options": {
                        "A": "Straight line",
                        "B": "Cosine wave",
                        "C": "Parabola",
                        "D": "A circle"
                    },
                    "correct_answer": "B",
                    "explanation": "The graph of y = cos x is a cosine wave."
                },
                {
                    "question_number": 3,
                    "question": "Which of the following is a whole number?",
                    "options": {
                        "A": "6/12",
                        "B": "20/40",
                        "C": "35/7",
                        "D": "0.212"
                    },
                    "correct_answer": "C",
                    "explanation": "35/7 = 5."
                },
                {
                    "question_number": 4,
                    "question": "A + B + C = π and A : B : C = 2 : 3 : 5, what will be tan 2C?",
                    "options": {
                        "A": "1",
                        "B": "√3",
                        "C": "0",
                        "D": "1/√2"
                    },
                    "correct_answer": "C",
                    "explanation": "2x + 3x + 5x = 10x = π ⇒ x = π/10 ⇒ 2 × C = 2 × 5 × π/10 = π ⇒ tan 2C = tan π = 0"
                },
                {
                    "question_number": 5,
                    "question": "(a + b)² - 2ab = ?",
                    "options": {
                        "A": "(a + b)²",
                        "B": "(a - b)²",
                        "C": "a² + b²",
                        "D": "Both a and c"
                    },
                    "correct_answer": "C",
                    "explanation": "a² + b² = (a + b)² - 2ab."
                },
                {
                    "question_number": 6,
                    "question": "Find the value of x when 5 log x - 10 = 35.",
                    "options": {
                        "A": "10⁸",
                        "B": "10⁹",
                        "C": "10²",
                        "D": "log 10"
                    },
                    "correct_answer": "B",
                    "explanation": "5 log x - 10 = 35 ⇒ 5 log x = 45 ⇒ log x = 9 ⇒ x = 10⁹."
                },
                {
                    "question_number": 7,
                    "question": "8⁻⁵ / 16⁻⁴ = ?",
                    "options": {
                        "A": "4",
                        "B": "3",
                        "C": "0.5",
                        "D": "2"
                    },
                    "correct_answer": "D",
                    "explanation": "8⁻⁵ / 16⁻⁴ = 2⁻¹⁵ / 2⁻¹⁶ = 2⁻¹⁵⁺¹⁶ = 2."
                },
                {
                    "question_number": 8,
                    "question": "What is the domain of g(x) = (x + 4) / 3?",
                    "options": {
                        "A": "All the real values of x such that x ≠ -4",
                        "B": "All the real values of x such that x ≥ -4",
                        "C": "All the real values of x such that x ≠ 2",
                        "D": "All real values of x"
                    },
                    "correct_answer": "D",
                    "explanation": "The given function is defined for all real values of x."
                },
                {
                    "question_number": 9,
                    "question": "If PQ = PR and ∠QPR = 80°, then ∠PQR = ?",
                    "options": {
                        "A": "50°",
                        "B": "90°",
                        "C": "65°",
                        "D": "68.5°"
                    },
                    "correct_answer": "A",
                    "explanation": "The triangle is isosceles; So, Sum of all angles: 180° = 80° + 2x ⇒ 2x = 100° ⇒ x = 50°"
                },
                {
                    "question_number": 10,
                    "question": "If f(x) = |x⁴ - 2|, what is the value of f(-5)?",
                    "options": {
                        "A": "562",
                        "B": "203",
                        "C": "623",
                        "D": "500"
                    },
                    "correct_answer": "C",
                    "explanation": "f(-5) = |(-5)⁴ - 2| = |625 - 2| = 623"
                },
                {
                    "question_number": 11,
                    "question": "If x + y = √121 and x - y = √169, xy = what?",
                    "options": {
                        "A": "-12",
                        "B": "-11",
                        "C": "12",
                        "D": "11"
                    },
                    "correct_answer": "A",
                    "explanation": "(x + y)² = (x - y)² + 4xy ⇒ 4xy = (√121)² - (√169)² ⇒ 4xy = 121 - 169 = -48 ⇒ xy = -12"
                },
                {
                    "question_number": 12,
                    "question": "If 1 - 2i is a root of an equation, then which one of the following is the correct one.",
                    "options": {
                        "A": "x² - 2x - 6 = 0",
                        "B": "x² - x - 5 = 0",
                        "C": "x² - 2x + 5 = 0",
                        "D": "x² - 2x - 5 = 0"
                    },
                    "correct_answer": "C",
                    "explanation": "Let, x = 1 - 2i ⇒ x - 1 = -2i ⇒ (x - 1)² = (-2i)² ⇒ x² - 2x + 1 = -4 ⇒ x² - 2x + 5 = 0"
                },
                {
                    "question_number": 13,
                    "question": "128 + 64 + 32 + ..... Which term is 1/2?",
                    "options": {
                        "A": "7th",
                        "B": "8th",
                        "C": "9th",
                        "D": "10th"
                    },
                    "correct_answer": "C",
                    "explanation": "nth term = arⁿ⁻¹ ⇒ 1/2 = 128(1/2)ⁿ⁻¹ ⇒ (1/2)ⁿ⁻¹ = 1/256 = (1/2)⁸ ⇒ n - 1 = 8 ⇒ n = 9"
                },
                {
                    "question_number": 14,
                    "question": "If set A = {1, 2, 3} and set B = {2, 3, 4}, which of the following is a subset of A?",
                    "options": {
                        "A": "{2, 4}",
                        "B": "{1, 2, 3, 4}",
                        "C": "{1, 2, 3}",
                        "D": "{4, 5}"
                    },
                    "correct_answer": "C",
                    "explanation": "Every set is a subset of itself."
                },
                {
                    "question_number": 15,
                    "question": "Solve the equation: -8x > -56",
                    "options": {
                        "A": "x < 8",
                        "B": "x < 7",
                        "C": "x > 6",
                        "D": "x > 7"
                    },
                    "correct_answer": "B",
                    "explanation": "Dividing by a negative number changes the direction of the inequality. So, -8x > -56 ⇒ -8x / -8 < -56 / -8 ⇒ x < 7"
                }
            ]
        },
        "section_d": {
            "section_title": "Section D: Higher Mathematics & Physics",
            "questions": [
                {
                    "question_number": 1,
                    "question": "If y = x⁴ - 4x³ + 4x² + 5 then what will be the minimum value [লঘুমান]?",
                    "options": {
                        "A": "10",
                        "B": "5",
                        "C": "15",
                        "D": "20"
                    },
                    "correct_answer": "B",
                    "explanation": "y = x⁴ - 4x³ + 4x² + 5 ⇒ y' = 4x³ - 12x² + 8x = 0 ⇒ x(4x² - 12x + 8) = 0 ⇒ x = 0, 1, 2. y'' = 12x² - 24x + 8 ⇒ y''(0) = 8 > 0. For x = 0 (and x = 2), minimum value exists and that is f(0) = f(2) = 5."
                },
                {
                    "question_number": 2,
                    "question": "What is the value of ∫₀^(π/2) sin² 2θ dθ?",
                    "options": {
                        "A": "π/3",
                        "B": "π/2",
                        "C": "π/4 - 1",
                        "D": "π/4"
                    },
                    "correct_answer": "D",
                    "explanation": "∫₀^(π/2) sin² 2θ dθ = 1/2 ∫₀^(π/2) (1 - cos 4θ) dθ = 1/2 [θ - sin(4θ)/4]₀^(π/2) = 1/2 (π/2) = π/4."
                },
                {
                    "question_number": 3,
                    "question": "∫₀¹ (3x + 1)⁴ dx = ?",
                    "options": {
                        "A": "4",
                        "B": "5.5",
                        "C": "68.2",
                        "D": "2"
                    },
                    "correct_answer": "C",
                    "explanation": "∫₀¹ (3x + 1)⁴ dx = [1/15 (3x + 1)⁵]₀¹ = (4⁵ - 1⁵)/15 = (1024 - 1)/15 = 1023/15 = 341/5 = 68.2."
                },
                {
                    "question_number": 4,
                    "question": "lim_{x -> -2} (x³ + 8)/(x + 2) = ?",
                    "options": {
                        "A": "10",
                        "B": "8",
                        "C": "6",
                        "D": "12"
                    },
                    "correct_answer": "D",
                    "explanation": "lim_{x -> -2} (x³ + 8)/(x + 2) = lim_{x -> -2} (x + 2)(x² - 2x + 4)/(x + 2) = lim_{x -> -2} (x² - 2x + 4) = (-2)² - 2(-2) + 4 = 12."
                },
                {
                    "question_number": 5,
                    "question": "If K(x) = 6x² + 2px + 4 and K(2) = 56, then p = ?",
                    "options": {
                        "A": "7",
                        "B": "20",
                        "C": "-3",
                        "D": "None"
                    },
                    "correct_answer": "A",
                    "explanation": "K(2) = 6(2)² + 2p(2) + 4 = 24 + 4p + 4 = 4p + 28 = 56 ⇒ 4p = 28 ⇒ p = 7."
                },
                {
                    "question_number": 6,
                    "question": "A ball has a mass of 5kg. What will be its weight?",
                    "options": {
                        "A": "9 N",
                        "B": "4 N",
                        "C": "49 N",
                        "D": "69 N"
                    },
                    "correct_answer": "C",
                    "explanation": "W = mg = 5 × 9.8 = 49 N."
                },
                {
                    "question_number": 7,
                    "question": "A body in rotational motion [ঘূর্ণন গতিতে] possesses rotational kinetic energy [গতিশক্তি] given by?",
                    "options": {
                        "A": "KE = 1/2 I²ω",
                        "B": "KE = 1/2 Iω²",
                        "C": "KE = 2I²ω",
                        "D": "KE = I²ω"
                    },
                    "correct_answer": "B",
                    "explanation": "Kinetic Energy of an object or body that is in rotational motion, KE = 1/2 Iω² where, I is moment of inertia and ω is the angular velocity."
                },
                {
                    "question_number": 8,
                    "question": "If two vectors P = 3î + 4ĵ - 15k̂ and Q = 2î + aĵ - 10k̂ are parallel to each other then what is the value of a?",
                    "options": {
                        "A": "8/3",
                        "B": "3/8",
                        "C": "80/3",
                        "D": "None"
                    },
                    "correct_answer": "A",
                    "explanation": "3/2 = 4/a = -15/-10 ⇒ 3a = 8 ⇒ a = 8/3."
                },
                {
                    "question_number": 9,
                    "question": "A plate has been thrown into the water. If another plate is thrown into the water, then the buoyant force on the first plate will-",
                    "options": {
                        "A": "Increase",
                        "B": "Decrease",
                        "C": "Remain same",
                        "D": "None"
                    },
                    "correct_answer": "C",
                    "explanation": "The buoyant force on an object depends only on the volume of water it displaces, not on how many other objects are present."
                },
                {
                    "question_number": 10,
                    "question": "When will a person feel weightless [ওজনহীন] on a lift?",
                    "options": {
                        "A": "If lift goes up at a uniform velocity",
                        "B": "Goes down at uniform velocity",
                        "C": "Goes up at g acceleration",
                        "D": "Goes down at g acceleration"
                    },
                    "correct_answer": "D",
                    "explanation": "A person feels weightless when the lift accelerates downward at g, making the normal force zero."
                }
            ]
        },
        "section_e": {
            "section_title": "Section E: Biology & Chemistry",
            "questions": [
                {
                    "question_number": 1,
                    "question": "What is a cell containing multiple nuclei called?",
                    "options": {
                        "A": "Coenocyte",
                        "B": "Plasmid",
                        "C": "Phaegocyte",
                        "D": "Karyolymph"
                    },
                    "correct_answer": "A",
                    "explanation": "Coenocyte is a multinucleate cell."
                },
                {
                    "question_number": 2,
                    "question": "Krebs cycle takes place-",
                    "options": {
                        "A": "Mitochondria",
                        "B": "Nucleus",
                        "C": "Ribosome",
                        "D": "Golgi Body"
                    },
                    "correct_answer": "A",
                    "explanation": "Krebs cycle takes place in the mitochondria in eukaryotic cells."
                },
                {
                    "question_number": 3,
                    "question": "Which of the following plants doesn't have hydathodes?",
                    "options": {
                        "A": "Grass",
                        "B": "Tomato",
                        "C": "Strawberry",
                        "D": "Oranges"
                    },
                    "correct_answer": "D",
                    "explanation": "Tomatoes, strawberries, and grasses have hydathodes (specialized pores for guttation); citrus plants like oranges lack them."
                },
                {
                    "question_number": 4,
                    "question": "Which is a protein digesting enzyme?",
                    "options": {
                        "A": "Lipase",
                        "B": "Pepsin",
                        "C": "Lactase",
                        "D": "Isomaltase"
                    },
                    "correct_answer": "B",
                    "explanation": "Pepsin digests proteins into peptides."
                },
                {
                    "question_number": 5,
                    "question": "Life span of human red blood cell is-",
                    "options": {
                        "A": "110 days",
                        "B": "120 days",
                        "C": "130 days",
                        "D": "140 days"
                    },
                    "correct_answer": "B",
                    "explanation": "The normal lifespan of human red blood cells (erythrocytes) is about 120 days."
                },
                {
                    "question_number": 6,
                    "question": "Complete the reaction: 2KMnO₄ + 5H₂S + 3H₂SO₄ →",
                    "options": {
                        "A": "4K₂SO₄ + MnSO₄ + 7H₂O + 5S",
                        "B": "4K₂SO₄ + 3MnSO₄ + 7H₂O + S",
                        "C": "K₂SO₄ + 2MnSO₄ + 8H₂O + 5S",
                        "D": "K₂SO₄ + MnSO₄ + 8H₂O + 2S"
                    },
                    "correct_answer": "C",
                    "explanation": "2KMnO₄ + 5H₂S + 3H₂SO₄ → K₂SO₄ + 2MnSO₄ + 8H₂O + 5S. H₂S acts as a reducing agent. Each H₂S molecule gets oxidized to S. The sulfur in H₂S goes from an oxidation state of -2 (in H₂S) to 0 (in S). The MnO₄⁻ ion acts as an oxidizing agent and gets reduced. Mn in KMnO₄ is reduced from an oxidation state of +7 (in MnO₄⁻) to +2 (in MnSO₄). H₂SO₄ provides the necessary acidic environment, and it forms K₂SO₄ and MnSO₄ as the final products."
                },
                {
                    "question_number": 7,
                    "question": "pH of Milimolar solution of HCl-",
                    "options": {
                        "A": "2",
                        "B": "3",
                        "C": "1",
                        "D": "4"
                    },
                    "correct_answer": "B",
                    "explanation": "Millimolar solution means 0.001M or (1/1000 mole). pH = -log[0.001] = 3."
                },
                {
                    "question_number": 8,
                    "question": "What type of hybridization exists in benzene?",
                    "options": {
                        "A": "sp³",
                        "B": "sp²",
                        "C": "sp",
                        "D": "None of them"
                    },
                    "correct_answer": "B",
                    "explanation": "sp² hybridization means one s orbital and two p orbitals combine together. In benzene, each carbon is sp² hybridized, forming sigma bonds in the ring and pi bonds."
                },
                {
                    "question_number": 9,
                    "question": "What is the Ppm of 0.001M HCl?",
                    "options": {
                        "A": "3650ppm",
                        "B": "0.36ppm",
                        "C": "36.5ppm",
                        "D": "365ppm"
                    },
                    "correct_answer": "C",
                    "explanation": "ppm = S × M × 1000 = 0.001 × 36.5 × 1000 = 36.5 ppm [Molecular mass of HCl, M = 1 + 35.5 = 36.5]."
                },
                {
                    "question_number": 10,
                    "question": "CH₃-CH(OH)---CH(CH₃)---CHO IUPAC name of this compound?",
                    "options": {
                        "A": "3-hydroxy -2-methyl butanol",
                        "B": "3-hydroxy -2-methyl butanal",
                        "C": "3-hydroxy -2-methyl propanal",
                        "D": "3-hydroxy -3-methyl pentanal"
                    },
                    "correct_answer": "B",
                    "explanation": "3-hydroxy-2-methyl butanal (CHO is C1, CH(CH3) is C2, CH(OH) is C3, CH3 is C4)."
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
                    "topic": "A busy bus station filled with people moving back home with their baggage."
                },
                {
                    "question_number": 2,
                    "type": "narrative_description",
                    "instructions": "Write a brief narration in Bangla or English about the topic below to describe in your own words.",
                    "topic": "Traffic congestion and population."
                }
            ]
        }
    }
}

output_path = r"D:\Prep404\extracted_bracu_data\tests\model_test_30.json"
os.makedirs(os.path.dirname(output_path), exist_ok=True)
with open(output_path, "w", encoding="utf-8") as f:
    json.dump(model_test_30, f, indent=2, ensure_ascii=False)

print(f"Updated Model Test 30 to {output_path}")
