import json
import os

model_test_07 = {
    "model_test_number": 7,
    "title": "BRAC University Admission Model Test 07",
    "source_pages": [
        "page_051.jpg",
        "page_052.jpg",
        "page_053.jpg",
        "page_054.jpg",
        "page_055.jpg",
        "page_056.jpg",
        "page_057.jpg",
        "page_058.jpg"
    ],
    "sections": {
        "section_a": {
            "section_title": "Section A: English Language",
            "cloze_test": {
                "instructions": "Read the following text and fill in the blanks with the most suitable answer from the box below:",
                "passage": "Climate change (1) _______ one of the most critical global challenges in our time, driven by a complex interplay of factors, including carbon emissions, volcanic eruptions, and solar radiation. However, it's the impact of human activities, particularly fossil fuel combustion, deforestation, and vehicular pollution, that has significantly (2) _______ this phenomenon. These activities have resulted in more frequent and severe extreme weather events, posing a grave threat to the planet's biodiversity.\n\nForests, which play a vital role in carbon (3) _______, are facing the risk of mass extinctions. The polar regions, crucial for regulating Earth's climate, are particularly vulnerable, with many species at the brink of (4) _______. Erratic rainfall patterns have led to (5) _______ events like floods and droughts, disrupting water systems and impacting communities.\n\nVarious species, from polar bears struggling (6) _______ food due to melting ice caps to tigers facing habitat loss, are in jeopardy due to changing climates.\n\nTo address this monumental challenge, immediate and concerted efforts are (7) _______. It involves reducing carbon emissions through transitioning to cleaner energy sources, (8) _______ sustainable practices in agriculture and land use, and adhering to international agreements such as the Paris Agreement.\n\nIndividuals, communities, governments, and businesses all have roles in combating climate change. Raising (9) _______, adopting greener technologies, and advocating for responsible policies are crucial steps towards mitigating the impact of climate change. The (10) _______ of Earth's climate is not just an environmental imperative but a collective responsibility that requires global cooperation to ensure a sustainable and habitable future for generations to come.",
                "questions": [
                    {
                        "question_number": 1,
                        "options": {"A": "represents", "B": "representing", "C": "distorts", "D": "interpreting"},
                        "correct_answer": "A",
                        "explanation": "\"Represents\" means to be a symbol or embodiment"
                    },
                    {
                        "question_number": 2,
                        "options": {"A": "gradual", "B": "accelerated", "C": "moderated", "D": "delayed"},
                        "correct_answer": "B",
                        "explanation": "Here, \"accelerated\" indicates how human activities have made the effect come faster than the natural pace"
                    },
                    {
                        "question_number": 3,
                        "options": {"A": "emission", "B": "absorption", "C": "repulsion", "D": "refraction"},
                        "correct_answer": "B",
                        "explanation": "\"Absorption\" indicates how plants take in/soak up carbon"
                    },
                    {
                        "question_number": 4,
                        "options": {"A": "extinction", "B": "survival", "C": "thriving", "D": "continual"},
                        "correct_answer": "A",
                        "explanation": "\"Extinction\" means the species/family of animals/plants which might no longer exist"
                    },
                    {
                        "question_number": 5,
                        "options": {"A": "auspicious", "B": "catastrophic", "C": "fortified", "D": "triumphant"},
                        "correct_answer": "B",
                        "explanation": "\"Catastrophic\" means causing great and unusual damage or suffering"
                    },
                    {
                        "question_number": 6,
                        "options": {"A": "to find", "B": "been found", "C": "finding", "D": "fond"},
                        "correct_answer": "A",
                        "explanation": "Struggling \"to find\" means cannot discover or obtain"
                    },
                    {
                        "question_number": 7,
                        "options": {"A": "necessary", "B": "arbitrary", "C": "petty", "D": "unimportant"},
                        "correct_answer": "A",
                        "explanation": "\"Necessary\" indicates an immediate need for efforts"
                    },
                    {
                        "question_number": 8,
                        "options": {"A": "obstructing", "B": "inhibiting", "C": "promoting", "D": "inhibited"},
                        "correct_answer": "C",
                        "explanation": "\"Promoting\" means actively encouraging"
                    },
                    {
                        "question_number": 9,
                        "options": {"A": "awareness", "B": "ignorance", "C": "inattentiveness", "D": "blindness"},
                        "correct_answer": "A",
                        "explanation": "\"Awareness\" means knowledge about the ongoing situation"
                    },
                    {
                        "question_number": 10,
                        "options": {"A": "divergence", "B": "adaption", "C": "preservation", "D": "innovation"},
                        "correct_answer": "C",
                        "explanation": "\"Preservation\" means maintenance in its original or existing state"
                    }
                ]
            },
            "grammar_and_vocabulary": {
                "instructions": "Read the questions carefully and answer them. Each question contains 1 mark.",
                "questions": [
                    {
                        "question_number": 11,
                        "question": "Which of the following punctuation forms is correct?",
                        "options": {
                            "A": "The coach emphasized three key principles: discipline, teamwork, and perseverance the players were expected to embody these values on and off the field.",
                            "B": "The coach emphasized three key principles discipline, teamwork, and perseverance; the players were expected to embody these values on and off the field.",
                            "C": "The coach emphasized three key principles: discipline, teamwork, and perseverance; the players were expected to embody these values on and off the field.",
                            "D": "The coach emphasized three key principles: discipline teamwork, and perseverance; the players were expected to embody these values on and off the field."
                        },
                        "correct_answer": "C",
                        "explanation": "(:) for category points (,) for separation (;) for joining 2 separate but related clauses"
                    },
                    {
                        "question_number": 12,
                        "question": "The sailor could _______ a raft floating aimlessly in the vast blue _______.",
                        "options": {
                            "A": "Sea, see",
                            "B": "See, sea",
                            "C": "See, see",
                            "D": "Sea, sea"
                        },
                        "correct_answer": "B",
                        "explanation": "Sea - a vast body of water; See - the act of watching."
                    },
                    {
                        "question_number": 13,
                        "question": "Which of the following statements is correct?",
                        "options": {
                            "A": "He drives much more carefully than he used to",
                            "B": "A new cabinet has been sworn by in Dhaka",
                            "C": "Language consists of the words",
                            "D": "If you couldn't mind, I'd rather be gone"
                        },
                        "correct_answer": "A",
                        "explanation": "Correct use of tense, verb, orientation and contextual meaning. Correct forms of other incorrect options: (B) A new cabinet has been sworn in in Dhaka; the second \"in\" is the grammatical preposition of the sentence. (C) Language consists of words (D) If you don't mind, I would rather be gone."
                    },
                    {
                        "question_number": 14,
                        "question": "I saw him buying _______ ice cream from _______ store.",
                        "options": {
                            "A": "An, the",
                            "B": "The, an",
                            "C": "An, an",
                            "D": "A, the"
                        },
                        "correct_answer": "A",
                        "explanation": "\"An\" is used before a word beginning with a vowel (a, e, i, o, u) sound; \"The\" is used to indicate a specific store."
                    },
                    {
                        "question_number": 15,
                        "question": "There were so _______ people at the concert _______ I had to leave early due to suffocation.",
                        "options": {
                            "A": "Many, that",
                            "B": "Few, that",
                            "C": "Some, so",
                            "D": "Lot of, because"
                        },
                        "correct_answer": "A",
                        "explanation": "\"People\" is a plural count noun thus we use \"many\". \"That\" is a conjunction."
                    }
                ]
            },
            "reading_comprehension": {
                "passage": "She was one of those pretty, charming women who are born, as if by an error of Fate, into a petty official's family. She had no dowry, no hopes, nor the slightest chance of being loved and married by a rich man—so she slipped into marriage with a minor civil servant.\n\nUnable to afford jewels, she dressed simply: But she was wretched, for women have neither caste nor breeding—in them beauty, grace, and charm replace pride of birth. Innate refinement, instinctive elegance, and wit give them their place on the only scale that counts, and these make humble girls the peers of the grandest ladies.\n\nShe suffered, feeling that every luxury should rightly have been hers. The poverty of her rooms—the shabby walls, the worn furniture, the ugly upholstery caused her pain. All these things that another woman of her class would not even have noticed, made her angry. The very sight of the little Breton girl who cleaned for her awoke rueful thoughts and the wildest dreams in her mind. She dreamt of rooms with Oriental hangings, lighted by tall, bronze torches, and with two huge footmen in knee breeches made drowsy by the heat from the stove, asleep in the wide armchairs. She dreamt of great drawing rooms upholstered in old silks, with fragile little tables holding priceless knickknacks, and of enchanting little sitting rooms designed for tea-time chats with famous, sought-after men whose attentions all women longed for.\n\nShe sat down to dinner at her round table with its three-day-old cloth, and watched her husband lift the lid of the soup tureen and delightedly exclaim: 'Ah, a good homemade beef stew! There's nothing better!' She visualised elegant dinners with gleaming silver and gorgeous china. She yearned for wall hangings populated with knights and ladies and exotic birds in a fairy forest. She dreamt of eating the pink flesh of trout or the wings of grouse. She had no proper wardrobe, no jewels, nothing. And those were the only things that she loved—she felt she was made for them. She would have loved to charm, to be envied, to be admired and sought after.",
                "questions": [
                    {
                        "question_number": 16,
                        "question": "In the second paragraph, what does 'Wretched' mean?",
                        "options": {
                            "A": "Great",
                            "B": "Superior",
                            "C": "Poor",
                            "D": "Marvellous"
                        },
                        "correct_answer": "C",
                        "explanation": "\"Wretched\" means \"poor\" in the sense that she had nothing that a woman was typically expected to have."
                    },
                    {
                        "question_number": 17,
                        "question": "Which best expresses the main idea of the second paragraph?",
                        "options": {
                            "A": "Because of peer pressure, she wanted to seem attractive despite her poverty",
                            "B": "She was rich enough but couldn't show because of peer pressure",
                            "C": "She was very beautiful and rich at the same time",
                            "D": "She was not rich nor beautiful but she was very humble"
                        },
                        "correct_answer": "A",
                        "explanation": "Expresses the reality of her situation, which was different from what she tried to portray outside"
                    },
                    {
                        "question_number": 18,
                        "question": "Which of the following statements is false?",
                        "options": {
                            "A": "She had no dowry on her wedding",
                            "B": "She was born in a poor family",
                            "C": "She had no proper furniture & no jewels of her own",
                            "D": "None of the above"
                        },
                        "correct_answer": "D",
                        "explanation": "Because all other facts in options A, B & C are mentioned in the passage as true"
                    },
                    {
                        "question_number": 19,
                        "question": "What parts of speech is 'Shabby' in the third paragraph?",
                        "options": {
                            "A": "Noun",
                            "B": "Verb",
                            "C": "Adverb",
                            "D": "Adjective"
                        },
                        "correct_answer": "D",
                        "explanation": "'Shabby' is an adjective which describes the noun 'walls'"
                    },
                    {
                        "question_number": 20,
                        "question": "According to the author, the woman -",
                        "options": {
                            "A": "Married for love without considering how her social standing would be affected",
                            "B": "Married on the rebound after being rejected by a wealthy person",
                            "C": "Never wanted to get married",
                            "D": "Married but felt humiliated by her husband's inferior position"
                        },
                        "correct_answer": "D",
                        "explanation": "Mentioned in the last line of the 1st paragraph."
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
                    "prompt": "What role do parents play in shaping children's attitudes towards money and financial responsibility? Discuss, providing reasoning and examples."
                },
                {
                    "topic_number": 2,
                    "prompt": "Online shopping has transformed the retail industry, offering convenience and accessibility. However, it has also led to the decline of physical stores. Do you think this shift is beneficial overall? Discuss your perspective, providing logical arguments and examples."
                }
            ]
        },
        "section_c": {
            "section_title": "Section C: Mathematics",
            "questions": [
                {
                    "question_number": 1,
                    "question": "If ΔABC : ΔBCD = 10 : 13, then AD : AB = ?",
                    "diagram_description": "Triangle ACD with line segment CB dividing it into triangles ABC and BCD on base AD.",
                    "options": {
                        "A": "10 : 13",
                        "B": "23 : 10",
                        "C": "10 : 23",
                        "D": "none"
                    },
                    "correct_answer": "B",
                    "explanation": "ΔABC : ΔBCD = (1/2 · AB · h) : (1/2 · BD · h) = AB : BD = 10 : 13 => BD/AB = 13/10 => (BD + AB)/AB = (13 + 10)/10 => AD : AB = 23 : 10."
                },
                {
                    "question_number": 2,
                    "question": "What is the equation of the line which passes through (10, 0) and is perpendicular to 2x - 3y + 12 = 0 ?",
                    "options": {
                        "A": "3x + 2y - 20 = 0",
                        "B": "2x + 3y - 30 = 0",
                        "C": "3x + 2y - 30 = 0",
                        "D": "none"
                    },
                    "correct_answer": "C",
                    "explanation": "Equation of the perpendicular line: 3x + 2y + k = 0. It passes through (10, 0). So, 3 × 10 + 2 × 0 + k = 0 => 30 + k = 0 => k = -30. Equation: 3x + 2y - 30 = 0."
                },
                {
                    "question_number": 3,
                    "question": "When the length of shadow [ছায়া] of a vertical [উলম্ব] pole is equal to √3 of its height, then find the angle of sun's altitude from horizon. [ভূমির সাপেক্ষে সূর্যের অবস্থান].",
                    "options": {
                        "A": "60°",
                        "B": "90°",
                        "C": "30°",
                        "D": "45°"
                    },
                    "correct_answer": "C",
                    "explanation": "tan α = Opposite side / adjacent side = Height of the pole / Length of the shadow = 1/√3 => α = 30°"
                },
                {
                    "question_number": 4,
                    "question": "The value of sin135°tan180° - cos180°cot135° is -",
                    "options": {
                        "A": "1/2",
                        "B": "1",
                        "C": "√2",
                        "D": "-1"
                    },
                    "correct_answer": "D",
                    "explanation": "sin135° × tan180° - cos180° × cot135° = (1/√2) × 0 - (-1) × (1/(-1)) = 0 - 1 = -1"
                },
                {
                    "question_number": 5,
                    "question": "If K = 1 + 3/1! + 3^2/2! + 3^3/3! + ....... then K is a/an -",
                    "options": {
                        "A": "rational number",
                        "B": "irrational number",
                        "C": "natural number",
                        "D": "prime number"
                    },
                    "correct_answer": "B",
                    "explanation": "e^x = 1 + x/1! + x^2/2! + x^3/3! + ... Here x = 3, so K = e^3. The exponential series provides an irrational value for all values of x except zero (0)."
                },
                {
                    "question_number": 6,
                    "question": "P = {5, 6, 7} is a set, which is not the subset of P?",
                    "options": {
                        "A": "{5, 6, 7}",
                        "B": "{4, 5, 6, 7}",
                        "C": "{5}",
                        "D": "{6, 7}"
                    },
                    "correct_answer": "B",
                    "explanation": "{4, 5, 6, 7} is not the subset of {5, 6, 7} because it contains element 4 which is not in P."
                },
                {
                    "question_number": 7,
                    "question": "Perimeter of a quadrilateral is 200cm. How long is the fourth side of the quadrilateral if three sides are 56cm, 62cm and 45cm?",
                    "options": {
                        "A": "37",
                        "B": "73",
                        "C": "63",
                        "D": "45"
                    },
                    "correct_answer": "A",
                    "explanation": "Perimeter = 200 cm. So, fourth side is = 200 - (56 + 62 + 45) = 200 - 163 = 37 cm."
                },
                {
                    "question_number": 8,
                    "question": "If p^2 + q^2 + r^2 = 2(p - q - r) - 3, then the value of 6p - 4q - 5r is?",
                    "options": {
                        "A": "15",
                        "B": "16",
                        "C": "17",
                        "D": "18"
                    },
                    "correct_answer": "A",
                    "explanation": "p^2 + q^2 + r^2 = 2p - 2q - 2r - 3 => (p^2 - 2p + 1) + (q^2 + 2q + 1) + (r^2 + 2r + 1) = 0 => (p - 1)^2 + (q + 1)^2 + (r + 1)^2 = 0. Since the sum of squares is zero, p = 1, q = -1, r = -1. Therefore, 6p - 4q - 5r = 6(1) - 4(-1) - 5(-1) = 6 + 4 + 5 = 15."
                },
                {
                    "question_number": 9,
                    "question": "What's the value of log_12(⁴√12 · ³√12)?",
                    "options": {
                        "A": "1/6",
                        "B": "7/12",
                        "C": "6/5",
                        "D": "6/7"
                    },
                    "correct_answer": "B",
                    "explanation": "log_12(⁴√12 · ³√12) = log_12(12^(1/4) · 12^(1/3)) = log_12(12^(1/4 + 1/3)) = log_12(12^(7/12)) = 7/12."
                },
                {
                    "question_number": 10,
                    "question": "The domain of the function f(x) = 1/(x^2 - 4) is -",
                    "options": {
                        "A": "[-2, 2]",
                        "B": "R - (2, -4)",
                        "C": "R - {2, -2}",
                        "D": "R - {4, -2}"
                    },
                    "correct_answer": "C",
                    "explanation": "x^2 - 4 ≠ 0 => x^2 ≠ 4 => x ≠ ±2. Domain = R - {2, -2}."
                },
                {
                    "question_number": 11,
                    "question": "If the diagonal of the square is 4√2, then what's the area of the shaded region?",
                    "diagram_description": "Square with inscribed shaded circle.",
                    "options": {
                        "A": "6π",
                        "B": "4π",
                        "C": "8π",
                        "D": "3π"
                    },
                    "correct_answer": "B",
                    "explanation": "Side of the square = (diagonal)/√2 = 4√2 / √2 = 4 = Diameter of the circle. Radius of circle = 4/2 = 2. Area of shaded circle = πr^2 = π(2)^2 = 4π."
                },
                {
                    "question_number": 12,
                    "question": "If x + 1/x = 6 then x^3 + 1/x^3 = ?",
                    "options": {
                        "A": "198",
                        "B": "247",
                        "C": "200",
                        "D": "188"
                    },
                    "correct_answer": "A",
                    "explanation": "x^3 + 1/x^3 = (x + 1/x)^3 - 3 · x · (1/x) · (x + 1/x) = 6^3 - 3(6) = 216 - 18 = 198."
                },
                {
                    "question_number": 13,
                    "question": "Suppose 2x^3 - 6x^2 + 4x - 6 = 0 is a cubic equation [ত্রিঘাত সমীকরণ]. Find the value of αβ + βγ + γα.",
                    "options": {
                        "A": "1",
                        "B": "6",
                        "C": "2",
                        "D": "4"
                    },
                    "correct_answer": "C",
                    "explanation": "For ax^3 + bx^2 + cx + d = 0, sum of products of roots taken two at a time is αβ + βγ + γα = c/a = 4/2 = 2."
                },
                {
                    "question_number": 14,
                    "question": "Find the value of x: 16^(2x+4) + 1 = 2 · 16^(x+2)",
                    "options": {
                        "A": "2",
                        "B": "4",
                        "C": "-2",
                        "D": "-4"
                    },
                    "correct_answer": "C",
                    "explanation": "16^(2x+4) + 1 = 2 · 16^(x+2) => (16^(x+2))^2 - 2(16^(x+2)) + 1 = 0 => (16^(x+2) - 1)^2 = 0 => 16^(x+2) = 1 = 16^0 => x + 2 = 0 => x = -2."
                },
                {
                    "question_number": 15,
                    "question": "Suppose a > b and c < 0. Find the correct answer.",
                    "options": {
                        "A": "a/c > b/c",
                        "B": "a/c < b/c",
                        "C": "a/c = b/c",
                        "D": "a = b"
                    },
                    "correct_answer": "B",
                    "explanation": "Dividing both sides of an inequality by a negative number reverses the direction of the inequality. Since a > b and c < 0, a/c < b/c."
                }
            ]
        },
        "section_d": {
            "section_title": "Section D: Higher Mathematics & Physics",
            "questions": [
                {
                    "question_number": 1,
                    "subject": "Higher Mathematics",
                    "question": "Evaluate ∫ sin(x + 9) dx",
                    "options": {
                        "A": "-cos x + C",
                        "B": "-cos(x + 9) + C",
                        "C": "-sin(x + 9) + C",
                        "D": "cos + C"
                    },
                    "correct_answer": "B",
                    "explanation": "∫ sin(x + 9) dx = -cos(x + 9) / (d/dx(x + 9)) + C = -cos(x + 9) + C."
                },
                {
                    "question_number": 2,
                    "subject": "Higher Mathematics",
                    "question": "What is the value of d/dx sin√x ?",
                    "options": {
                        "A": "sin√x / (2√x)",
                        "B": "sin√x / √x",
                        "C": "cos√x / (2√x)",
                        "D": "cos√x / √x"
                    },
                    "correct_answer": "C",
                    "explanation": "d/dx [sin√x] = cos√x · d/dx(√x) = cos√x · 1/(2√x) = cos√x / (2√x)."
                },
                {
                    "question_number": 3,
                    "subject": "Higher Mathematics",
                    "question": "What is the value of lim_{x->0} (tan^-1 x)/x ?",
                    "options": {
                        "A": "0",
                        "B": "1/0",
                        "C": "1",
                        "D": "-1"
                    },
                    "correct_answer": "C",
                    "explanation": "Standard limit: lim_{x->0} (tan^-1 x)/x = 1 (or via L'Hopital: lim 1/(1+x^2)/1 = 1)."
                },
                {
                    "question_number": 4,
                    "subject": "Higher Mathematics",
                    "question": "∫_1^3 (1/x) dx = ?",
                    "options": {
                        "A": "ln 3",
                        "B": "ln 5",
                        "C": "0",
                        "D": "6"
                    },
                    "correct_answer": "A",
                    "explanation": "∫_1^3 (1/x) dx = [ln x]_1^3 = ln 3 - ln 1 = ln 3 - 0 = ln 3."
                },
                {
                    "question_number": 5,
                    "subject": "Higher Mathematics",
                    "question": "lim_{x->∞} (2x^2 + x - 3) / (3x^2 - 4x + 1) = ?",
                    "options": {
                        "A": "3/2",
                        "B": "2/3",
                        "C": "1/3",
                        "D": "1"
                    },
                    "correct_answer": "B",
                    "explanation": "Divide numerator and denominator by highest power x^2: lim_{x->∞} (2 + 1/x - 3/x^2) / (3 - 4/x + 1/x^2) = (2 + 0 - 0)/(3 - 0 + 0) = 2/3."
                },
                {
                    "question_number": 6,
                    "subject": "Physics",
                    "question": "Vector P is the resultant of two vectors X and Y. If the magnitudes of X and Y are 12 and 5 respectively, what is the range for the magnitude of P?",
                    "options": {
                        "A": "5 < P < 12",
                        "B": "7 < P < 17",
                        "C": "6 < P < 17",
                        "D": "7 ≤ P ≤ 17"
                    },
                    "correct_answer": "D",
                    "explanation": "The magnitude of resultant P satisfies |X - Y| ≤ P ≤ X + Y => |12 - 5| ≤ P ≤ 12 + 5 => 7 ≤ P ≤ 17."
                },
                {
                    "question_number": 7,
                    "subject": "Physics",
                    "question": "For which particle the electromagnetic force becomes active?",
                    "options": {
                        "A": "neutron",
                        "B": "boson",
                        "C": "proton",
                        "D": "gluon"
                    },
                    "correct_answer": "C",
                    "explanation": "Electromagnetic force acts on charged particles; among the choices, the proton has a positive charge, whereas neutrons are neutral."
                },
                {
                    "question_number": 8,
                    "subject": "Physics",
                    "question": "A ball is thrown vertically upwards [উলম্বভাবে উপরের দিকে] with an initial velocity [আদিবেগ] of 30 m/s. What is the maximum height [সর্বোচ্চ কত উচ্চতায়] reached by the ball? (Assume g = 10 ms^-2)",
                    "options": {
                        "A": "45 m",
                        "B": "300 m",
                        "C": "450 m",
                        "D": "900 m"
                    },
                    "correct_answer": "A",
                    "explanation": "At maximum height, v = 0. Using v^2 = u^2 - 2gh => 0 = 30^2 - 2(10)h => 20h = 900 => h = 45 m."
                },
                {
                    "question_number": 9,
                    "subject": "Physics",
                    "question": "A weight lifter lifts a 100 kg barbell a distance of 2 meters in 3 seconds. What is the power output of the weight lifter? (g = 10 ms^-2)",
                    "options": {
                        "A": "666.67 W",
                        "B": "200 W",
                        "C": "6666.67 W",
                        "D": "20 W"
                    },
                    "correct_answer": "A",
                    "explanation": "Power P = Work / time = mgh / t = (100 kg × 10 ms^-2 × 2 m) / 3 s = 2000 / 3 = 666.67 W."
                },
                {
                    "question_number": 10,
                    "subject": "Physics",
                    "question": "What is the resistance [রোধ] of an electric bulb which has a potential difference [বিভব পার্থক্য] of 10V and current flow 5A ?",
                    "options": {
                        "A": "1Ω",
                        "B": "2Ω",
                        "C": "3Ω",
                        "D": "4Ω"
                    },
                    "correct_answer": "B",
                    "explanation": "From Ohm's Law, V = IR => R = V / I = 10V / 5A = 2Ω."
                }
            ]
        },
        "section_e": {
            "section_title": "Section E: Biology & Chemistry",
            "questions": [
                {
                    "question_number": 1,
                    "subject": "Biology",
                    "question": "What is the other name for the Fluid-mosaic model?",
                    "options": {
                        "A": "Unit membrane model",
                        "B": "Iceberg model",
                        "C": "Sandwich model",
                        "D": "Proton-pump model"
                    },
                    "correct_answer": "B",
                    "explanation": "The Fluid-mosaic model proposed by Singer and Nicolson is also called the Iceberg model (proteins floating in sea of lipids)."
                },
                {
                    "question_number": 2,
                    "subject": "Biology",
                    "question": "What type of placentation does paddy have?",
                    "options": {
                        "A": "Axile",
                        "B": "Basal",
                        "C": "Free central",
                        "D": "Marginal"
                    },
                    "correct_answer": "B",
                    "explanation": "Poaceae family members like paddy (rice) exhibit basal placentation."
                },
                {
                    "question_number": 3,
                    "subject": "Biology",
                    "question": "What is the phenotype of incomplete dominance?",
                    "options": {
                        "A": "3:1",
                        "B": "1:9:1",
                        "C": "1:2:1",
                        "D": "9:7"
                    },
                    "correct_answer": "C",
                    "explanation": "In incomplete dominance, the monohybrid phenotypic ratio is 1:2:1 (e.g. 1 Red : 2 Pink : 1 White in Mirabilis jalapa)."
                },
                {
                    "question_number": 4,
                    "subject": "Biology",
                    "question": "What kind of fish scales Rui fish have?",
                    "options": {
                        "A": "Placoid",
                        "B": "Cinoid",
                        "C": "Tinoid",
                        "D": "Cycloid"
                    },
                    "correct_answer": "D",
                    "explanation": "Rui fish (Labeo rohita) have cycloid scales."
                },
                {
                    "question_number": 5,
                    "subject": "Biology",
                    "question": "The largest part of human liver is-",
                    "options": {
                        "A": "Left side",
                        "B": "Right side",
                        "C": "Cordet",
                        "D": "Quadrate"
                    },
                    "correct_answer": "B",
                    "explanation": "The right lobe (right side) is the largest part of the human liver, about six times larger than the left lobe."
                },
                {
                    "question_number": 6,
                    "subject": "Chemistry",
                    "question": "Insoluble in water-",
                    "options": {
                        "A": "C4H10O",
                        "B": "SiO2",
                        "C": "NaCl",
                        "D": "C12H22O11"
                    },
                    "correct_answer": "B",
                    "explanation": "In silicon dioxide (SiO2), silicon and oxygen form a giant 3D network covalent bond [সমযোজী বন্ধন] which cannot be broken by water, making it insoluble."
                },
                {
                    "question_number": 7,
                    "subject": "Chemistry",
                    "question": "In the reaction: Fe + O2 -> Fe2O3. How many moles of iron (Fe) are needed to react with 3 moles of oxygen (O2)?",
                    "options": {
                        "A": "2",
                        "B": "4",
                        "C": "6",
                        "D": "8"
                    },
                    "correct_answer": "B",
                    "explanation": "The balanced chemical equation is 4Fe + 3O2 -> 2Fe2O3. Therefore, exactly 4 moles of Fe are needed to react with 3 moles of O2."
                },
                {
                    "question_number": 8,
                    "subject": "Chemistry",
                    "question": "Which of the following acts as both an oxidizing agent and a reductant agent?",
                    "options": {
                        "A": "Ammonia",
                        "B": "Hydrogen peroxide",
                        "C": "Nitrous acid",
                        "D": "Nitric Acid"
                    },
                    "correct_answer": "B",
                    "explanation": "Hydrogen peroxide (H2O2) has oxygen in -1 oxidation state, allowing it to act as both an oxidizing agent [জারক] and a reducing agent [বিজারক] depending on the reaction partner."
                },
                {
                    "question_number": 9,
                    "subject": "Chemistry",
                    "question": "What is the molecular weight of Sodium stearate (C17H35COONa)?",
                    "options": {
                        "A": "278",
                        "B": "257",
                        "C": "698",
                        "D": "306"
                    },
                    "correct_answer": "D",
                    "explanation": "Molar mass of C17H35COONa = (12 × 17) + (1 × 35) + 12 + (16 × 2) + 23 = 204 + 35 + 12 + 32 + 23 = 306 g/mol."
                },
                {
                    "question_number": 10,
                    "subject": "Chemistry",
                    "question": "Electronic configuration of \"Kr\"?",
                    "options": {
                        "A": "[Ar] 3d^10 4s^2 4p^6",
                        "B": "[Ar] 3d^10 4s^2",
                        "C": "[Ar] 3d^10 4s^2 4p^4",
                        "D": "[Ar] 3d^10 4s^1"
                    },
                    "correct_answer": "A",
                    "explanation": "Krypton (atomic number 36) has electronic configuration 1s^2 2s^2 2p^6 3s^2 3p^6 3d^10 4s^2 4p^6 = [Ar] 3d^10 4s^2 4p^6."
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
                    "topic": "Teacher teaching in a class."
                },
                {
                    "question_number": 2,
                    "type": "narrative_description",
                    "instructions": "Write a brief narration in Bangla or English about the topic below to describe in your own words.",
                    "topic": "The view outside through the window."
                }
            ]
        }
    }
}

os.makedirs(r"D:\Prep404\extracted_bracu_data\tests", exist_ok=True)
with open(r"D:\Prep404\extracted_bracu_data\tests\model_test_07.json", "w", encoding="utf-8") as f:
    json.dump(model_test_07, f, indent=2, ensure_ascii=False)
print("Saved Model Test 07 successfully!")
