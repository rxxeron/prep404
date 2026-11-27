import json
import os

model_test_08 = {
    "model_test_number": 8,
    "title": "BRAC University Admission Model Test 08",
    "source_pages": [
        "page_059.jpg",
        "page_060.jpg",
        "page_061.jpg",
        "page_062.jpg",
        "page_063.jpg",
        "page_064.jpg",
        "page_065.jpg"
    ],
    "sections": {
        "section_a": {
            "section_title": "Section A: English Language",
            "cloze_test": {
                "instructions": "Read the following text and fill in the blanks with the most suitable answer from the box below:",
                "passage": "Most people recognize cultural diversity and contend it as an (1) _______ good. Cultural diversity can be (2) _______ as the difference among individuals as well as groups involving the place of origin, age, culture, languages and physical abilities. Notably, organisations should not only pay attention to the definition of diversity in the workplace only because of its (3) _______. Therefore, the issue of cultural (4) _______ should be addressed from various angles to (5) _______ that it is understood by everyone.\n\nCultural difference can be contended as a basic component that (6) _______ from intercultural interaction. Therefore, cultural identity can be described as the (7) _______ for communications of a shared system of symbolic verbal behaviour that are significant to the group members who have a sense of (8) _______ as well as common traditions, heritage, language as well as similar norms of behaviour. For instance, during communication, different messages ranging from eye contact to turn taking are sometimes factors that lead to intercultural conflict. Therefore, feelings such as conflict, frustration, confusion as well as embarrassment are feelings displayed during rigid cultural communication. Ethnic identity, on the other hand, is a set of (9) _______ regarding one's ethnic membership.\n\nConclusively, any society should support cultural diversity to make it a more interesting place to stay. As people interact with one another, bridges (10) _______ on respect as well as trust. Thus understanding across cultures. Values should not be imposed upon open people from different cultures, and people should emulate proactive listening and accepting people with ideas that are different from their own. Ultimately, each should support the idea that everyone can make a distinct contribution to a diverse society.",
                "questions": [
                    {
                        "question_number": 1,
                        "options": {"A": "intrinsic", "B": "extrinsic", "C": "acquired", "D": "external"},
                        "correct_answer": "A",
                        "explanation": "\"Intrinsic\" means a core part of someone or something"
                    },
                    {
                        "question_number": 2,
                        "options": {"A": "vague", "B": "defined", "C": "definition", "D": "uncertainly"},
                        "correct_answer": "B",
                        "explanation": "\"Defined\" indicates the meaning behind something"
                    },
                    {
                        "question_number": 3,
                        "options": {"A": "limitations", "B": "scope", "C": "narrowness", "D": "restrictions"},
                        "correct_answer": "B",
                        "explanation": "Here, \"scope\" means the extent of what cultural diversity covers in the workplace."
                    },
                    {
                        "question_number": 4,
                        "options": {"A": "diversity", "B": "uniformity", "C": "homogeneity", "D": "consistency"},
                        "correct_answer": "A",
                        "explanation": "\"Diversity\" means a range of variety and differences"
                    },
                    {
                        "question_number": 5,
                        "options": {"A": "endanger", "B": "imperil", "C": "ensure", "D": "gamble"},
                        "correct_answer": "C",
                        "explanation": "\"Ensure\" means to confirm/make sure"
                    },
                    {
                        "question_number": 6,
                        "options": {"A": "had emerged", "B": "emerges", "C": "recedes", "D": "submerges"},
                        "correct_answer": "B",
                        "explanation": "\"Emerges\" means comes out of"
                    },
                    {
                        "question_number": 7,
                        "options": {"A": "dissociation", "B": "anonymity", "C": "identity", "D": "identification"},
                        "correct_answer": "C",
                        "explanation": "\"Identity\" means the fact of being who or what it truly is"
                    },
                    {
                        "question_number": 8,
                        "options": {"A": "exile", "B": "belonging", "C": "estrangement", "D": "dispossession"},
                        "correct_answer": "B",
                        "explanation": "\"Belonging\" here means a sense of acceptance, ownership and affinity for the place, group or belief"
                    },
                    {
                        "question_number": 9,
                        "options": {"A": "collective identity", "B": "common identity", "C": "self-ideas", "D": "eccentric"},
                        "correct_answer": "C",
                        "explanation": "\"Self ideas\" indicates an identity procured by oneself as a part of a separate group"
                    },
                    {
                        "question_number": 10,
                        "options": {"A": "are built", "B": "destroyed", "C": "unconstructed", "D": "ruined"},
                        "correct_answer": "A",
                        "explanation": "\"Bridges are built\" means a communication-based metaphorical bridge is created"
                    }
                ]
            },
            "grammar_and_vocabulary": {
                "instructions": "Read the questions carefully and answer them. Each question contains 1 mark.",
                "questions": [
                    {
                        "question_number": 11,
                        "question": "His _______ still hadn't _______ properly.",
                        "options": {
                            "A": "Heels, healed",
                            "B": "Heals, hilled",
                            "C": "Hills, heeled",
                            "D": "Heal, heels"
                        },
                        "correct_answer": "A",
                        "explanation": "Heels - the back part of a human foot; healed - cured."
                    },
                    {
                        "question_number": 12,
                        "question": "Which of the following punctuation forms is correct?",
                        "options": {
                            "A": "His decision was based on several factors the cost of the new car, its fuel efficiency, and the reviews from other buyers; but he still felt uncertain.",
                            "B": "His decision was based on several factors: the cost of the new car its fuel efficiency, and the reviews from other buyers; but he still felt uncertain.",
                            "C": "His decision was based on several factors: the cost of the new car, its fuel efficiency, and the reviews from other buyers; but he still felt uncertain.",
                            "D": "His decision was based on several factors: the cost of the new car, its fuel efficiency, and the reviews from other buyers but he still felt uncertain."
                        },
                        "correct_answer": "C",
                        "explanation": "(:) for category points (,) for separation (;) for adding two separate but related clauses"
                    },
                    {
                        "question_number": 13,
                        "question": "Which of the following statements is correct?",
                        "options": {
                            "A": "He resembles to his father",
                            "B": "The poet and novelist is dead",
                            "C": "I heard her to say so",
                            "D": "He hardly doesn't go there"
                        },
                        "correct_answer": "B",
                        "explanation": "The poet & novelist are the same person's description, so singular verb (is) is used."
                    },
                    {
                        "question_number": 14,
                        "question": "_______ news about _______ forest fires spread quickly through _______ nation.",
                        "options": {
                            "A": "The, an, the",
                            "B": "The, the, the",
                            "C": "An, the, the",
                            "D": "An, a, an"
                        },
                        "correct_answer": "B",
                        "explanation": "\"The\" is used to indicate a specific event, object, or place."
                    },
                    {
                        "question_number": 15,
                        "question": "How _______ times did you have to fail _______ make this plan successful?",
                        "options": {
                            "A": "Many, in order to",
                            "B": "Much, due to",
                            "C": "Many, for",
                            "D": "Few, in order to"
                        },
                        "correct_answer": "A",
                        "explanation": "\"Times\" is a plural count noun for which we used \"Many\". \"In order to\" is a conjunction which is used to describe the purpose, goal or intention of an action."
                    }
                ]
            },
            "reading_comprehension": {
                "passage": "Arteries of the heart blocked by plaque can reduce the flow of blood to the heart possibly resulting in heart attack or death. Plaque is actually fat and cholesterol that accumulates on the inside of the arteries. The arteries of the heart are small and can be blocked by such accumulations. There is a medical procedure that creates more space in the blocked artery by inserting and inflating a tiny balloon into the blood vessel. It is called coronary balloon angioplasty. Angioplasty means 'blood vessel repair.' When the balloon is inflated, it compresses the plaque against the wall of the artery, creating more space and improving the flow of blood.\n\nMany doctors choose this technique, because it is less invasive than bypass surgery. Yes, both involve entering the body cavity, but in bypass surgery, the chest must be opened, the ribs must be cut, and the section of diseased artery must be removed and replaced. To replace it, the patient's body is opened, once again, to acquire a healthy section of artery. Usually, this blood vessel is removed from an artery located in the calf of the leg. This means the patient now has two painful incisions that must heal at the same time. There is far more risk in such bypass surgery than in angioplasty, which involves threading a thin tube, called a catheter, into the circulatory system and working it to the damaged artery.\n\nAngioplasty may take between 30 minutes to 3 hours to complete. It begins with a distinctive dye that is injected into the bloodstream. A thin catheter is then inserted into the femoral artery of the leg, near the groyne. The doctor monitors the path of the dye using x-rays. He moves the tube through the heart and into the plaque filled artery. He inflates the balloon, creating more space, deflates the balloon, and removes the tube. It is important to note that the plaque has not been removed; it has just been compressed against the sides of the artery. Sometimes, a stent may be implanted, a tiny tube of stainless steel that is expandable when necessary. Its function is to keep the artery open.\n\nThere is good news and there is bad news. The good news is that the statistics compiled are superb. Ninety percent of all angioplasty procedures are successful. The risk of dying during an operation of this type is less than 2%. The risk of heart attack is also small: 3-5%. Yet heart surgeons do not take any risk lightly; therefore, a team of surgeons stands ready to perform bypass surgery if needed. The length of hospitalisation is only three days. The bad news is twofold. First, this procedure treats the condition but does not eradicate the cause. In 20% of the cases, there is a recurrence of plaque. Second, angioplasty is not recommended for all patients. The surgeons must consider the patient's age, physical history, how severe the blockage is, and, finally, the degree of damage to the artery before they make their determination.",
                "questions": [
                    {
                        "question_number": 16,
                        "question": "Which of the following is more intrusive than Angioplasty?",
                        "options": {
                            "A": "ESG",
                            "B": "ETT",
                            "C": "Bypass surgery",
                            "D": "Coronary ring balloon"
                        },
                        "correct_answer": "C",
                        "explanation": "Angioplasty is less invasive than Bypass surgery- mentioned in the 1st sentence of 2nd paragraph."
                    },
                    {
                        "question_number": 17,
                        "question": "Which of the following is the most suitable TITLE for this passage?",
                        "options": {
                            "A": "Coronary syndrome",
                            "B": "Heart functions disorder",
                            "C": "Coronary heart disease",
                            "D": "Atherosclerosis"
                        },
                        "correct_answer": "C",
                        "explanation": "Because the passage talks about a myriad of heart diseases, not just symptoms or functions."
                    },
                    {
                        "question_number": 18,
                        "question": "What does 'Angioplasty' mean-",
                        "options": {
                            "A": "Blood vessel blockage",
                            "B": "Functions of blood vessel",
                            "C": "Blood vessel repair",
                            "D": "Repair of artery walls"
                        },
                        "correct_answer": "C",
                        "explanation": "Mentioned in 6th sentence of 1st paragraph: 'Angioplasty means blood vessel repair.'"
                    },
                    {
                        "question_number": 19,
                        "question": "Which of the following statements is correct?",
                        "options": {
                            "A": "Angioplasty may take between 3 minutes to 30 hours to complete",
                            "B": "The risk of dying during an operation of this type is less than 3-5%",
                            "C": "A thick catheter is then inserted into the femoral artery of the leg",
                            "D": "Angioplasty is not recommended for all patients"
                        },
                        "correct_answer": "D",
                        "explanation": "Mentioned in 11th sentence of 4th paragraph: 'angioplasty is not recommended for all patients.'"
                    },
                    {
                        "question_number": 20,
                        "question": "According to the third paragraph, 'Distinctive' means?",
                        "options": {
                            "A": "Similar",
                            "B": "Identical",
                            "C": "Unique",
                            "D": "Alike"
                        },
                        "correct_answer": "C",
                        "explanation": "It is specifically uncommon, stands out (unique)."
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
                    "prompt": "\"Nobody can go back and start a new beginning, but anyone can start today and make a new ending.\" - Maria Robinson. Do you think individuals can take control of their lives at any time to create a better future, despite past challenges? Compare both sides."
                },
                {
                    "topic_number": 2,
                    "prompt": "Artificial Intelligence (AI) is rapidly advancing, with the potential to automate many tasks traditionally performed by humans. Do you believe that the increasing use of AI will create more job opportunities or lead to widespread job displacement? Discuss your perspective, providing logical arguments and examples."
                }
            ]
        },
        "section_c": {
            "section_title": "Section C: Mathematics",
            "questions": [
                {
                    "question_number": 1,
                    "question": "Find x if log_4(x/2) = 3",
                    "options": {
                        "A": "138",
                        "B": "64",
                        "C": "128",
                        "D": "125"
                    },
                    "correct_answer": "C",
                    "explanation": "log_4(x/2) = 3 => x/2 = 4^3 => x/2 = 64; So, x = 128."
                },
                {
                    "question_number": 2,
                    "question": "(2 sin 30°) / (1 - sin^2 60°) = ?",
                    "options": {
                        "A": "sec^2 60°",
                        "B": "cosec^2 30°",
                        "C": "cot^2 45°",
                        "D": "tan 290°"
                    },
                    "correct_answer": "B",
                    "explanation": "(2 × 1/2) / (1 - (√3/2)^2) = 1 / (1 - 3/4) = 1 / (1/4) = 4. Since cosec 30° = 2, cosec^2 30° = 2^2 = 4."
                },
                {
                    "question_number": 3,
                    "question": "If M = 1 + 5/2! + 5^2/2! + 5^3/3! + ....... then M is a/an -",
                    "options": {
                        "A": "rational number",
                        "B": "irrational number",
                        "C": "natural number",
                        "D": "prime number"
                    },
                    "correct_answer": "B",
                    "explanation": "e^x = 1 + x/1! + x^2/2! + x^3/3! + ... series provides irrational value for all values of x except zero (0)."
                },
                {
                    "question_number": 4,
                    "question": "Find the value of c where f(10) = 4096 · f(4) and the function is f(t) = c^t, c > 1.",
                    "options": {
                        "A": "8",
                        "B": "4",
                        "C": "16",
                        "D": "64"
                    },
                    "correct_answer": "B",
                    "explanation": "c^10 = 4096 · c^4 => c^10 / c^4 = 4096 => c^6 = 4096 => c = ⁶√4096 = 4."
                },
                {
                    "question_number": 5,
                    "question": "If x^2 - 3x + 1 = 0, then the value of x^3 + 1/x^3 = ?",
                    "options": {
                        "A": "16",
                        "B": "17",
                        "C": "18",
                        "D": "19"
                    },
                    "correct_answer": "C",
                    "explanation": "x^2 - 3x + 1 = 0 => x^2 + 1 = 3x => x + 1/x = 3. Now, x^3 + 1/x^3 = (x + 1/x)^3 - 3 · x · (1/x)(x + 1/x) = 3^3 - 3(3) = 27 - 9 = 18."
                },
                {
                    "question_number": 6,
                    "question": "If f(x) = x^2 + 5 and g(x) = 3x + 2 are real function, then (fog)(x) is -",
                    "options": {
                        "A": "9x^2 - 12x + 9",
                        "B": "9x^2 + 12x - 9",
                        "C": "9x^2 - 12x - 9",
                        "D": "9x^2 + 12x + 9"
                    },
                    "correct_answer": "D",
                    "explanation": "(fog)(x) = f(g(x)) = (3x + 2)^2 + 5 = 9x^2 + 12x + 4 + 5 = 9x^2 + 12x + 9."
                },
                {
                    "question_number": 7,
                    "question": "Radius of the circle is 3R. What's the area of the square?",
                    "diagram_description": "Square inscribed inside a circle of radius 3R.",
                    "options": {
                        "A": "9/2 R^2",
                        "B": "R^2",
                        "C": "9R^2",
                        "D": "18R^2"
                    },
                    "correct_answer": "D",
                    "explanation": "Diagonal of square = 2 × radius = 2 × 3R = 6R. Side of square a = diagonal / √2 = 6R / √2 = 3√2 R. Area = a^2 = (3√2 R)^2 = 18R^2."
                },
                {
                    "question_number": 8,
                    "question": "If the sides of a triangle are 9, 10 and 10.5 units, then what type of triangle is it?",
                    "options": {
                        "A": "obese",
                        "B": "right",
                        "C": "acute",
                        "D": "none"
                    },
                    "correct_answer": "C",
                    "explanation": "9^2 + 10^2 = 81 + 100 = 181; 10.5^2 = 110.25. Since 9^2 + 10^2 > 10.5^2, the square of the longest side is less than the sum of squares of the other two sides. Hence, the triangle is acute."
                },
                {
                    "question_number": 9,
                    "question": "What is the equation of the parallel line of 2x - 3y + 11 = 0 that passes through the origin?",
                    "options": {
                        "A": "2x - 3y = 0",
                        "B": "3x + 2y = 0",
                        "C": "3x - 2y = 0",
                        "D": "none"
                    },
                    "correct_answer": "A",
                    "explanation": "Parallel line of 2x - 3y + 11 = 0 has the form 2x - 3y + k = 0. Passing through origin (0, 0): 2(0) - 3(0) + k = 0 => k = 0. Equation is 2x - 3y = 0."
                },
                {
                    "question_number": 10,
                    "question": "sin(12π + π/6) and cos(π/6) are -",
                    "options": {
                        "A": "Different",
                        "B": "Same but opposite sign",
                        "C": "Similar",
                        "D": "none"
                    },
                    "correct_answer": "A",
                    "explanation": "sin(12π + π/6) = sin(π/6) = 1/2, while cos(π/6) = √3/2. Since 1/2 ≠ √3/2, they are Different."
                },
                {
                    "question_number": 11,
                    "question": "If p + 1/p = 2 then what is the value of p^21 + 1/p^25 = ?",
                    "options": {
                        "A": "1",
                        "B": "2",
                        "C": "3",
                        "D": "4"
                    },
                    "correct_answer": "B",
                    "explanation": "p + 1/p = 2 => p^2 - 2p + 1 = 0 => (p - 1)^2 = 0 => p = 1. Therefore, p^21 + 1/p^25 = 1^21 + 1/1^25 = 1 + 1 = 2."
                },
                {
                    "question_number": 12,
                    "question": "What is the circumference [পরিধি] of a circle whose area is 3π^3?",
                    "options": {
                        "A": "23π",
                        "B": "2π",
                        "C": "π^2",
                        "D": "2√3 π^2"
                    },
                    "correct_answer": "D",
                    "explanation": "Area = πr^2 = 3π^3 => r^2 = 3π^2 => r = √3 π. Circumference C = 2πr = 2π(√3 π) = 2√3 π^2."
                },
                {
                    "question_number": 13,
                    "question": "What is the range of the function f(x) = 5x + 7?",
                    "options": {
                        "A": "(7, 10)",
                        "B": "R - {7, 10}",
                        "C": "R",
                        "D": "None"
                    },
                    "correct_answer": "C",
                    "explanation": "A linear polynomial function with non-zero slope has domain R and range R."
                },
                {
                    "question_number": 14,
                    "question": "Which of the following is not an example of a proper subset of set {a, b, c}?",
                    "options": {
                        "A": "{a, b}",
                        "B": "{a, b, c}",
                        "C": "{}",
                        "D": "{a, c}"
                    },
                    "correct_answer": "B",
                    "explanation": "A proper subset cannot be equal to the set itself. {a, b, c} contains all elements and is equal to the original set, so it is an improper subset."
                },
                {
                    "question_number": 15,
                    "question": "If p > q and r < 0 determine [নির্ণয় করো] the correct answer.",
                    "options": {
                        "A": "p/r > q/r",
                        "B": "p/r < q/r",
                        "C": "p/r = q/r",
                        "D": "pr = qr"
                    },
                    "correct_answer": "B",
                    "explanation": "Dividing both sides of an inequality by a negative number changes the inequality direction. Since p > q and r < 0, p/r < q/r."
                }
            ]
        },
        "section_d": {
            "section_title": "Section D: Higher Mathematics & Physics",
            "questions": [
                {
                    "question_number": 1,
                    "subject": "Higher Mathematics",
                    "question": "Find the determinant of [1 -3; -9 4]",
                    "options": {
                        "A": "-22",
                        "B": "13",
                        "C": "-23",
                        "D": "15"
                    },
                    "correct_answer": "C",
                    "explanation": "Determinant = (1)(4) - (-3)(-9) = 4 - 27 = -23."
                },
                {
                    "question_number": 2,
                    "subject": "Higher Mathematics",
                    "question": "What is the value of d/dx [sin(ln x)]?",
                    "options": {
                        "A": "cos(ln x) / ln x",
                        "B": "e^x",
                        "C": "cos(ln x) / x",
                        "D": "0"
                    },
                    "correct_answer": "C",
                    "explanation": "Using chain rule: d/dx [sin(ln x)] = cos(ln x) · d/dx(ln x) = cos(ln x) · (1/x) = cos(ln x) / x."
                },
                {
                    "question_number": 3,
                    "subject": "Higher Mathematics",
                    "question": "What is the value of lim_{x->∞} (x^2 + 3x) / (2x^2 - 5)?",
                    "options": {
                        "A": "1/2",
                        "B": "1/3",
                        "C": "4",
                        "D": "2"
                    },
                    "correct_answer": "A",
                    "explanation": "Divide numerator and denominator by x^2: lim_{x->∞} (1 + 3/x) / (2 - 5/x^2) = (1 + 0)/(2 - 0) = 1/2."
                },
                {
                    "question_number": 4,
                    "subject": "Higher Mathematics",
                    "question": "∫_0^4 √x dx = ?",
                    "options": {
                        "A": "6√3 / 3",
                        "B": "8√3 / 2",
                        "C": "8√2 / 9",
                        "D": "16/3"
                    },
                    "correct_answer": "D",
                    "explanation": "∫_0^4 x^(1/2) dx = [x^(3/2) / (3/2)]_0^4 = (2/3)[4^(3/2) - 0] = (2/3)(8) = 16/3."
                },
                {
                    "question_number": 5,
                    "subject": "Higher Mathematics",
                    "question": "What is the domain of the function f(x) = √(x - 2)?",
                    "options": {
                        "A": "(-2, ∞)",
                        "B": "(2, ∞)",
                        "C": "[2, ∞]",
                        "D": "[2, ∞)"
                    },
                    "correct_answer": "D",
                    "explanation": "For real values, expression under square root must be non-negative: x - 2 ≥ 0 => x ≥ 2. Domain is [2, ∞)."
                },
                {
                    "question_number": 6,
                    "subject": "Physics",
                    "question": "An object of mass 23 grams is moving with a velocity of 6 ms^-1. What is the value of momentum [ভরবেগ] of the object?",
                    "options": {
                        "A": "0.138 kgms^-1",
                        "B": "0.238 kgms^-1",
                        "C": "0.138 kgms^-2",
                        "D": "0.138 kgms^-3"
                    },
                    "correct_answer": "A",
                    "explanation": "Momentum P = mv = (23 / 1000 kg) × 6 ms^-1 = 0.138 kgms^-1."
                },
                {
                    "question_number": 7,
                    "subject": "Physics",
                    "question": "If P = 120N and Q = 200N forces are inclined at an angle 70° then find the resultant force.",
                    "options": {
                        "A": "266.114",
                        "B": "166.114",
                        "C": "260.78",
                        "D": "267"
                    },
                    "correct_answer": "A",
                    "explanation": "R = √(P^2 + Q^2 + 2PQ cos θ) = √(120^2 + 200^2 + 2(120)(200) cos 70°) = √(14400 + 40000 + 48000 × 0.34202) = √(54400 + 16416.96) = √70816.96 ≈ 266.114 N."
                },
                {
                    "question_number": 8,
                    "subject": "Physics",
                    "question": "If a car is traveling at 50 km/h and then speeds up to 100 km/h, how does its kinetic energy [গতিশক্তি] change?",
                    "options": {
                        "A": "It stays the same",
                        "B": "It decreases",
                        "C": "It increases by a factor of 2",
                        "D": "It increases by a factor of 4"
                    },
                    "correct_answer": "D",
                    "explanation": "Kinetic energy Ek ∝ v^2. Since velocity doubles (from 50 to 100 km/h), Ek increases by a factor of 2^2 = 4."
                },
                {
                    "question_number": 9,
                    "subject": "Physics",
                    "question": "An electric iron generates 340W power at current flow [বিদ্যুৎ প্রবাহ] 7A. What is the value of the iron's resistance [রোধ]?",
                    "options": {
                        "A": "1.9Ω",
                        "B": "2.9Ω",
                        "C": "4.9Ω",
                        "D": "6.9Ω"
                    },
                    "correct_answer": "D",
                    "explanation": "P = I^2 R => R = P / I^2 = 340 / (7^2) = 340 / 49 ≈ 6.94Ω ≈ 6.9Ω."
                },
                {
                    "question_number": 10,
                    "subject": "Physics",
                    "question": "If the radius of mars is 3389.5 km then what will be its escape velocity [মুক্তিবেগ]?",
                    "options": {
                        "A": "150.71 ms^-1",
                        "B": "850.71 ms^-1",
                        "C": "8150.71 ms^-1",
                        "D": "88150.71 ms^-1"
                    },
                    "correct_answer": "C",
                    "explanation": "Escape velocity ve = √(2gR) = √(2 × 9.8 × 3389.5 × 10^3) ≈ 8150.71 ms^-1."
                }
            ]
        },
        "section_e": {
            "section_title": "Section E: Biology & Chemistry",
            "questions": [
                {
                    "question_number": 1,
                    "subject": "Biology",
                    "question": "What is a plant cell membrane made of?",
                    "options": {
                        "A": "Chitin",
                        "B": "Lipoprotein",
                        "C": "Lignin",
                        "D": "Suberin"
                    },
                    "correct_answer": "B",
                    "explanation": "Like all biological membranes, the plant cell membrane (plasma membrane) is composed of a phospholipid bilayer with associated proteins (lipoprotein)."
                },
                {
                    "question_number": 2,
                    "subject": "Biology",
                    "question": "Metakinesis occurs in-",
                    "options": {
                        "A": "Leptotene",
                        "B": "Metaphase",
                        "C": "Anaphase",
                        "D": "Prophase"
                    },
                    "correct_answer": "B",
                    "explanation": "Metakinesis (the movement of chromosomes to the equatorial plate) occurs during Metaphase."
                },
                {
                    "question_number": 3,
                    "subject": "Biology",
                    "question": "Which one is not the part of the first line of defense?",
                    "options": {
                        "A": "Skin",
                        "B": "Cilia",
                        "C": "Cerumen",
                        "D": "Phagocytes"
                    },
                    "correct_answer": "D",
                    "explanation": "Phagocytes (macrophages, neutrophils) are part of the second line of defense (cellular innate immunity), while skin, cilia, and cerumen are mechanical/chemical barriers of the first line of defense."
                },
                {
                    "question_number": 4,
                    "subject": "Biology",
                    "question": "The pH value of blood in the human body under normal conditions-",
                    "options": {
                        "A": "7.00",
                        "B": "7.40",
                        "C": "7.80",
                        "D": "7.04"
                    },
                    "correct_answer": "B",
                    "explanation": "Normal physiological pH of arterial human blood is tightly maintained around 7.35 - 7.45, with mean approximately 7.40."
                },
                {
                    "question_number": 5,
                    "subject": "Biology",
                    "question": "Which is not a paranasal sinus?",
                    "options": {
                        "A": "Frontal Sinus",
                        "B": "Maxillary Sinus",
                        "C": "Sphenoidal Sinus",
                        "D": "Occipital Sinus"
                    },
                    "correct_answer": "D",
                    "explanation": "The four paranasal sinuses are frontal, maxillary, ethmoidal, and sphenoidal. There is no occipital sinus among paranasal air sinuses."
                },
                {
                    "question_number": 6,
                    "subject": "Chemistry",
                    "question": "What is the maximum electron capacity of an orbit?",
                    "options": {
                        "A": "3n^2",
                        "B": "4n^2",
                        "C": "2n^2",
                        "D": "n^2"
                    },
                    "correct_answer": "C",
                    "explanation": "According to the Bohr-Bury scheme, the maximum number of electrons in an orbit (principal energy level n) is 2n^2."
                },
                {
                    "question_number": 7,
                    "subject": "Chemistry",
                    "question": "What is the number of neutrons of ⁵⁵₂₅Mn²⁺?",
                    "options": {
                        "A": "25",
                        "B": "30",
                        "C": "55",
                        "D": "23"
                    },
                    "correct_answer": "B",
                    "explanation": "Number of neutrons = Mass number (A) - Atomic number (Z) = 55 - 25 = 30. (Ionization affects electrons, not neutrons)."
                },
                {
                    "question_number": 8,
                    "subject": "Chemistry",
                    "question": "What is the product of Haber-Bosch process in industries?",
                    "options": {
                        "A": "NH3",
                        "B": "HNO3",
                        "C": "SO3",
                        "D": "H2SO4"
                    },
                    "correct_answer": "A",
                    "explanation": "The Haber-Bosch process combines atmospheric nitrogen with hydrogen to produce ammonia (NH3): N2 + 3H2 ⇌ 2NH3."
                },
                {
                    "question_number": 9,
                    "subject": "Chemistry",
                    "question": "Which of the following element's molar mass is not correct?",
                    "options": {
                        "A": "Helium (4)",
                        "B": "Sodium (23)",
                        "C": "Iron (60)",
                        "D": "Sulfur (32)"
                    },
                    "correct_answer": "C",
                    "explanation": "The standard atomic weight/molar mass of Iron (Fe) is approximately 55.85 g/mol (~56 g/mol), not 60."
                },
                {
                    "question_number": 10,
                    "subject": "Chemistry",
                    "question": "R - COONa + NaOH(CaO) -> R - H (alkane) + Na2CO3(CaO). What reaction is this?",
                    "options": {
                        "A": "Decarboxylation reaction",
                        "B": "Wurtz Fitting reaction",
                        "C": "Addition Reaction",
                        "D": "Wurtz Reaction"
                    },
                    "correct_answer": "A",
                    "explanation": "Heating sodium salt of a carboxylic acid with soda lime (NaOH + CaO) removes a carboxyl group as sodium carbonate, yielding an alkane with one less carbon. This is a decarboxylation reaction."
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
                    "topic": "A stormy beachside."
                },
                {
                    "question_number": 2,
                    "type": "narrative_description",
                    "instructions": "Write a brief narration in Bangla or English about the topic below to describe in your own words.",
                    "topic": "A rickshaw ride in Dhaka city."
                }
            ]
        }
    }
}

with open(r"D:\Prep404\extracted_bracu_data\tests\model_test_08.json", "w", encoding="utf-8") as f:
    json.dump(model_test_08, f, indent=2, ensure_ascii=False)
print("Saved Model Test 08 successfully!")
