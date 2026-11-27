import json
import os

model_test_31 = {
    "model_test_number": 31,
    "title": "BRAC University Admission Model Test 31",
    "source_pages": [
        "page_237.jpg",
        "page_238.jpg",
        "page_239.jpg",
        "page_240.jpg",
        "page_241.jpg",
        "page_242.jpg",
        "page_243.jpg",
        "page_244.jpg",
        "page_245.jpg"
    ],
    "sections": {
        "section_a": {
            "section_title": "Section A: English Language",
            "cloze_test": {
                "instructions": "Read the following text and fill in the blanks with the most suitable answer from the box below:",
                "passage": "Education is the most significant tool in eliminating (1) ______ and unemployment. Moreover, it enhances the commercial scenario and benefits the country overall. So, the higher the level of education in a country, the better the (2) ______ of development are.\n\n(3) ______ this education also benefits an individual in various ways. It helps a person make a better and more informed decision with the use of their (4) ______. This increases the success rate of a person in life. Subsequently, education is also responsible for (5) ______ an enhanced lifestyle. It gives you career (6) ______, that can increase your quality of life.\n\nSimilarly, education also helps in making a person independent. When one is educated (7) ______, they won't have to depend on anyone else for their livelihood. They will be self-sufficient to earn for (8) ______ and lead a good life. Above all, education also (9) ______ the self-confidence of a person and makes them certain of things in life. When we talk from the country's viewpoint, even then, education plays a (10) ______ role. Educated people vote for the better candidate of the country. This ensures the development and growth of a nation.",
                "questions": [
                    {
                        "question_number": 1,
                        "options": {
                            "A": "Happiness",
                            "B": "Poverty",
                            "C": "Joy",
                            "D": "Wealth"
                        },
                        "correct_answer": "B",
                        "explanation": "'Poverty' is used here as it has a negative tone, which matches the concept of 'unemployment.'"
                    },
                    {
                        "question_number": 2,
                        "options": {
                            "A": "Fears",
                            "B": "Hazards",
                            "C": "Chances",
                            "D": "Coincidences"
                        },
                        "correct_answer": "C",
                        "explanation": "Chances - the possibility of something happening."
                    },
                    {
                        "question_number": 3,
                        "options": {
                            "A": "In addition",
                            "B": "On the contrary",
                            "C": "But",
                            "D": "Mostly"
                        },
                        "correct_answer": "A",
                        "explanation": "In addition - it is a phrase that serves to add information."
                    },
                    {
                        "question_number": 4,
                        "options": {
                            "A": "Cowardice",
                            "B": "Valour",
                            "C": "Emotion",
                            "D": "Knowledge"
                        },
                        "correct_answer": "D",
                        "explanation": "Knowledge - facts, information, and skills acquired through education."
                    },
                    {
                        "question_number": 5,
                        "options": {
                            "A": "Tarnishing",
                            "B": "Providing",
                            "C": "Abiding",
                            "D": "Branding"
                        },
                        "correct_answer": "B",
                        "explanation": "Providing - make available."
                    },
                    {
                        "question_number": 6,
                        "options": {
                            "A": "Opportunities",
                            "B": "Disadvantages",
                            "C": "Stagnant",
                            "D": "Brevity"
                        },
                        "correct_answer": "A",
                        "explanation": "Opportunities - a chance for employment."
                    },
                    {
                        "question_number": 7,
                        "options": {
                            "A": "Less",
                            "B": "Enough",
                            "C": "More",
                            "D": "Sufficient"
                        },
                        "correct_answer": "B",
                        "explanation": "Enough - sufficient to the extent; used as an adverb here."
                    },
                    {
                        "question_number": 8,
                        "options": {
                            "A": "Them",
                            "B": "Themself",
                            "C": "Themselves",
                            "D": "They"
                        },
                        "correct_answer": "C",
                        "explanation": "Themselves - used since the subject 'they' is plural."
                    },
                    {
                        "question_number": 9,
                        "options": {
                            "A": "Damages",
                            "B": "Lessen",
                            "C": "Enhances",
                            "D": "Explores"
                        },
                        "correct_answer": "C",
                        "explanation": "Enhances - increases, boosts."
                    },
                    {
                        "question_number": 10,
                        "options": {
                            "A": "Negligible",
                            "B": "Trivial",
                            "C": "Small",
                            "D": "Significant"
                        },
                        "correct_answer": "D",
                        "explanation": "Significant - noteworthy, important; appropriate in the context of the sentence."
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
                            "A": "He had only one option left: to confess the truth to the authorities; however, he feared the consequences of his actions might destroy his career.",
                            "B": "He had only one option left: to confess the truth to the authorities; however, he feared the consequences of his actions might destroy his career",
                            "C": "He had only one option left to confess the truth to the authorities; however he feared the consequences of his actions might destroy his career.",
                            "D": "He had only one option left to confess the truth to the authorities however he feared the consequences of his actions might destroy his career."
                        },
                        "correct_answer": "A",
                        "explanation": "A colon is used to introduce the explanation, a semicolon joins two independent clauses, and a comma is appropriate after \"however.\""
                    },
                    {
                        "question_number": 12,
                        "question": "During our visit to the historical ______, we were astonished at the ______ of the ancient structures.",
                        "options": {
                            "A": "Sight, site",
                            "B": "Site, sight",
                            "C": "Cite, sight",
                            "D": "Site, cite"
                        },
                        "correct_answer": "B",
                        "explanation": "Site - A place or location; Sight - something that you see."
                    },
                    {
                        "question_number": 13,
                        "question": "______ going to rearrange ______ room so that ______ can be more space.",
                        "options": {
                            "A": "They're, their, there",
                            "B": "Their, there, they're",
                            "C": "There, their, they're",
                            "D": "Theyre, their, there"
                        },
                        "correct_answer": "A",
                        "explanation": "They're - they are; Their - belonging to them; There - at a place."
                    },
                    {
                        "question_number": 14,
                        "question": "I saw ______ elk whose antlers were stuck between ______ branches of a tree.",
                        "options": {
                            "A": "A, an",
                            "B": "The, a",
                            "C": "An, a",
                            "D": "An, the"
                        },
                        "correct_answer": "D",
                        "explanation": "\"An\" is used before words that start with vowels, and \"the\" is used to indicate the specific branches of a tree."
                    },
                    {
                        "question_number": 15,
                        "question": "The fight ______ the two political parties and ______ their supporters reached boiling point today.",
                        "options": {
                            "A": "Among, between",
                            "B": "With, between",
                            "C": "Between, among",
                            "D": "All, between"
                        },
                        "correct_answer": "C",
                        "explanation": "Between - refers to two entities; Among - refers to more than two entities."
                    }
                ]
            },
            "reading_comprehension": {
                "passage": "Every year, during the rainy season, the mountain gorillas of Central Africa migrate to the foothills and lower slopes of the Virunga Mountains to graze on bamboo. For the 650 or so that remain in the wild, it's a vital food source. Although there are almost 150 types of plants, as well as various insects and other invertebrates, bamboo accounts for up to 90 percent of their diet at this time of year.\n\nWithout bamboo, says Ian Redmond, chairman of the Ape Alliance, their chances of survival would be reduced significantly. Gorillas aren't the only locals keen on bamboo. For the people who live close to the Virungas, it's a valuable and versatile raw material used for building houses and making household items such as mats and baskets. But in the past 100 years, resources have come under increasing pressure as populations have exploded and large bamboo forest areas have been cleared to make way for farms and commercial plantations.\n\nSadly, this isn't an isolated story. The ranges of many bamboo species appear to be shrinking, endangering the people and animals that depend upon them all over the world. But despite bamboo's importance, we know surprisingly little about it. A recent report published by the UN Environment Programme (UNEP) and the International Network for Bamboo and Rattan (INBAR) has revealed how profound our ignorance of global bamboo resources is, particularly concerning conservation.\n\nThere are almost 1,600 recognized species of bamboo. Still, the report concentrated on the 1,200 or so woody varieties distinguished by the strong stems, or culms, that most people associate with this versatile plant. Of these, only 38 'priority species identified for their commercial value have been the subject of any real scientific research, and this has focused mostly on matters relating to their viability as a commodity. This problem isn't confined to bamboo. Compared to the work carried out on animals, the science of assessing the conservation status of plants is still in its infancy.\n\nBamboo is a type of grass. It comes in a wide variety of forms, ranging in height from 30 centimeters to more than 40 meters. It is also the world's fastest-growing woody plant; some species can grow more than a meter in a day. Bamboo's ecological role extends beyond providing food and habitat for animals. Bamboo tends to grow in stands made up of groups of individual plants that grow from root systems known as rhizomes. Its extensive rhizome systems, which tie in the top layers of the soil, are crucial in preventing soil erosion.",
                "questions": [
                    {
                        "question_number": 16,
                        "question": "What is the best definition of the word \"versatile\" as featured in the second paragraph?",
                        "options": {
                            "A": "Able to be used for many different purposes.",
                            "B": "Able to shine brightly in the day.",
                            "C": "Able to be calm and composed.",
                            "D": "Able to be good at only a single thing."
                        },
                        "correct_answer": "A",
                        "explanation": "Versatile - adaptable, flexible, resourceful etc."
                    },
                    {
                        "question_number": 17,
                        "question": "What would be the most fitting title to reflect the author's primary intent behind this text?",
                        "options": {
                            "A": "Bamboo: A Diet of Mountain Gorillas",
                            "B": "The Root Systems of Bamboos",
                            "C": "Bamboo: A Versatile Plant at Risk",
                            "D": "The Commercial Use of Bamboo"
                        },
                        "correct_answer": "C",
                        "explanation": "The passage talks about various uses of bamboo and how this plant is not being preserved properly."
                    },
                    {
                        "question_number": 18,
                        "question": "Which of the following statements is not true?",
                        "options": {
                            "A": "Bamboo is a type of grass.",
                            "B": "Bamboo plays a role in accelerating soil erosion.",
                            "C": "Bamboo is the world's fastest-growing woody plant.",
                            "D": "Root systems of bamboo are known as Rhizome."
                        },
                        "correct_answer": "B",
                        "explanation": "It can be understood from the last line of the passage."
                    },
                    {
                        "question_number": 19,
                        "question": "Which best captures the central theme of the third paragraph?",
                        "options": {
                            "A": "Bamboo is a significant food source for wild animals.",
                            "B": "Bamboos are used as raw materials for building houses.",
                            "C": "Bamboo is a beneficial and versatile plant.",
                            "D": "There is little knowledge about the preservation of bamboo."
                        },
                        "correct_answer": "D",
                        "explanation": "Mentioned in 3rd paragraph, 3rd sentence."
                    },
                    {
                        "question_number": 20,
                        "question": "Which statement is the author most likely to agree with?",
                        "options": {
                            "A": "The uses of bamboo are limited.",
                            "B": "There are many other plants like bamboo.",
                            "C": "Little progress has been made in the conservation of bamboo.",
                            "D": "Bamboo cannot be used as a food source for animals."
                        },
                        "correct_answer": "C",
                        "explanation": "It can be understood from the last paragraph."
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
                    "prompt": "If the pursuit of truth requires doubt, can we ever be certain that what we know is true — or does certainty itself become the greatest obstacle to truth?"
                },
                {
                    "topic_number": 2,
                    "prompt": "\"The only thing we have to fear is fear itself.\" - Franklin D. Roosevelt. Do you agree with the quote? Explain your opinion on this with proper reasoning."
                }
            ]
        },
        "section_c": {
            "section_title": "Section C: Mathematics",
            "questions": [
                {
                    "question_number": 1,
                    "question": "Corresponding sides of two similar triangles are in the ratio of 2:3. If the area of the small triangle is 48 sq.cm, then the area of large triangle is: [দুটি অনুরূপ ত্রিভুজের সংশ্লিষ্ট বাহু 2:3 অনুপাতে। যদি ছোট ত্রিভুজের ক্ষেত্রফল 48 বর্গ সেমি হয়, তাহলে বড় ত্রিভুজের ক্ষেত্রফল হল:]",
                    "options": {
                        "A": "230 sq.cm.",
                        "B": "106 sq.cm",
                        "C": "107 sq.cm.",
                        "D": "108 sq.cm"
                    },
                    "correct_answer": "D",
                    "explanation": "Let A1 and A2 are areas of the small and large triangle. Then, A2/A1 = (side of large triangle)² / (side of small triangle)² ⇒ A2/48 = (3/2)² ⇒ A2 = 108 sq.cm"
                },
                {
                    "question_number": 2,
                    "question": "Which of the following is a prime number? [নিচের কোনটি মৌলিক সংখ্যা]",
                    "options": {
                        "A": "9",
                        "B": "17",
                        "C": "69",
                        "D": "25"
                    },
                    "correct_answer": "B",
                    "explanation": "A prime number is a positive integer greater than 1 that has no positive divisors other than 1 and itself. 17 is a prime number because it is only divisible by 1 and 17."
                },
                {
                    "question_number": 3,
                    "question": "The diagonals of a rhombus are 16 cm and 12 cm, in length. The side of the rhombus in length is: [একটি রম্বসের কর্ণদৈর্ঘ্য 16 সেমি এবং 12 সেমি। রম্বসের দৈর্ঘ্য হল:]",
                    "options": {
                        "A": "20 cm",
                        "B": "8 cm",
                        "C": "10 cm",
                        "D": "9 cm"
                    },
                    "correct_answer": "C",
                    "explanation": "Here, half of the diagonals of a rhombus are the sides of the triangle and side of the rhombus is the hypotenuse. By Pythagoras theorem, (16/2)² + (12/2)² = side² ⇒ 8² + 6² = side² ⇒ 64 + 36 = side² ⇒ side = 10 cm"
                },
                {
                    "question_number": 4,
                    "question": "If the first term in an arithmetic series is 16 and the common difference is -3, what is the 12th term in the series? [একটি সমান্তর ধারায় প্রথম পদটি যদি 16 হয় এবং এদের সাধারণ পার্থক্য -3 হয় তাহলে 12 তম পদটি কি?]",
                    "options": {
                        "A": "14",
                        "B": "-14",
                        "C": "17",
                        "D": "-17"
                    },
                    "correct_answer": "D",
                    "explanation": "1st term, a = 16; common difference, d = -3; n = 12. Nth term = a + (n-1)d; 12th term = 16 + (12-1)(-3) = -17"
                },
                {
                    "question_number": 5,
                    "question": "If log_a b . log_b d . log_d a = 1, then which one of the following is true?",
                    "options": {
                        "A": "b = c",
                        "B": "a = d",
                        "C": "d = k",
                        "D": "None"
                    },
                    "correct_answer": "C",
                    "explanation": "Option test. From c, LHS = log_a b . log_b d . log_d a = log_a b . log_b a = log_a a = 1 = RHS."
                },
                {
                    "question_number": 6,
                    "question": "81^(2x+9) = 9^(5x+20), then x = ?",
                    "options": {
                        "A": "-2",
                        "B": "0",
                        "C": "1",
                        "D": "None"
                    },
                    "correct_answer": "A",
                    "explanation": "81^(2x+9) = 9^(5x+20) ⇒ 9^(4x+18) = 9^(5x+20) ⇒ 4x + 18 = 5x + 20 ⇒ x = -2."
                },
                {
                    "question_number": 7,
                    "question": "The angle of elevation of the top of a building from a point on the ground, which is 30 m away from the foot of the building, is 30°. The height of the building is: [বিল্ডিংয়ের পাদদেশ থেকে 30 মিটার দূরে অবস্থিত মাটির একটি বিন্দু থেকে একটি বিল্ডিংয়ের শীর্ষের উন্নতি কোণ 30°। ভবনের উচ্চতা হল -]",
                    "options": {
                        "A": "10 m",
                        "B": "30/√3 m",
                        "C": "√3/10 m",
                        "D": "30 m"
                    },
                    "correct_answer": "B",
                    "explanation": "Say x is the height of the building. A is a point 30m away from the foot of the building. Here, height is the perpendicular and distance between point A and foot of building is the base. The angle of elevation formed is 30°. Hence, tan 30° = perpendicular / base = x / 30 ⇒ 1/√3 = x / 30 ⇒ x = 30/√3."
                },
                {
                    "question_number": 8,
                    "question": "If a + 1/a = 5, then a⁴ + 1/a⁴ = ?",
                    "options": {
                        "A": "527",
                        "B": "523",
                        "C": "481",
                        "D": "483"
                    },
                    "correct_answer": "A",
                    "explanation": "a + 1/a = 5 ⇒ (a + 1/a)² = 5² ⇒ a² + 1/a² + 2 × a × 1/a = 25 ⇒ a² + 1/a² = 23. Again, a² + 1/a² = 23 ⇒ (a² + 1/a²)² = 23² ⇒ a⁴ + 1/a⁴ + 2 × a² × 1/a² = 529 ⇒ a⁴ + 1/a⁴ = 527."
                },
                {
                    "question_number": 9,
                    "question": "In ΔABC, right-angled triangle (সমকোণী ত্রিভুজ) at B, AB = 24 cm, BC = 7 cm. The value of tanC is:",
                    "options": {
                        "A": "12/7",
                        "B": "24/7",
                        "C": "20/7",
                        "D": "7/24"
                    },
                    "correct_answer": "B",
                    "explanation": "AB = 24 cm and BC = 7 cm; tan C = opposite side / adjacent side = AB / BC = 24/7."
                },
                {
                    "question_number": 10,
                    "question": "1² + 2² + 3² + ... + 60² = S, What is the value of S?",
                    "options": {
                        "A": "80640",
                        "B": "72650",
                        "C": "73810",
                        "D": "25200"
                    },
                    "correct_answer": "C",
                    "explanation": "1² + 2² + 3² + ... + n² = n(n+1)(2n+1)/6 = 60(60+1)(2×60+1)/6 = 73810."
                },
                {
                    "question_number": 11,
                    "question": "tan33° . tan30° . tan56° . tan57° . tan34° = ?",
                    "options": {
                        "A": "undefined",
                        "B": "√3",
                        "C": "1/√3",
                        "D": "1"
                    },
                    "correct_answer": "C",
                    "explanation": "(tan 33° × tan 57°) . tan 30° . (tan 34° × tan 56°) = 1 . tan 30° . 1 [tan θ . tan(90° - θ) = 1] = 1/√3."
                },
                {
                    "question_number": 12,
                    "question": "Which one is not a proper subset of A = {a, m, b, g}?",
                    "options": {
                        "A": "{a, b}",
                        "B": "{a, m, b, g}",
                        "C": "{m, g}",
                        "D": "{}"
                    },
                    "correct_answer": "B",
                    "explanation": "A proper subset will have at least one element less than the given set. So, {a, m, b, g} is not a proper subset."
                },
                {
                    "question_number": 13,
                    "question": "Which one of the following is a graph of f(x), where f(x) = -x?",
                    "options": {
                        "A": "A line passing through the origin with positive slope",
                        "B": "A line passing through the origin with negative slope (quadrants II and IV)",
                        "C": "A line not passing through origin",
                        "D": "A vertical line"
                    },
                    "correct_answer": "B",
                    "explanation": "Let, y = -x. So, Slope = -1, y-intercept: (0, 0) and, f(0) = 0, f(1) = -1, f(-1) = 1. Therefore, graph of the function is a straight line through the origin passing through the second and fourth quadrants."
                },
                {
                    "question_number": 14,
                    "question": "If area of the triangle is 225 unit. Then what is the area of the circle? (Here, AC = diameter & AB = BC)",
                    "options": {
                        "A": "225π",
                        "B": "15π",
                        "C": "125π",
                        "D": "175π"
                    },
                    "correct_answer": "A",
                    "explanation": "ΔABC is an isosceles right triangle. Let, AB = BC = p. So, AC = p√2, radius = p√2 / 2 = p / √2. Area = 1/2 × p × p = 1/2 p² = 225 ⇒ p = 15√2. Radius = 15. Area of the circle = πr² = π × 15² = 225π."
                },
                {
                    "question_number": 15,
                    "question": "If a² + b² + c² = 5, ab + bc + ca = 2, find the value of a + b + c.",
                    "options": {
                        "A": "√5",
                        "B": "3",
                        "C": "√3",
                        "D": "-3"
                    },
                    "correct_answer": "B",
                    "explanation": "Given that, a² + b² + c² = 5 & ab + bc + ca = 2. We know, (a + b + c)² = a² + b² + c² + 2(ab + bc + ca) ⇒ (a + b + c)² = 5 + 2(2) = 9 ⇒ a + b + c = √9 = 3."
                }
            ]
        },
        "section_d": {
            "section_title": "Section D: Higher Mathematics & Physics",
            "questions": [
                {
                    "question_number": 1,
                    "question": "What's the inverse matrix of [[30, 25], [5, 5]]?",
                    "options": {
                        "A": "[[5, -25], [-5, 30]]",
                        "B": "[[1/5, -1], [-1/5, 6/5]]",
                        "C": "25 [[5, -25], [-5, 30]]",
                        "D": "None"
                    },
                    "correct_answer": "B",
                    "explanation": "Inverse matrix = 1/(30*5 - 25*5) [[5, -25], [-5, 30]] = 1/25 [[5, -25], [-5, 30]] = [[5/25, -25/25], [-5/25, 30/25]] = [[1/5, -1], [-1/5, 6/5]]."
                },
                {
                    "question_number": 2,
                    "question": "What's the domain of the function f(x) = 1/√(9 - x²)?",
                    "options": {
                        "A": "[-3, 3]",
                        "B": "[-1/3, 1/3]",
                        "C": "[3, -3)",
                        "D": "(-3, 3)"
                    },
                    "correct_answer": "D",
                    "explanation": "f(x) will be defined if 9 - x² > 0 therefore -3 < x < 3, so domain is (-3, 3)."
                },
                {
                    "question_number": 3,
                    "question": "lim_{x -> 0} x cosec 10x = ?",
                    "options": {
                        "A": "0",
                        "B": "undefined",
                        "C": "1/10",
                        "D": "Limit doesn't exist"
                    },
                    "correct_answer": "C",
                    "explanation": "lim_{x -> 0} x cosec 10x = lim_{x -> 0} x / sin 10x = lim_{x -> 0} (10x / sin 10x) * (1/10) = 1/10."
                },
                {
                    "question_number": 4,
                    "question": "What's a minima of y = 16e^x + 25e^(-x)? [y = 16e^x + 25e^-x এর লঘুমান কোনটি?]",
                    "options": {
                        "A": "42",
                        "B": "20",
                        "C": "40",
                        "D": "60"
                    },
                    "correct_answer": "C",
                    "explanation": "y1 = d/dx (16e^x + 25e^(-x)) = 16e^x - 25e^(-x) = 0 ⇒ 16e^x = 25e^(-x) ⇒ e^(2x) = 25/16 ⇒ x = ln(5/4). y2 = 16e^x + 25e^(-x) > 0 (minima). Minima value = 16(5/4) + 25(4/5) = 20 + 20 = 40."
                },
                {
                    "question_number": 5,
                    "question": "What is the area enclosed by the curves y² = x - 1 and 2y = x - 1? [y² = x - 1 ও 2y = x - 1 রেখাদ্বয় দ্বারা আবদ্ধ ক্ষেত্রের ক্ষেত্রফল কত?]",
                    "options": {
                        "A": "3/4",
                        "B": "0",
                        "C": "10",
                        "D": "4/3"
                    },
                    "correct_answer": "D",
                    "explanation": "Given, y² = x - 1, 2y = x - 1 ⇒ 2y = y² ⇒ y(y - 2) = 0 ⇒ y = 0, 2. If y = 0, x = 1; if y = 2, x = 5. Area = ∫₁⁵ (√(x - 1) - 1/2 (x - 1)) dx = [2/3 (x - 1)^(3/2) - 1/2 (x²/2 - x)]₁⁵ = 4/3."
                },
                {
                    "question_number": 6,
                    "question": "If the buoyancy of a 20 kg object on water is β, then on which case the object will not drown in a water stream?",
                    "options": {
                        "A": "β = 196 N",
                        "B": "β < 196 N",
                        "C": "β > 196",
                        "D": "None"
                    },
                    "correct_answer": "C",
                    "explanation": "W = mg = 20 × 9.8 = 196N. If the buoyancy of an object is greater than its weight, then it will not drown in the liquid (β > 196 N)."
                },
                {
                    "question_number": 7,
                    "question": "Who gave the Uncertainty Principle? [অনিশ্চয়তার নীতি কে দিয়েছেন?]",
                    "options": {
                        "A": "Huygen",
                        "B": "Fermat",
                        "C": "Galileo",
                        "D": "Heisenberg"
                    },
                    "correct_answer": "D",
                    "explanation": "Heisenberg gave the uncertainty principle. It is known as Heisenberg's Uncertainty Principle."
                },
                {
                    "question_number": 8,
                    "question": "If the resistance of copper is R, then what is the resistance of the copper, the length of which is 4 times of L and the radius is twice? [যদি তামার রোধ R হয়, তাহলে তামার রোধ কত, যার দৈর্ঘ্য L-এর 4 গুণ এবং ব্যাসার্ধ দ্বিগুণ?]",
                    "options": {
                        "A": "2R",
                        "B": "4R",
                        "C": "Remain same",
                        "D": "None"
                    },
                    "correct_answer": "C",
                    "explanation": "R1/R2 = (r2/r1)² × (L1/L2) = (2r/r)² × (L/(4L)) = 4 × (1/4) = 1. Therefore, resistance remains same."
                },
                {
                    "question_number": 9,
                    "question": "A brick of 1 kg has been dropped from a height of 10 m. What's the kinetic energy at the moment it touches the ground?",
                    "options": {
                        "A": "98",
                        "B": "49",
                        "C": "196",
                        "D": "None"
                    },
                    "correct_answer": "A",
                    "explanation": "Ek = 1/2 mv² = 1/2 m(u² + 2gh) = 1/2 m(2gh) = mgh = 1 × 10 × 9.8 = 98 J."
                },
                {
                    "question_number": 10,
                    "question": "At what height from the surface of the earth the escape velocity will be half of the surface? [পৃথিবীর পৃষ্ঠ থেকে কত উচ্চতায় মুক্তি বেগ ভূপৃষ্ঠের অর্ধেক হবে?]",
                    "options": {
                        "A": "19200 km",
                        "B": "20000 km",
                        "C": "19000 km",
                        "D": "18000 km"
                    },
                    "correct_answer": "A",
                    "explanation": "v_e = √(2GM/(R+h)) = 1/2 √(2GM/R) ⇒ 1/(R+h) = 1/(4R) ⇒ R+h = 4R ⇒ h = 3R = 3 × 6.4 × 10³ km = 19200 km."
                }
            ]
        },
        "section_e": {
            "section_title": "Section E: Biology & Chemistry",
            "questions": [
                {
                    "question_number": 1,
                    "question": "Plastids are present in which of the following?",
                    "options": {
                        "A": "Fungus",
                        "B": "Bacteria",
                        "C": "Animal Cell",
                        "D": "Algae"
                    },
                    "correct_answer": "D",
                    "explanation": "Plastids are organelles found in plant and algae cells, responsible for manufacturing and storing of food."
                },
                {
                    "question_number": 2,
                    "question": "Which is the main food of animals?",
                    "options": {
                        "A": "Cellulose",
                        "B": "Starch",
                        "C": "Lipid",
                        "D": "Protein"
                    },
                    "correct_answer": "B",
                    "explanation": "Starch is the primary storage carbohydrate in plants and serves as the main food/energy source for animals."
                },
                {
                    "question_number": 3,
                    "question": "Which produces bilirubin?",
                    "options": {
                        "A": "RBC",
                        "B": "WBC",
                        "C": "Platelet",
                        "D": "Lymph"
                    },
                    "correct_answer": "A",
                    "explanation": "Bilirubin is produced by the breakdown of hemoglobin present in red blood cells (RBCs)."
                },
                {
                    "question_number": 4,
                    "question": "What is another name for sex chromosomes?",
                    "options": {
                        "A": "Autosome",
                        "B": "Heterosome",
                        "C": "X Chromosome",
                        "D": "Y Chromosome"
                    },
                    "correct_answer": "B",
                    "explanation": "Heterosome (or allosome) is another name for sex chromosomes, distinct from autosomes."
                },
                {
                    "question_number": 5,
                    "question": "How many bones is the spine composed of?",
                    "options": {
                        "A": "11",
                        "B": "22",
                        "C": "33",
                        "D": "44"
                    },
                    "correct_answer": "C",
                    "explanation": "The human vertebral column (spine) is typically composed of 33 vertebrae during development."
                },
                {
                    "question_number": 6,
                    "question": "Which of the following ions shows bright red color in flame test?",
                    "options": {
                        "A": "B",
                        "B": "Li",
                        "C": "Ba",
                        "D": "Na"
                    },
                    "correct_answer": "B",
                    "explanation": "Lithium (Li) gives a bright red/ crimson color in the flame test."
                },
                {
                    "question_number": 7,
                    "question": "What is the total electron for M shell?",
                    "options": {
                        "A": "12",
                        "B": "8",
                        "C": "32",
                        "D": "18"
                    },
                    "correct_answer": "D",
                    "explanation": "M shell means n = 3. Total electron for M shell = 2n² = 2 × 3² = 18."
                },
                {
                    "question_number": 8,
                    "question": "The main component of paper is-",
                    "options": {
                        "A": "Starch",
                        "B": "Lignin",
                        "C": "Cellulose",
                        "D": "Cooking liquor"
                    },
                    "correct_answer": "C",
                    "explanation": "Cellulose fibers are the main component in paper manufacturing."
                },
                {
                    "question_number": 9,
                    "question": "Which indicators are used in titration for weak acid and strong base?",
                    "options": {
                        "A": "Phenolphthalein",
                        "B": "Thymolphthalein",
                        "C": "Methyl orange",
                        "D": "Both a and b"
                    },
                    "correct_answer": "D",
                    "explanation": "Phenolphthalein and thymolphthalein are used in titration as indicator for weak acid (CH3COOH) and strong base (NaOH)."
                },
                {
                    "question_number": 10,
                    "question": "pH value of acid rain in industrial area-",
                    "options": {
                        "A": "5.6 - 7.5",
                        "B": "6.6 - 9.5",
                        "C": "5.6 - 3.5",
                        "D": "3.6 - 4.5"
                    },
                    "correct_answer": "C",
                    "explanation": "Normal rain has a pH around 5.6. In heavily polluted industrial areas, acid rain pH drops to between 5.6 and 3.5."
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
                    "topic": "A quiet library with students studying and reading books."
                },
                {
                    "question_number": 2,
                    "type": "narrative_description",
                    "instructions": "Write a brief narration in Bangla or English about the topic below to describe in your own words.",
                    "topic": "Exploring a historic monument in your city."
                }
            ]
        }
    }
}

output_path = r"D:\Prep404\extracted_bracu_data\tests\model_test_31.json"
os.makedirs(os.path.dirname(output_path), exist_ok=True)
with open(output_path, "w", encoding="utf-8") as f:
    json.dump(model_test_31, f, indent=2, ensure_ascii=False)

print(f"Updated Model Test 31 to {output_path}")
