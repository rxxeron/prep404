import json
import os

model_test_09 = {
    "model_test_number": 9,
    "title": "BRAC University Admission Model Test 09",
    "source_pages": [
        "page_066.jpg",
        "page_067.jpg",
        "page_068.jpg",
        "page_069.jpg",
        "page_070.jpg",
        "page_071.jpg",
        "page_072.jpg",
        "page_073.jpg"
    ],
    "sections": {
        "section_a": {
            "section_title": "Section A: English Language",
            "cloze_test": {
                "instructions": "Read the following text and fill in the blanks with the most suitable answer from the box below:",
                "passage": "Every citizen has the right to live their life according to their wish without any (1) _______. It can be achieved when all individuals are considered equal irrespective of caste, religion, language, colour, profession, status and sex. The most (2) _______ discrimination that we observe is gender inequality.\n\nGender equality refers to equal rights, responsibilities and opportunities for both women and men. It implies the interests, needs and priorities of both women and men (3) _______, recognizing the diversity of different groups of women and men. Worldwide, women's (4) _______ rights continue to be violated, and they face discrimination in (5) _______ to education, work, social protection, inheritance, economic assets, productive resources, and participation in decision-making and society. Women spend two to ten times more time on (6) _______ work than men, which is one of the main obstacles to economic and political empowerment.\n\n(7) _______ differences and disparities between men and women have negative implications for society as a whole. Women represent half the resources and half the potential in any society. Many gender disparities emerge in early childhood and intensify in adolescence. Girls are deprived of access to health care or proper nutrition, leading to a higher (8) _______ rate. As they move into the age of adolescence, gender disparities (9) _______. Child marriage affects girls far more than boys. Globally, nearly 15 million girls under age 18 are married every year. It's difficult for them to access education. Girls still face barriers to entry into primary and secondary school. The (10) _______ of education provides limited access to skills and jobs in good organisations and at reputed posts.",
                "questions": [
                    {
                        "question_number": 1,
                        "options": {"A": "equality", "B": "discrimination", "C": "justice", "D": "equity"},
                        "correct_answer": "B",
                        "explanation": "\"Discrimination\" means unfair or unequal treatment"
                    },
                    {
                        "question_number": 2,
                        "options": {"A": "prominent", "B": "obscure", "C": "inconspicuous", "D": "minor"},
                        "correct_answer": "A",
                        "explanation": "\"Prominent\" means most obviously seen/easily noticeable"
                    },
                    {
                        "question_number": 3,
                        "options": {"A": "is rejected", "B": "disregarded", "C": "is regarded", "D": "are considered"},
                        "correct_answer": "D",
                        "explanation": "\"Are considered\" means they are taken into account"
                    },
                    {
                        "question_number": 4,
                        "options": {"A": "extraneous", "B": "elaborate", "C": "fundamental", "D": "superficial"},
                        "correct_answer": "C",
                        "explanation": "\"Fundamental\" means basic"
                    },
                    {
                        "question_number": 5,
                        "options": {"A": "restriction", "B": "access", "C": "constraint", "D": "excess"},
                        "correct_answer": "B",
                        "explanation": "\"Access\" means the opportunity to obtain"
                    },
                    {
                        "question_number": 6,
                        "options": {"A": "settled", "B": "reimbursed", "C": "compensated", "D": "unpaid"},
                        "correct_answer": "D",
                        "explanation": "\"Unpaid work\" here indicates undervalued in work"
                    },
                    {
                        "question_number": 7,
                        "options": {"A": "Persistent", "B": "Fleeting", "C": "Transient", "D": "Sporadic"},
                        "correct_answer": "A",
                        "explanation": "\"Persistent\" means continuously repeated"
                    },
                    {
                        "question_number": 8,
                        "options": {"A": "perpetuity", "B": "mortality", "C": "infinity", "D": "timeliness"},
                        "correct_answer": "B",
                        "explanation": "\"Mortality rate\" means death rate"
                    },
                    {
                        "question_number": 9,
                        "options": {"A": "tighten", "B": "constrict", "C": "widen", "D": "construct"},
                        "correct_answer": "C",
                        "explanation": "\"Widen\" here indicates that the disparities expand & increase"
                    },
                    {
                        "question_number": 10,
                        "options": {"A": "abundance", "B": "profusion", "C": "plenitude", "D": "lack"},
                        "correct_answer": "D",
                        "explanation": "\"Lack of education\" means the absence of education"
                    }
                ]
            },
            "grammar_and_vocabulary": {
                "instructions": "Read the questions carefully and answer them. Each question contains 1 mark.",
                "questions": [
                    {
                        "question_number": 11,
                        "question": "Ihfaz brought _______ cat to _______ workplace, where it was prohibited.",
                        "options": {
                            "A": "A, the",
                            "B": "The, an",
                            "C": "An, the",
                            "D": "The, the"
                        },
                        "correct_answer": "A",
                        "explanation": "\"A\" is used to indicate something non-specific; \"The\" is used to indicate a specific event, object, or place."
                    },
                    {
                        "question_number": 12,
                        "question": "They complained _______ the noise _______ the wedding party.",
                        "options": {
                            "A": "By, in",
                            "B": "For, since",
                            "C": "To, from",
                            "D": "About, from"
                        },
                        "correct_answer": "D",
                        "explanation": "Complained about - express dissatisfaction; \"From\" - used to indicate a specific place as a point of reference."
                    },
                    {
                        "question_number": 13,
                        "question": "By the time the police arrived at the crime scene, the perpetrator _______ leaving behind only a few scattered clues that _______ to their identity.",
                        "options": {
                            "A": "Have fled, points",
                            "B": "Fled, pointed",
                            "C": "Will flee, will point",
                            "D": "Had fled, pointed"
                        },
                        "correct_answer": "D",
                        "explanation": "By the time + Past form of verb + ... + past perfect form of verb (had fled), followed by past simple (pointed)."
                    },
                    {
                        "question_number": 14,
                        "question": "The boat was _______ to sink if it tried to approach the _______.",
                        "options": {
                            "A": "Shore, sure",
                            "B": "Sure, shore",
                            "C": "Shore, shore",
                            "D": "Sure, sure"
                        },
                        "correct_answer": "B",
                        "explanation": "Sure - to be convinced; Shore - land along the edge of a large body of water."
                    },
                    {
                        "question_number": 15,
                        "question": "Which of the following statements is correct?",
                        "options": {
                            "A": "Faraz tried finding his lost mobile",
                            "B": "The house is mine, but the car is her's",
                            "C": "The boy told to me he was scared",
                            "D": "He succeeded at winning the prize"
                        },
                        "correct_answer": "A",
                        "explanation": "The sentence is in the correct simple past tense. Correct answer for the incorrect options: (B) The house is mine, but the car is hers, (C) The boy told me that he was scared, (D) He succeeded in winning the prize."
                    }
                ]
            },
            "reading_comprehension": {
                "passage": "The worst and longest economic crisis in the modern industrial world, the Great Depression in the United States had devastating consequences for American society. At its lowest depth (1932-33), more than 16 million people were unemployed, more than 5,000 banks had closed, and over 85,000 businesses had failed. Millions of Americans lost their jobs, their savings, and even their homes. The homeless built shacks for temporary shelter—these emerging shantytowns were nicknamed Hoovervilles; a bitter homage to President Herbert Hoover, who refused to give government assistance to the jobless. The effects of the Depression—severe unemployment rates and a sharp drop in the production and sales of goods—could also be felt abroad, where many European nations still struggled to recover from World War I.\n\nAlthough the stock market crash of 1929 marked the onset of the depression, it was not the cause of it: Deep, underlying fissures already existed in the economy of the Roaring Twenties. For example, the tariff and war-debt policies after World War I contributed to the instability of the banking system. American banks made loans to European countries following World War I. However, the United States kept high tariffs on goods imported from other nations. These policies worked against one another. If other countries could not sell goods in the United States, they could not make enough money to pay back their loans or to buy American goods.\n\nAnd while the United States seemed to be enjoying a prosperous period in the 1920s, the wealth was not evenly distributed. Businesses made gains in productivity, but only one segment of the population—the wealthy—reaped large profits. Workers received only a small share of the wealth they helped produce. At the same time, Americans spent more than they earned. Advertising encouraged Americans to buy cars, radios, and household appliances instead of saving or purchasing only what they could afford. Easy credit policies allowed consumers to borrow money and accumulate debt. Investors also widely speculated on the stock market, often borrowing money on credit to buy shares of a company. Stocks increased beyond their worth, but investors were willing to pay inflated prices because they believed stocks would continue to rise. This bubble burst in the fall of 1929, when investors lost confidence that stock prices would keep rising. As investors sold off stocks, the market spiralled downward. The stock market crash affected the economy in the same way that a stressful event can affect the human body, lowering its resistance to infection.",
                "questions": [
                    {
                        "question_number": 16,
                        "question": "According to the first paragraph, what does 'Devastating' mean?",
                        "options": {
                            "A": "Protective",
                            "B": "Formative",
                            "C": "Destructive",
                            "D": "Constructive"
                        },
                        "correct_answer": "C",
                        "explanation": "\"Devastating\" means \"destructive\" i.e. great damage or destruction."
                    },
                    {
                        "question_number": 17,
                        "question": "When did the United States have their thriving period?",
                        "options": {
                            "A": "1900s",
                            "B": "1910s",
                            "C": "1920s",
                            "D": "1930s"
                        },
                        "correct_answer": "C",
                        "explanation": "Mentioned in the 1st sentence of the 3rd paragraph: 'prosperous period in the 1920s'."
                    },
                    {
                        "question_number": 18,
                        "question": "The author's inference about this comprehension is-",
                        "options": {
                            "A": "United states and it's devastating consequence.",
                            "B": "A courteous reaction to controversial issues.",
                            "C": "An explanation of a significant event's causes and consequences.",
                            "D": "A declaration supporting the importance of government social policy."
                        },
                        "correct_answer": "C",
                        "explanation": "Because the passage explains the reasoning and result of the Great Depression."
                    },
                    {
                        "question_number": 19,
                        "question": "Which of the following statements is false?",
                        "options": {
                            "A": "More than 16 million people were unemployed in US.",
                            "B": "Many European nation were struggled to recover from World War I.",
                            "C": "The Stock market crashed in 1929.",
                            "D": "United States have their devastating period in the 1920s."
                        },
                        "correct_answer": "D",
                        "explanation": "Mentioned in the 1st line of the 3rd paragraph: the 1920s was prosperous, whereas the devastating period was the 1930s."
                    },
                    {
                        "question_number": 20,
                        "question": "What is the main concept of depression in terms of the author?",
                        "options": {
                            "A": "Devastating consequence of US.",
                            "B": "Underlying fissures in the economy.",
                            "C": "Not recovered yet from World War I.",
                            "D": "Banks closed & business failed."
                        },
                        "correct_answer": "B",
                        "explanation": "Mentioned in the 2nd line of the 2nd paragraph: 'Deep, underlying fissures already existed in the economy'."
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
                    "prompt": "\"Forgiveness liberates the soul. It removes fear. That is why it is such a powerful weapon.\" - Nelson Mandela. What is your stand on this? Discuss both sides."
                },
                {
                    "topic_number": 2,
                    "prompt": "Online communication has become the norm in today's interconnected world. Do you believe that face-to-face interactions are still important for building meaningful relationships? Provide logical reasoning and examples to support your viewpoint."
                }
            ]
        },
        "section_c": {
            "section_title": "Section C: Mathematics",
            "questions": [
                {
                    "question_number": 1,
                    "question": "In the given figure, angle MAN = 30° is inscribed in the circle with center O, and angle MON = x. Find x.",
                    "diagram_description": "Circle with inscribed angle MAN = 30° and central angle MON = x subtended by the same arc MN.",
                    "options": {
                        "A": "120°",
                        "B": "45°",
                        "C": "60°",
                        "D": "15°"
                    },
                    "correct_answer": "C",
                    "explanation": "Inscribed angle is half the central angle on the same arc. So, x = 2 × 30° = 60°."
                },
                {
                    "question_number": 2,
                    "question": "If sin(α + θ) = 1, then cos(α - θ) can be expressed also as",
                    "options": {
                        "A": "sin α",
                        "B": "cos 2α",
                        "C": "cos 2θ",
                        "D": "sin 2θ"
                    },
                    "correct_answer": "D",
                    "explanation": "sin(α + θ) = 1 = sin 90° => α + θ = 90° => α = 90° - θ. Now, cos(α - θ) = cos(90° - θ - θ) = cos(90° - 2θ) = sin 2θ."
                },
                {
                    "question_number": 3,
                    "question": "If AB = 60, OC = 30.5 then what is the area of the triangle ABC?",
                    "diagram_description": "Circle with center O and diameter AC passing through O, where OC is the radius. Triangle ABC is inscribed in the circle with right angle at B.",
                    "options": {
                        "A": "310",
                        "B": "330",
                        "C": "320",
                        "D": "340"
                    },
                    "correct_answer": "B",
                    "explanation": "∠ABC = 90° because angle inscribed in a semicircle is a right angle. Radius OC = 30.5, so diameter AC = 2 × OC = 61. By Pythagorean theorem in ΔABC: BC = √(AC^2 - AB^2) = √(61^2 - 60^2) = √(3721 - 3600) = √121 = 11. Area of ΔABC = 1/2 · AB · BC = 1/2 · 60 · 11 = 330."
                },
                {
                    "question_number": 4,
                    "question": "5x < -30 is an inequality equation. The solution is-",
                    "options": {
                        "A": "x > -6",
                        "B": "x < 6",
                        "C": "x < -6",
                        "D": "x > 6"
                    },
                    "correct_answer": "C",
                    "explanation": "5x < -30 => x < -30 / 5 => x < -6. (Note: Solution answer key lists option A with erroneous print x > -6, but mathematically dividing by positive 5 preserves the inequality giving x < -6, option C)."
                },
                {
                    "question_number": 5,
                    "question": "What is the area of a circle whose radius is the diagonal [কর্ণ] of a square whose area is 18?",
                    "options": {
                        "A": "12π",
                        "B": "18π",
                        "C": "36π",
                        "D": "16π"
                    },
                    "correct_answer": "C",
                    "explanation": "If the area of the square is 18, each side is s = √18, and diagonal d = s√2 = √18 · √2 = √36 = 6. Radius of the circle r = 6. Area of circle = πr^2 = π(6)^2 = 36π."
                },
                {
                    "question_number": 6,
                    "question": "If f(x) = x + 1 and g(x) = sin^2 x + cos^2 x, then which of the following is (fog)(x)?",
                    "options": {
                        "A": "1",
                        "B": "3",
                        "C": "2",
                        "D": "4"
                    },
                    "correct_answer": "C",
                    "explanation": "(fog)(x) = f(g(x)) = f(sin^2 x + cos^2 x) = f(1) = 1 + 1 = 2."
                },
                {
                    "question_number": 7,
                    "question": "sin^2 α and sin 2α are same when-",
                    "options": {
                        "A": "π/2",
                        "B": "0",
                        "C": "π/4",
                        "D": "π/6"
                    },
                    "correct_answer": "B",
                    "explanation": "When α = 0, sin^2(0) = 0 and sin(2 · 0) = sin(0) = 0."
                },
                {
                    "question_number": 8,
                    "question": "If log_10(a + 3) + log_10(a - 3) = 1, then a = ?",
                    "options": {
                        "A": "19",
                        "B": "29",
                        "C": "√19",
                        "D": "39"
                    },
                    "correct_answer": "C",
                    "explanation": "log_10((a + 3)(a - 3)) = 1 => log_10(a^2 - 9) = 1 => a^2 - 9 = 10^1 = 10 => a^2 = 19 => a = √19 (since a > 3 for logarithms to be defined)."
                },
                {
                    "question_number": 9,
                    "question": "If a + b = 3 and a - b = 5 then what is the value of a^3 - b^3?",
                    "options": {
                        "A": "65",
                        "B": "66",
                        "C": "67",
                        "D": "68"
                    },
                    "correct_answer": "A",
                    "explanation": "Solving a + b = 3 and a - b = 5 gives 2a = 8 => a = 4, and b = -1. Therefore, a^3 - b^3 = 4^3 - (-1)^3 = 64 - (-1) = 65."
                },
                {
                    "question_number": 10,
                    "question": "If f(x) = 1/x, then what's the range of f^-1(x)?",
                    "options": {
                        "A": "R - {0}",
                        "B": "R - {1}",
                        "C": "R - {1, 0}",
                        "D": "R"
                    },
                    "correct_answer": "A",
                    "explanation": "Range of f^-1(x) is equal to domain of f(x). For f(x) = 1/x, x ≠ 0, so domain is R - {0}."
                },
                {
                    "question_number": 11,
                    "question": "If 9x^2 - 324 = 0, values of x will be-",
                    "options": {
                        "A": "6, -6",
                        "B": "16",
                        "C": "9, -9",
                        "D": "17, -17"
                    },
                    "correct_answer": "A",
                    "explanation": "9x^2 - 324 = 0 => x^2 = 324 / 9 = 36 => x = ±6."
                },
                {
                    "question_number": 12,
                    "question": "If sin θ = cos 9θ then what will be the value of tan 10θ?",
                    "options": {
                        "A": "0",
                        "B": "1/√3",
                        "C": "√3",
                        "D": "None of these"
                    },
                    "correct_answer": "D",
                    "explanation": "cos(90° - θ) = cos 9θ => 90° - θ = 9θ => 10θ = 90°. Therefore tan 10θ = tan 90°, which is undefined (None of these)."
                },
                {
                    "question_number": 13,
                    "question": "a^2 + b^2 = ?",
                    "options": {
                        "A": "(a + b)^2 - 2ab",
                        "B": "(a - b)^2 + 2ab",
                        "C": "a^2 + 2ab + b^2",
                        "D": "both a and b"
                    },
                    "correct_answer": "D",
                    "explanation": "a^2 + b^2 can be written as (a + b)^2 - 2ab and also as (a - b)^2 + 2ab. So both options A and B are correct."
                },
                {
                    "question_number": 14,
                    "question": "What will be the value of k for which the equation x^2 + kx + 1 = 0 has equal roots [সমান মূল]?",
                    "options": {
                        "A": "k = 2",
                        "B": "k = 1",
                        "C": "k = ±2",
                        "D": "k = 4"
                    },
                    "correct_answer": "C",
                    "explanation": "For equal roots, discriminant b^2 - 4ac = 0 => k^2 - 4(1)(1) = 0 => k^2 = 4 => k = ±2."
                },
                {
                    "question_number": 15,
                    "question": "What is the area of a circle that is inscribed [অন্তর্নিহিত] in a square whose area is 10?",
                    "options": {
                        "A": "5π / 2",
                        "B": "π",
                        "C": "π√2",
                        "D": "2π"
                    },
                    "correct_answer": "A",
                    "explanation": "Area of square = 10 => side s = √10. Diameter of inscribed circle = s = √10 => radius r = √10 / 2. Area of circle = πr^2 = π(√10 / 2)^2 = π(10 / 4) = 5π / 2."
                }
            ]
        },
        "section_d": {
            "section_title": "Section D: Higher Mathematics & Physics",
            "questions": [
                {
                    "question_number": 1,
                    "subject": "Higher Mathematics",
                    "question": "Evaluate ∫ (x + x^2) dx.",
                    "options": {
                        "A": "x^2/2 + x^3/3 + c",
                        "B": "x^2/2 + x^3/2 + c",
                        "C": "x/2 + x/3 + c",
                        "D": "x + x^2"
                    },
                    "correct_answer": "A",
                    "explanation": "∫ (x + x^2) dx = ∫ x dx + ∫ x^2 dx = x^2/2 + x^3/3 + c."
                },
                {
                    "question_number": 2,
                    "subject": "Higher Mathematics",
                    "question": "Find dy/dx where y = cos(x^3).",
                    "options": {
                        "A": "cos x^3",
                        "B": "3x^2 sin x^3",
                        "C": "-3x^2 sin x^3",
                        "D": "x"
                    },
                    "correct_answer": "C",
                    "explanation": "By chain rule: d/dx [cos(x^3)] = -sin(x^3) · d/dx(x^3) = -sin(x^3) · 3x^2 = -3x^2 sin(x^3)."
                },
                {
                    "question_number": 3,
                    "subject": "Higher Mathematics",
                    "question": "What is the value of lim_{x->∞} (x + 3) / (x^2 + 5x + 6)?",
                    "options": {
                        "A": "10",
                        "B": "0",
                        "C": "1",
                        "D": "2"
                    },
                    "correct_answer": "B",
                    "explanation": "lim_{x->∞} (x + 3)/(x^2 + 5x + 6) = lim_{x->∞} (1/x + 3/x^2)/(1 + 5/x + 6/x^2) = (0 + 0)/(1 + 0 + 0) = 0."
                },
                {
                    "question_number": 4,
                    "subject": "Higher Mathematics",
                    "question": "∫_-2^1 (x^2 - 6x + 12) dx = ?",
                    "options": {
                        "A": "48",
                        "B": "32",
                        "C": "80",
                        "D": "30"
                    },
                    "correct_answer": "A",
                    "explanation": "[x^3/3 - 3x^2 + 12x]_-2^1 = (1/3 - 3 + 12) - (-8/3 - 12 - 24) = (28/3) - (-116/3) = 144/3 = 48."
                },
                {
                    "question_number": 5,
                    "subject": "Higher Mathematics",
                    "question": "f(x) = x^2 - 5; -2 ≤ x ≤ 10. For which value of t, f(t - 2) will be valid?",
                    "options": {
                        "A": "-4 ≤ t ≤ 8",
                        "B": "-4 ≤ t ≤ 8",
                        "C": "0 ≤ t ≤ 10",
                        "D": "0 ≤ t ≤ 12"
                    },
                    "correct_answer": "D",
                    "explanation": "The domain of f is -2 ≤ x ≤ 10. For f(t - 2), we require -2 ≤ t - 2 ≤ 10 => 0 ≤ t ≤ 12."
                },
                {
                    "question_number": 6,
                    "subject": "Physics",
                    "question": "If two vectors are equal and inclined at an angle 90° and their resultant force is 20 then find the value of it.",
                    "options": {
                        "A": "26.24",
                        "B": "28.28",
                        "C": "29.51",
                        "D": "21.9"
                    },
                    "correct_answer": "B",
                    "explanation": "Resultant R = √(P^2 + P^2) = P√2 = 20 => P = 20 / √2 = 14.14. (Note: Solution key marked B with text 14.14)."
                },
                {
                    "question_number": 7,
                    "subject": "Physics",
                    "question": "An object has a weight of 320N. How much force has to be applied on the object to accelerate it by 9 ms^-2?",
                    "options": {
                        "A": "290.8 N",
                        "B": "291.8 N",
                        "C": "293.8 N",
                        "D": "299.8 N"
                    },
                    "correct_answer": "C",
                    "explanation": "Weight W = mg = 320N => m = 320 / 9.8 ≈ 32.65 kg. Force F = ma = 32.65 × 9 = 293.8 N."
                },
                {
                    "question_number": 8,
                    "subject": "Physics",
                    "question": "If both the masses are doubled then what is the new gravitational force [অভিকর্ষজ বল]?",
                    "options": {
                        "A": "F",
                        "B": "2F",
                        "C": "4F",
                        "D": "8F"
                    },
                    "correct_answer": "C",
                    "explanation": "F' = G(2m1)(2m2)/d^2 = 4G m1 m2 / d^2 = 4F."
                },
                {
                    "question_number": 9,
                    "subject": "Physics",
                    "question": "How much work is done by a wire with potential difference [বিভব পার্থক্য] 5V and current flow [বিদ্যুৎ প্রবাহ] of 2A within 50 seconds?",
                    "options": {
                        "A": "200J",
                        "B": "300J",
                        "C": "400J",
                        "D": "500J"
                    },
                    "correct_answer": "D",
                    "explanation": "Work W = V I t = 5V × 2A × 50s = 500 J."
                },
                {
                    "question_number": 10,
                    "subject": "Physics",
                    "question": "An object of mass 30 kg has a momentum [ভরবেগ] of 15 kgms^-1. Find out its kinetic energy [গতিশক্তি].",
                    "options": {
                        "A": "1.75J",
                        "B": "2.75J",
                        "C": "3.75J",
                        "D": "4.75J"
                    },
                    "correct_answer": "C",
                    "explanation": "Ek = P^2 / (2m) = 15^2 / (2 × 30) = 225 / 60 = 3.75 J."
                }
            ]
        },
        "section_e": {
            "section_title": "Section E: Biology & Chemistry",
            "questions": [
                {
                    "question_number": 1,
                    "subject": "Biology",
                    "question": "What is \"Glycocalyx\"?",
                    "options": {
                        "A": "Combination of phospholipid and protein",
                        "B": "Combination of carbohydrate and phospholipid",
                        "C": "Combination of glycolipid and glycoprotein",
                        "D": "Combination of glycolipid and phospholipid"
                    },
                    "correct_answer": "C",
                    "explanation": "The glycocalyx is a carbohydrate-rich coating on cell surfaces consisting of glycolipids and glycoproteins."
                },
                {
                    "question_number": 2,
                    "subject": "Biology",
                    "question": "Which of the following mineral salts causes leaves and flowers fall of?",
                    "options": {
                        "A": "Phosphorus",
                        "B": "Magnesium",
                        "C": "Iron",
                        "D": "Potassium"
                    },
                    "correct_answer": "A",
                    "explanation": "Phosphorus deficiency in plants causes premature falling of leaves and flowers."
                },
                {
                    "question_number": 3,
                    "subject": "Biology",
                    "question": "Who is called the father of the tissue culture method?",
                    "options": {
                        "A": "Morgan",
                        "B": "Haberlandt",
                        "C": "Gautheret",
                        "D": "White"
                    },
                    "correct_answer": "B",
                    "explanation": "Gottlieb Haberlandt is regarded as the father of plant tissue culture."
                },
                {
                    "question_number": 4,
                    "subject": "Biology",
                    "question": "What is the storage capacity for an adult's stomach?",
                    "options": {
                        "A": "1-1.5 L",
                        "B": "3 L",
                        "C": "4 L",
                        "D": "1.5-2 L"
                    },
                    "correct_answer": "D",
                    "explanation": "The normal holding capacity of an adult human stomach is approximately 1.5 to 2 liters."
                },
                {
                    "question_number": 5,
                    "subject": "Biology",
                    "question": "Which of the following is the part of the hindbrain?",
                    "options": {
                        "A": "Cerebrum",
                        "B": "Cerebral Peduncle",
                        "C": "Cerebellum",
                        "D": "Hypothalamus"
                    },
                    "correct_answer": "C",
                    "explanation": "The hindbrain consists of the cerebellum, pons, and medulla oblongata."
                },
                {
                    "question_number": 6,
                    "subject": "Chemistry",
                    "question": "How many isotopes of oxygen are available?",
                    "options": {
                        "A": "1",
                        "B": "2",
                        "C": "3",
                        "D": "4"
                    },
                    "correct_answer": "C",
                    "explanation": "Oxygen has 3 naturally occurring stable isotopes: 16O, 17O, and 18O."
                },
                {
                    "question_number": 7,
                    "subject": "Chemistry",
                    "question": "pH of 0.01M HCl -",
                    "options": {
                        "A": "2",
                        "B": "3",
                        "C": "0.2",
                        "D": "0.3"
                    },
                    "correct_answer": "A",
                    "explanation": "pH = -log[H+] = -log(0.01) = -log(10^-2) = 2."
                },
                {
                    "question_number": 8,
                    "subject": "Chemistry",
                    "question": "Which is halogenoalkane?",
                    "options": {
                        "A": "Carbon tetrahalide",
                        "B": "Haloform",
                        "C": "Bromomethane",
                        "D": "Methane"
                    },
                    "correct_answer": "C",
                    "explanation": "Bromomethane (CH3Br) is a haloalkane / halogenoalkane having a methyl functional group attached to bromine."
                },
                {
                    "question_number": 9,
                    "subject": "Chemistry",
                    "question": "Which of the following reactions doesn't participate in oxidation reduction reactions?",
                    "options": {
                        "A": "SnCl2 + 2FeCl3 -> SnCl4 + 2FeCl2",
                        "B": "Zn + CuSO4 -> ZnSO4 + Cu",
                        "C": "2Al + Fe2O3 -> 2Fe + Al2O3",
                        "D": "NaCl + AgNO3 -> NaNO3 + AgCl"
                    },
                    "correct_answer": "D",
                    "explanation": "In NaCl + AgNO3 -> NaNO3 + AgCl, all ions retain their oxidation states (Na+1, Cl-1, Ag+1, N+5, O-2); it is a precipitation/double displacement reaction with no oxidation-reduction."
                },
                {
                    "question_number": 10,
                    "subject": "Chemistry",
                    "question": "Which is the order of deviation from ideal gas behavior?",
                    "options": {
                        "A": "H2 < N2 < NH3 < CO2",
                        "B": "H2 < N2 < CO2 < NH3",
                        "C": "H2 > N2 > NH3 > CO2",
                        "D": "H2 > N2 > CO2 > NH3"
                    },
                    "correct_answer": "B",
                    "explanation": "Deviation from ideal behavior depends on intermolecular forces and molecular size. Non-polar H2 and N2 show least deviation, while polar NH3 forms hydrogen bonds and exhibits highest deviation: H2 < N2 < CO2 < NH3."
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
                    "topic": "A drought grassfield."
                },
                {
                    "question_number": 2,
                    "type": "narrative_description",
                    "instructions": "Write a brief narration in Bangla or English about the topic below to describe in your own words.",
                    "topic": "A rickshaw ride in a village."
                }
            ]
        }
    }
}

with open(r"D:\Prep404\extracted_bracu_data\tests\model_test_09.json", "w", encoding="utf-8") as f:
    json.dump(model_test_09, f, indent=2, ensure_ascii=False)
print("Saved Model Test 09 successfully!")
