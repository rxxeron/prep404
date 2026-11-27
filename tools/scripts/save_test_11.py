import json
import os

model_test_11 = {
    "model_test_number": 11,
    "title": "BRAC University Admission Model Test 11",
    "source_pages": [
        "page_083.jpg",
        "page_084.jpg",
        "page_085.jpg",
        "page_086.jpg",
        "page_087.jpg",
        "page_088.jpg",
        "page_089.jpg",
        "page_090.jpg"
    ],
    "sections": {
        "section_a": {
            "section_title": "Section A: English Language",
            "cloze_test": {
                "instructions": "Read the following text and fill in the blanks with the most suitable answer from the box below:",
                "passage": "Women empowerment is a (1) _______ concept encapsulating social, economic, and political dimensions aimed at fostering equality and enhancing the status of women in society. It is not merely about providing women with opportunities but also about creating an environment where they can exercise agency, make choices, and (2) _______ fully in decision-making processes.\n\nOne of the fundamental aspects of women empowerment lies in education. Educating women not only equips them with knowledge and skills but also (3) _______ confidence and self-reliance. When women are educated, they are more likely to challenge societal norms, pursue their aspirations, and contribute meaningfully to the workforce and their communities. Moreover, education serves as a (4) _______ tool for breaking the cycle of poverty and empowering future generations.\n\nWomen in Bangladesh (5) _______ for many years despite the UN Charter of Human Rights. This gap (6) _______ by educating women and making them independent, which is the only option to break the wall of inequality, negligence, intolerance, social taboo, and exploitation. Poverty is another issue of (7) _______ of women in society. Eradication of poverty can be removed by eradicating women's illiteracy. Generally, women are exploited in the home for domestic help. If poverty, health, safety, crime, and other issues related to women (8) _______ then we can see the real dream of women's empowerment 20 years later.\n\nFurthermore, political empowerment is essential for (9) _______ women's voices are heard and their interests represented in decision-making processes. Increasing women's participation in politics and leadership roles is crucial for achieving gender-balanced policies and addressing issues such as gender-based violence, discrimination, and reproductive rights. However, women empowerment is not (10) _______ the responsibility of women; it requires concerted efforts from governments, civil society, and the private sector.",
                "questions": [
                    {
                        "question_number": 1,
                        "options": {"A": "multifaceted", "B": "unidimensional", "C": "one-dimensional", "D": "monolithic"},
                        "correct_answer": "A",
                        "explanation": "\"Multifaceted\" fits best as empowerment involves multiple dimensions: social, economic, political."
                    },
                    {
                        "question_number": 2,
                        "options": {"A": "abstain", "B": "refrain", "C": "participate", "D": "deter"},
                        "correct_answer": "C",
                        "explanation": "Women should be able to \"participate\" fully in decision-making, not abstain, refrain or deter."
                    },
                    {
                        "question_number": 3,
                        "options": {"A": "eradicates", "B": "instils", "C": "quashes", "D": "abolishes"},
                        "correct_answer": "B",
                        "explanation": "\"Instils\" (develops) is appropriate for confidence and self-reliance."
                    },
                    {
                        "question_number": 4,
                        "options": {"A": "frail", "B": "weak", "C": "potent", "D": "feeble"},
                        "correct_answer": "C",
                        "explanation": "\"Potent\" means powerful."
                    },
                    {
                        "question_number": 5,
                        "options": {"A": "has utilised", "B": "have been exploited", "C": "enhanced", "D": "empowered"},
                        "correct_answer": "B",
                        "explanation": "The present perfect passive form \"have been exploited\" correctly follows the grammatical structure."
                    },
                    {
                        "question_number": 6,
                        "options": {"A": "can be abridged", "B": "has removed", "C": "had removed", "D": "removed"},
                        "correct_answer": "A",
                        "explanation": "\"Abridged\" is the synonym of diminished/reduced."
                    },
                    {
                        "question_number": 7,
                        "options": {"A": "advancement", "B": "backwardness", "C": "forwardness", "D": "progress"},
                        "correct_answer": "B",
                        "explanation": "This word fits the contrast with the idea of progress or advancement."
                    },
                    {
                        "question_number": 8,
                        "options": {"A": "has included", "B": "are removed", "C": "has attached", "D": "connected"},
                        "correct_answer": "B",
                        "explanation": "This option is appropriate both semantically and syntactically."
                    },
                    {
                        "question_number": 9,
                        "options": {"A": "forsaking", "B": "abandoning", "C": "neglecting", "D": "ensuring"},
                        "correct_answer": "D",
                        "explanation": "Forsaking, abandoning & neglecting convey opposite meanings contextually; \"ensuring\" fits best."
                    },
                    {
                        "question_number": 10,
                        "options": {"A": "collectively", "B": "mutually", "C": "solely", "D": "cooperatively"},
                        "correct_answer": "C",
                        "explanation": "\"Solely\" implies that women's empowerment should not be seen as only the responsibility of women."
                    }
                ]
            },
            "grammar_and_vocabulary": {
                "instructions": "Read the questions carefully and answer them. Each question contains 1 mark.",
                "questions": [
                    {
                        "question_number": 11,
                        "question": "They walked _______ the field and stopped in the middle _______ admire the view.",
                        "options": {
                            "A": "Across, to",
                            "B": "Over, for",
                            "C": "On, to",
                            "D": "Across, for"
                        },
                        "correct_answer": "A",
                        "explanation": "\"Across the field\" and \"to admire\" are appropriate prepositions."
                    },
                    {
                        "question_number": 12,
                        "question": "The teacher _______ the date of the midterm after I _______ plans to hangout with friends.",
                        "options": {
                            "A": "Had announced, made",
                            "B": "Announced, had made",
                            "C": "Announced, made",
                            "D": "Will announce, make"
                        },
                        "correct_answer": "B",
                        "explanation": "Subject + simple past tense (announced) + after + subject + past perfect (had made)."
                    },
                    {
                        "question_number": 13,
                        "question": "As soon as the shepherd _______ the howl of the wolves, he gathered his _______ of cattle to safety.",
                        "options": {
                            "A": "Heard, herd",
                            "B": "Herd, heard",
                            "C": "Heard, beard",
                            "D": "Herd, herd"
                        },
                        "correct_answer": "A",
                        "explanation": "Heard - the act of hearing; Herd - a large group of animals."
                    },
                    {
                        "question_number": 14,
                        "question": "Which of the following statements is correct?",
                        "options": {
                            "A": "The matter is been examined",
                            "B": "I still adhere to my plan",
                            "C": "Neither of these two women are to be trusted",
                            "D": "Flying outside the window, he grabbed the papers"
                        },
                        "correct_answer": "B",
                        "explanation": "This is correct in subject-verb agreement and \"adhere to\" is an example of appropriate preposition which means obeying."
                    },
                    {
                        "question_number": 15,
                        "question": "_______ artist sketched _______ portrait of _______ old woman in the park.",
                        "options": {
                            "A": "A, an, the",
                            "B": "The, a, an",
                            "C": "A, the, an",
                            "D": "An, an, an"
                        },
                        "correct_answer": "B",
                        "explanation": "\"A\" is used before a word starting with a consonant sound; \"An\" is used before a word starting with a vowel sound; \"The\" is used to indicate a specific event, person, or place."
                    }
                ]
            },
            "reading_comprehension": {
                "passage": "There are two types of diabetes, insulin-dependent and non-insulin dependent. Between 90-95% of the estimated 13-14 million people in the United States with diabetes have non-insulin-dependent, or Type II, diabetes. Because this form of diabetes usually begins in adults over the age of 40 and is most common after the age of 55, it used to be called adult-onset diabetes. Its symptoms often develop gradually and are hard to identify at first; therefore, nearly half of all people with diabetes do not know they have it. For instance, someone who has developed Type II diabetes may feel tired or ill without knowing why. This can be particularly dangerous because untreated diabetes can cause damage to the heart, blood vessels, eyes, kidneys, and nerves. While the causes, short-term effects, and treatments of the two types of diabetes differ, both types can cause the same long term health problems.\n\nMost importantly, both types affect the body's ability to use digested food for energy. Diabetes does not interfere with digestion, but it does prevent the body from using an important product of digestion, glucose (commonly known as sugar), for energy. After a meal, the normal digestive system breaks some food down into glucose. The blood carries the glucose or sugar throughout the body, causing blood glucose levels to rise. In response to this rise, the hormone insulin is released into the bloodstream and signals the body tissues to metabolise or burn the glucose for fuel, which causes blood glucose levels to return to normal. The glucose that the body does not use right away is stored in the liver, muscle, or fat.\n\nIn both types of diabetes, however, this normal process malfunctions. A gland called the pancreas, found just behind the stomach, makes insulin. In people with insulin-dependent diabetes, the pancreas does not produce insulin at all. This condition usually begins in childhood and is known as Type I (formerly called juvenile-onset) diabetes. These patients must have daily insulin injections to survive. People with non-insulin-dependent diabetes usually produce some insulin in their pancreas, but their bodies' tissues do not respond well to the insulin signal and, therefore, do not metabolise the glucose properly, a condition known as insulin resistance.\n\nInsulin resistance is an important factor in non-insulin dependent diabetes, and scientists are searching for the causes of insulin resistance. They have identified two possibilities. The first is that there could be a defect in the insulin receptors on cells. Like an appliance that needs to be plugged into an electrical outlet, insulin has to bind to a receptor in order to function. Several things can go wrong with receptors.",
                "questions": [
                    {
                        "question_number": 16,
                        "question": "What is the closest meaning of the word 'Malfunctions' in the second last paragraph?",
                        "options": {
                            "A": "Start up",
                            "B": "Fail",
                            "C": "Slow down",
                            "D": "Fast"
                        },
                        "correct_answer": "B",
                        "explanation": "\"Malfunctions\" means \"fails to function properly\"."
                    },
                    {
                        "question_number": 17,
                        "question": "Which gland in our body makes insulin?",
                        "options": {
                            "A": "Liver",
                            "B": "Kidney",
                            "C": "Pancreas",
                            "D": "Blood vessels"
                        },
                        "correct_answer": "C",
                        "explanation": "2nd line of the 3rd paragraph clearly states the answer: 'A gland called the pancreas... makes insulin.'"
                    },
                    {
                        "question_number": 18,
                        "question": "Based on the information in the passage, which of the following is correct?",
                        "options": {
                            "A": "Diabetes usually begins in adults over the age of 55",
                            "B": "Pancreas is found just behind the stomach",
                            "C": "Type II diabetes is called juvenile-onset diabetes",
                            "D": "Type-I is non-insulin dependent diabetes"
                        },
                        "correct_answer": "B",
                        "explanation": "This is stated in the second line of the third paragraph: 'A gland called the pancreas, found just behind the stomach'."
                    },
                    {
                        "question_number": 19,
                        "question": "Which of the following statements best summarises the main idea of the second paragraph?",
                        "options": {
                            "A": "How the body produces insulin",
                            "B": "The body's breakdown and digestion of glucose",
                            "C": "Discussion about Diabetes I & II",
                            "D": "How insulin form in our body"
                        },
                        "correct_answer": "B",
                        "explanation": "This paragraph explains how insulin helps the body use glucose for energy and how this process works with digested food."
                    },
                    {
                        "question_number": 20,
                        "question": "Which of the following describes diabetes Type II and Type I equally?",
                        "options": {
                            "A": "Therapies",
                            "B": "Immediate results",
                            "C": "Long term health hazards",
                            "D": "Advantages"
                        },
                        "correct_answer": "C",
                        "explanation": "The 1st paragraph states: 'both types can cause the same long term health problems'."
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
                    "prompt": "What is it like to visit a book fair? Describe the colourful stalls, the sounds of people chatting, and the smell of fresh pages. How does it feel to explore rows of books and discover new stories?"
                },
                {
                    "topic_number": 2,
                    "prompt": "Price hikes on essential goods have become increasingly common, impacting the livelihoods of many. Do you believe more action should be taken to address rising prices and alleviate the burden on consumers? Discuss your perspective, providing reasoning and examples."
                }
            ]
        },
        "section_c": {
            "section_title": "Section C: Mathematics",
            "questions": [
                {
                    "question_number": 1,
                    "question": "If (a)^(-1/6) = x; find out 'a' in terms of x? (a > 0)",
                    "options": {
                        "A": "-√x",
                        "B": "√x",
                        "C": "-1/x^6",
                        "D": "1/x^6"
                    },
                    "correct_answer": "D",
                    "explanation": "a^(-1/6) = x => (a^(-1/6))^-6 = x^-6 => a = x^-6 = 1/x^6."
                },
                {
                    "question_number": 2,
                    "question": "In the given figure, central angle ∠AOB = 120°. What's the value of inscribed angle ∠ACB?",
                    "diagram_description": "Circle with center O, central angle ∠AOB = 120°, and inscribed angle ∠ACB on the same arc.",
                    "options": {
                        "A": "60°",
                        "B": "35°",
                        "C": "00°",
                        "D": "240°"
                    },
                    "correct_answer": "A",
                    "explanation": "Central angle is twice the measure of an inscribed angle. So, ∠ACB = 1/2 · ∠AOB = 1/2 · 120° = 60°."
                },
                {
                    "question_number": 3,
                    "question": "Every rational number is a?",
                    "options": {
                        "A": "Whole number",
                        "B": "Real number",
                        "C": "Natural number",
                        "D": "Prime number"
                    },
                    "correct_answer": "B",
                    "explanation": "Every rational number is a real number, because real numbers include both rational and irrational numbers."
                },
                {
                    "question_number": 4,
                    "question": "In the figure, a right triangle with legs 20 and 21 is inscribed in a semicircle where the hypotenuse is the diameter. What is the area of the shaded region?",
                    "diagram_description": "Semicircle with an inscribed right triangle of legs 20 and 21; the area of the semicircle outside the triangle is shaded.",
                    "options": {
                        "A": "530.5",
                        "B": "120.1",
                        "C": "325",
                        "D": "330"
                    },
                    "correct_answer": "B",
                    "explanation": "Diameter = √(20^2 + 21^2) = √(400 + 441) = √841 = 29. Radius r = 29/2 = 14.5. Area of semicircle = 1/2 · π · r^2 = 1/2 · π · (14.5)^2 ≈ 330.1. Area of triangle = 1/2 · 20 · 21 = 210. Area of shaded region = 330.1 - 210 = 120.1."
                },
                {
                    "question_number": 5,
                    "question": "What is the power set of the empty set (∅)?",
                    "options": {
                        "A": "∅",
                        "B": "{0}",
                        "C": "{1}",
                        "D": "{∅}"
                    },
                    "correct_answer": "D",
                    "explanation": "The power set of an empty set is a set containing the empty set, P(∅) = {∅}."
                },
                {
                    "question_number": 6,
                    "question": "In the given circle with center O, central angle MON = 75°. What is the inscribed angle p?",
                    "diagram_description": "Circle with center O, central angle MON = 75°, and inscribed angle MAN = p subtended by the same arc MN.",
                    "options": {
                        "A": "120°",
                        "B": "45°",
                        "C": "37.5°",
                        "D": "15°"
                    },
                    "correct_answer": "C",
                    "explanation": "Inscribed angle is half the central angle on the same arc. ∠p = 1/2 · ∠MON = 1/2 · 75° = 37.5°."
                },
                {
                    "question_number": 7,
                    "question": "1/3 - 1/9 + 1/27 - ... = ?",
                    "options": {
                        "A": "1/9",
                        "B": "1/4",
                        "C": "2/3",
                        "D": "∞"
                    },
                    "correct_answer": "B",
                    "explanation": "Infinite geometric series with first term a = 1/3 and common ratio r = -1/3. Since |r| < 1: S_∞ = a / (1 - r) = (1/3) / (1 - (-1/3)) = (1/3) / (4/3) = 1/4."
                },
                {
                    "question_number": 8,
                    "question": "What's the range of g(x) = sin x?",
                    "options": {
                        "A": "[-1, 1]",
                        "B": "R",
                        "C": "(-1, 1)",
                        "D": "none"
                    },
                    "correct_answer": "A",
                    "explanation": "The sine function always produces values between -1 and 1, inclusive. Range: [-1, 1]."
                },
                {
                    "question_number": 9,
                    "question": "Solve the following: -2y ≤ 10",
                    "options": {
                        "A": "y ≤ -5",
                        "B": "y < -5",
                        "C": "y > -5",
                        "D": "y ≥ -5"
                    },
                    "correct_answer": "D",
                    "explanation": "Dividing both sides by -2 reverses the inequality: -2y / (-2) ≥ 10 / (-2) => y ≥ -5."
                },
                {
                    "question_number": 10,
                    "question": "If cos t = sin t then what is the value of sin 2t × tan t?",
                    "options": {
                        "A": "1",
                        "B": "√2",
                        "C": "1/2",
                        "D": "0"
                    },
                    "correct_answer": "A",
                    "explanation": "cos t = sin t => tan t = 1 => t = 45°. So, sin(2t) × tan t = sin(90°) × 1 = 1 × 1 = 1."
                },
                {
                    "question_number": 11,
                    "question": "If p + 1/p = 4√2, find the value of p^3 + 1/p^3.",
                    "options": {
                        "A": "114√2",
                        "B": "216√2",
                        "C": "116√2",
                        "D": "111√2"
                    },
                    "correct_answer": "C",
                    "explanation": "p^3 + 1/p^3 = (p + 1/p)^3 - 3(p + 1/p) = (4√2)^3 - 3(4√2) = 128√2 - 12√2 = 116√2."
                },
                {
                    "question_number": 12,
                    "question": "If sin A = √3/2 and cos B = 3/5, then what will be tan A · tan B?",
                    "options": {
                        "A": "4/√3",
                        "B": "√3",
                        "C": "4/(3√3)",
                        "D": "√3/4"
                    },
                    "correct_answer": "A",
                    "explanation": "tan A = (√3/2) / √(1 - 3/4) = (√3/2) / (1/2) = √3. tan B = √(1 - 9/25) / (3/5) = (4/5) / (3/5) = 4/3. So tan A · tan B = √3 · (4/3) = 4/√3."
                },
                {
                    "question_number": 13,
                    "question": "If a - b = 3 and ab = 0, then what is the value of a^3 - b^3?",
                    "options": {
                        "A": "26",
                        "B": "27",
                        "C": "28",
                        "D": "29"
                    },
                    "correct_answer": "B",
                    "explanation": "a^3 - b^3 = (a - b)^3 + 3ab(a - b) = 3^3 + 3(0)(3) = 27 + 0 = 27."
                },
                {
                    "question_number": 14,
                    "question": "What is the inverse of function f(x) = √(4x + 9)?",
                    "options": {
                        "A": "(y^2 + 9)/4",
                        "B": "(x^2 - 9)/4",
                        "C": "(x^2 + 9)/4",
                        "D": "(y^2 - 9)/5"
                    },
                    "correct_answer": "B",
                    "explanation": "y = √(4x + 9) => y^2 = 4x + 9 => 4x = y^2 - 9 => x = (y^2 - 9)/4. Thus f^-1(x) = (x^2 - 9)/4."
                },
                {
                    "question_number": 15,
                    "question": "If log_a b = 40 and log_5 a = 4, then the value of b is:",
                    "options": {
                        "A": "5^4",
                        "B": "5^16",
                        "C": "5^160",
                        "D": "5^1600"
                    },
                    "correct_answer": "C",
                    "explanation": "log_5 a = 4 => a = 5^4. Now log_a b = 40 => b = a^40 = (5^4)^40 = 5^160."
                }
            ]
        },
        "section_d": {
            "section_title": "Section D: Higher Mathematics & Physics",
            "questions": [
                {
                    "question_number": 1,
                    "subject": "Higher Mathematics",
                    "question": "Evaluate ∫ x^2 dx",
                    "options": {
                        "A": "x^2/2 + c",
                        "B": "x^3/3 + c",
                        "C": "3x + c",
                        "D": "x/2 + c"
                    },
                    "correct_answer": "B",
                    "explanation": "∫ x^2 dx = x^3/3 + c."
                },
                {
                    "question_number": 2,
                    "subject": "Higher Mathematics",
                    "question": "Find dy/dx where y = tan(x^2 + 1).",
                    "options": {
                        "A": "2x (sec x + 1)",
                        "B": "sec^2 x + 1",
                        "C": "2x sec^2 x",
                        "D": "2x sec^2(x^2 + 1)"
                    },
                    "correct_answer": "D",
                    "explanation": "d/dx [tan(x^2 + 1)] = sec^2(x^2 + 1) · d/dx(x^2 + 1) = 2x sec^2(x^2 + 1)."
                },
                {
                    "question_number": 3,
                    "subject": "Higher Mathematics",
                    "question": "What is the value of lim_{x->∞} (3^x - 3^-x)/(3^x + 3^-x)?",
                    "options": {
                        "A": "1",
                        "B": "0",
                        "C": "-1",
                        "D": "1/3"
                    },
                    "correct_answer": "A",
                    "explanation": "Divide numerator and denominator by 3^x: lim_{x->∞} (1 - 3^(-2x)) / (1 + 3^(-2x)) = (1 - 0) / (1 + 0) = 1."
                },
                {
                    "question_number": 4,
                    "subject": "Higher Mathematics",
                    "question": "∫_-1^1 (1 / (1 + x^2)) dx = ?",
                    "options": {
                        "A": "π/2",
                        "B": "π",
                        "C": "2π",
                        "D": "none"
                    },
                    "correct_answer": "A",
                    "explanation": "[tan^-1 x]_-1^1 = tan^-1(1) - tan^-1(-1) = π/4 - (-π/4) = π/2."
                },
                {
                    "question_number": 5,
                    "subject": "Higher Mathematics",
                    "question": "If H(x) = e^(k + ln x) and H(2) = 4, then k = ?",
                    "options": {
                        "A": "ln 6",
                        "B": "ln 2",
                        "C": "-1",
                        "D": "none"
                    },
                    "correct_answer": "B",
                    "explanation": "H(x) = e^k · e^(ln x) = e^k · x. Given H(2) = 4 => e^k · 2 = 4 => e^k = 2 => k = ln 2."
                },
                {
                    "question_number": 6,
                    "subject": "Physics",
                    "question": "A force of 330N is put on a stationary object [স্থির বস্তু] of mass 33kg. How much time will it take to achieve 33 ms^-1 velocity?",
                    "options": {
                        "A": "3.1s",
                        "B": "3.2s",
                        "C": "3.3s",
                        "D": "3.4s"
                    },
                    "correct_answer": "C",
                    "explanation": "Impulse F · t = m(v - u) => 330 × t = 33(33 - 0) => 330 t = 1089 => t = 1089 / 330 = 3.3 s."
                },
                {
                    "question_number": 7,
                    "subject": "Physics",
                    "question": "An object of mass 23kg is falling from a building of height 14m. What will be its potential energy [বিভব শক্তি] after reaching the ground?",
                    "options": {
                        "A": "315.6J",
                        "B": "155.6J",
                        "C": "0J",
                        "D": "35.6J"
                    },
                    "correct_answer": "C",
                    "explanation": "At ground level height h = 0, so potential energy Ep = mgh = 23 × 9.8 × 0 = 0 J."
                },
                {
                    "question_number": 8,
                    "subject": "Physics",
                    "question": "If the potential difference [বিভব পার্থক্য] is 20V and the resistance is 10Ω then what will be the current flow?",
                    "options": {
                        "A": "2A",
                        "B": "4A",
                        "C": "6A",
                        "D": "8A"
                    },
                    "correct_answer": "A",
                    "explanation": "V = IR => I = V / R = 20V / 10Ω = 2A."
                },
                {
                    "question_number": 9,
                    "subject": "Physics",
                    "question": "What will be the work done if the angle between force and displacement [সরণ] is 0°?",
                    "options": {
                        "A": "Zero",
                        "B": "Minimum",
                        "C": "Maximum",
                        "D": "Infinite"
                    },
                    "correct_answer": "C",
                    "explanation": "Work W = F · S · cos θ. When θ = 0°, cos 0° = 1 (its maximum value), so work done is Maximum."
                },
                {
                    "question_number": 10,
                    "subject": "Physics",
                    "question": "An object of mass 65kg is moving with a velocity of 3 ms^-1. What is the value of momentum of the object?",
                    "options": {
                        "A": "13 kgms^-1",
                        "B": "15 kgms^-1",
                        "C": "18 kgms^-1",
                        "D": "195 kgms^-1"
                    },
                    "correct_answer": "D",
                    "explanation": "Momentum P = mv = 65 kg × 3 ms^-1 = 195 kgms^-1."
                }
            ]
        },
        "section_e": {
            "section_title": "Section E: Biology & Chemistry",
            "questions": [
                {
                    "question_number": 1,
                    "subject": "Biology",
                    "question": "Which vitamin helps in blood clotting?",
                    "options": {
                        "A": "Vitamin-K",
                        "B": "Vitamin-D",
                        "C": "Vitamin-C",
                        "D": "Vitamin-E"
                    },
                    "correct_answer": "A",
                    "explanation": "Vitamin K is essential for the synthesis of prothrombin and other blood clotting factors in the liver."
                },
                {
                    "question_number": 2,
                    "subject": "Biology",
                    "question": "What is the parenchyma tissue of hydathode known as?",
                    "options": {
                        "A": "Epiblema",
                        "B": "Epithem",
                        "C": "Trichome",
                        "D": "Colletars"
                    },
                    "correct_answer": "B",
                    "explanation": "The specialized, loosely arranged parenchymatous tissue with prominent intercellular spaces located beneath the hydathode pore is called epithem."
                },
                {
                    "question_number": 3,
                    "subject": "Biology",
                    "question": "Which is an example of asymmetry?",
                    "options": {
                        "A": "Volvox",
                        "B": "Aurelia",
                        "C": "Hydra",
                        "D": "Pila"
                    },
                    "correct_answer": "D",
                    "explanation": "Adult gastropods like Pila globosa (apple snail) exhibit asymmetry due to torsion during development."
                },
                {
                    "question_number": 4,
                    "subject": "Biology",
                    "question": "Where does otitis media infection occur?",
                    "options": {
                        "A": "Lung",
                        "B": "Stomach",
                        "C": "Middle ear",
                        "D": "Kidney"
                    },
                    "correct_answer": "C",
                    "explanation": "Otitis media is an infection and inflammation of the middle ear space located behind the eardrum."
                },
                {
                    "question_number": 5,
                    "subject": "Biology",
                    "question": "Which of the following is an example of disaccharides?",
                    "options": {
                        "A": "Cellulose",
                        "B": "Starch",
                        "C": "Sucrose",
                        "D": "Glycogen"
                    },
                    "correct_answer": "C",
                    "explanation": "Sucrose is a disaccharide composed of one glucose unit and one fructose unit linked by a glycosidic bond."
                },
                {
                    "question_number": 6,
                    "subject": "Chemistry",
                    "question": "Which of the following functional groups represents Aldehyde?",
                    "options": {
                        "A": "-OH",
                        "B": "-CHO",
                        "C": "-COOH",
                        "D": "-CO"
                    },
                    "correct_answer": "B",
                    "explanation": "-CHO represents the aldehyde group."
                },
                {
                    "question_number": 7,
                    "subject": "Chemistry",
                    "question": "How many electrons are there in 3f orbital?",
                    "options": {
                        "A": "6",
                        "B": "10",
                        "C": "14",
                        "D": "32"
                    },
                    "correct_answer": "C",
                    "explanation": "For any f subshell (azimuthal quantum number l = 3), maximum number of electrons = 2(2l + 1) = 2(2×3 + 1) = 14."
                },
                {
                    "question_number": 8,
                    "subject": "Chemistry",
                    "question": "The total number of d-block elements?",
                    "options": {
                        "A": "14",
                        "B": "36",
                        "C": "41",
                        "D": "28"
                    },
                    "correct_answer": "C",
                    "explanation": "There are 41 d-block elements in the modern periodic table (groups 3 to 12 across periods 4, 5, 6, and 7)."
                },
                {
                    "question_number": 9,
                    "subject": "Chemistry",
                    "question": "How many isomers of C6H4Cl2 (dichlorobenzene) are possible?",
                    "options": {
                        "A": "1",
                        "B": "2",
                        "C": "3",
                        "D": "4"
                    },
                    "correct_answer": "C",
                    "explanation": "Dichlorobenzene has 3 positional isomers: 1,2-dichlorobenzene (ortho), 1,3-dichlorobenzene (meta), and 1,4-dichlorobenzene (para)."
                },
                {
                    "question_number": 10,
                    "subject": "Chemistry",
                    "question": "What is the molarity of 10g H3PO4 in 0.5 L solution?",
                    "options": {
                        "A": "3.04M",
                        "B": "0.204M",
                        "C": "0.5M",
                        "D": "2.04M"
                    },
                    "correct_answer": "B",
                    "explanation": "Molar mass of H3PO4 = (3 × 1) + 31 + (4 × 16) = 98 g/mol. Moles n = 10 / 98 ≈ 0.102 mol. Molarity = n / V(L) = 0.102 / 0.5 = 0.204 M."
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
                    "topic": "Eid shopping in a busy marketplace at night."
                },
                {
                    "question_number": 2,
                    "type": "narrative_description",
                    "instructions": "Write a brief narration in Bangla or English about the topic below to describe in your own words.",
                    "topic": "A bazaar for Grocery shopping under the scorching heat of Dhaka."
                }
            ]
        }
    }
}

with open(r"D:\Prep404\extracted_bracu_data\tests\model_test_11.json", "w", encoding="utf-8") as f:
    json.dump(model_test_11, f, indent=2, ensure_ascii=False)
print("Saved Model Test 11 successfully!")
