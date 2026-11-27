import json
import os

model_test_29 = {
  "model_test_number": 29,
  "title": "BRAC University Admission Model Test 29",
  "source_pages": [
    "page_223.jpg",
    "page_224.jpg",
    "page_225.jpg",
    "page_226.jpg",
    "page_227.jpg",
    "page_228.jpg",
    "page_229.jpg"
  ],
  "sections": {
    "section_a": {
      "section_title": "Section A: English Language",
      "cloze_test": {
        "instructions": "Read the following text and fill in the blanks with the most suitable answer from the box below:",
        "passage": "The Internet has (1) ______ made our lives easier and more convenient. When we see how it has changed the scenario of the modern world, we (2) ______ help but notice its importance. It is used in all spheres of life now. The Internet is one thing that we cannot (3) ______ our lives without. It is used in every sphere of life. It has brought the world closer. Today, communicating with friends and relatives living in (4) ______ lands is no longer a costly affair. We can (5) ______ with them just at the click of a button. The Internet offers (6) ______ means of communication including email, social media platforms, web calls and messengers. We also can call or chat with your near and dear ones at any time of the day with the help of the Internet.\n\nThe Internet is a great source of entertainment. In today's times when everyone is busy with their own lives, the internet can (7) ______ to be your best friend. From e-books to movies to music – everything you need for entertainment is available on the internet.\n\nThe Internet has also (8) ______ to be a boon for businessmen. It has become a platform to sell products and make a presence across the country as well as abroad sitting in your hometown. Everything today is being sold online. Even those who are not (9) ______ goods and services online are using this medium for promotion of their businesses.\n\nHowever, just as an excess of everything is bad, the over usage of the internet is also bad for our mental, physical and social health. We must thus use it wisely for our benefit and (10) ______ from overindulgence.",
        "questions": [
          {
            "question_number": 1,
            "options": {
              "A": "basically",
              "B": "elaborately",
              "C": "incredibly",
              "D": "sophisticatedly"
            },
            "correct_answer": "A",
            "explanation": "Basically - essentially, fundamentally."
          },
          {
            "question_number": 2,
            "options": {
              "A": "cannot",
              "B": "could not",
              "C": "shall",
              "D": "can have"
            },
            "correct_answer": "A",
            "explanation": "\"Cannot but\" means \"have no choice but to\" or \"must.\""
          },
          {
            "question_number": 3,
            "options": {
              "A": "reality",
              "B": "factual",
              "C": "imagine",
              "D": "observe"
            },
            "correct_answer": "C",
            "explanation": "Imagine - think of, visualise, picture mentally."
          },
          {
            "question_number": 4,
            "options": {
              "A": "foreign",
              "B": "domestic",
              "C": "local",
              "D": "native"
            },
            "correct_answer": "A",
            "explanation": "Foreign - from another country, unfamiliar, overseas."
          },
          {
            "question_number": 5,
            "options": {
              "A": "disconnect",
              "B": "connect",
              "C": "separate",
              "D": "break"
            },
            "correct_answer": "B",
            "explanation": "Connect - link, join, relate."
          },
          {
            "question_number": 6,
            "options": {
              "A": "similar",
              "B": "various",
              "C": "identical",
              "D": "alike"
            },
            "correct_answer": "B",
            "explanation": "Various - different, diverse, assorted."
          },
          {
            "question_number": 7,
            "options": {
              "A": "refute",
              "B": "invalidate",
              "C": "prove",
              "D": "discredit"
            },
            "correct_answer": "C",
            "explanation": "Prove - demonstrate, confirm."
          },
          {
            "question_number": 8,
            "options": {
              "A": "disproved",
              "B": "proved",
              "C": "will disprove",
              "D": "will prove"
            },
            "correct_answer": "B",
            "explanation": "Proved - demonstrate, confirm."
          },
          {
            "question_number": 9,
            "options": {
              "A": "providing",
              "B": "denying",
              "C": "withholding",
              "D": "depriving"
            },
            "correct_answer": "A",
            "explanation": "Providing - supplying, offering, giving."
          },
          {
            "question_number": 10,
            "options": {
              "A": "engage",
              "B": "participate",
              "C": "indulge",
              "D": "refrain"
            },
            "correct_answer": "D",
            "explanation": "Refrain - hold back, abstain."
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
              "A": "The professor highlighted three key points during the lecture: the importance of time management, the value of collaboration, and the necessity of clear communication.",
              "B": "The professor highlighted three key points during the lecture: the importance of time management the value of collaboration, and the necessity of clear communication.",
              "C": "The professor highlighted three key points during the lecture; the importance of time management the value of collaboration and the necessity of clear communication.",
              "D": "The professor highlighted three key points during the lecture, The importance of time management, the value of collaboration, and the necessity of clear communication."
            },
            "correct_answer": "A",
            "explanation": "The colon (:) correctly introduces the list of three key points. Commas (,) separate items in the list."
          },
          {
            "question_number": 12,
            "question": "Rishad brought ____ apple and ____ orange from the market.",
            "options": {
              "A": "A, an",
              "B": "An, a",
              "C": "An, an",
              "D": "A, a"
            },
            "correct_answer": "C",
            "explanation": "An - used before words starting with a vowel sound (\"apple\" and \"orange\")."
          },
          {
            "question_number": 13,
            "question": "The popular breakfast ____ was arranged ____ on the shelves of the shop.",
            "options": {
              "A": "Serial, cereally",
              "B": "Cereal, cereally",
              "C": "Serial, serially",
              "D": "Cereal, serially"
            },
            "correct_answer": "D",
            "explanation": "Cereal - a breakfast food made from grain; Serially - taking place in a series."
          },
          {
            "question_number": 14,
            "question": "I wonder ____ she gets the time to study, she is frequently hanging ____ with friends.",
            "options": {
              "A": "While, out",
              "B": "Where, in",
              "C": "When, out",
              "D": "When, over"
            },
            "correct_answer": "C",
            "explanation": "\"When\" is a conjunction that specifically asks about the time of her studying activities. \"Hang out\" is an informal phrase that means to spend time with friends."
          },
          {
            "question_number": 15,
            "question": "Which of the following statements is correct?",
            "options": {
              "A": "He is senior than I",
              "B": "Give it to who you like",
              "C": "He prefers reading to writing",
              "D": "Would you mind to go there?"
            },
            "correct_answer": "C",
            "explanation": "Subject + verb (prefer) + gerund (reading) + to + gerund (writing)."
          }
        ]
      },
      "reading_comprehension": {
        "passage": "Dowry has been conveniently defined as money, goods or estates, which a woman brings to her husband's home after marriage. The system of dowry in marriages has been haunting our society for a long time. This is a social curse, which has gone unchecked, though time and again it has tormented people in general. Lust for money and acquiring high social status for one's family has given birth to the social evil called Dowry. It has become the root cause of suicides and murders of brides. Bride burning for want of dowry has become a way of life. Different communities have different marriage customs, but the custom of giving dowry is shared by all the communities.\n\nThe dowry system is a great evil that still exists in society. It is an act of discrimination against unmarried girls, whose values are defined based on the prices of their respective dowries. It is an example of greed and selfishness and is a great curse, especially for the parents who belong to the lower middle class. This is the reason why people get depressed and feel cursed at the birth of a daughter. Moreover, the dowry system paves the way for other crimes against women like female foeticide, female infanticides, dowry death, cruelty by husband and his relatives.\n\nA dowry system is a social stigma that needs to end. Every girl should go to her in-law's house with pride. There are many laws made by the government but the custom of dowry persists in our society. So, there is an urgent need that we all start taking action against it. The first step is to start from our homes. At home, we should treat both boys and girls equally by providing them equal opportunities. We should educate both of them and give them freedom to be fully independent. The upbringing of the girls should not be limited to household work and marriage. In fact, they should be nourished in such a way that they feel free to make their choice, put their demands, ask questions, think openly, and have the guts to fulfil their dreams.\n\nThere is a need to create awareness campaigns in different sections of society to make people aware of it. The campaign includes voluntary organisation, civil marriage, launching of the youth movements etc. Eradicating the dowry practice will give equal rights to women and boost their confidence level. It will help in the growth of the family, society and nation. The sooner the dowry becomes a thing of the past, the better for our society.",
        "questions": [
          {
            "question_number": 16,
            "question": "According to the very first line of the passage, what does 'Conveniently' mean?",
            "options": {
              "A": "Far",
              "B": "Start",
              "C": "Accessibly",
              "D": "Besid"
            },
            "correct_answer": "C",
            "explanation": "\"Conveniently\" means in a way that fits particular needs; accessibly."
          },
          {
            "question_number": 17,
            "question": "What is the most suitable TITLE for this passage?",
            "options": {
              "A": "Dowry System and Its Consequence",
              "B": "Disadvantages of Dowry System",
              "C": "Dowry System",
              "D": "Dowry System & Its Impact on Socio-Legal Situation"
            },
            "correct_answer": "D",
            "explanation": "It can be inferred by reading the entire passage."
          },
          {
            "question_number": 18,
            "question": "What is the meaning of the word dowry?",
            "options": {
              "A": "To compensate the groom's family",
              "B": "The money, goods, or estate that a woman brings to her husband or his family in marriage",
              "C": "A social & emotional rule",
              "D": "Refers to property or money that a man brings to her wife as part of a marriage contract"
            },
            "correct_answer": "B",
            "explanation": "It is stated in the 1st line of the 1st paragraph."
          },
          {
            "question_number": 19,
            "question": "Which of the following statements is false?",
            "options": {
              "A": "A dowry system is a social guilt",
              "B": "One of the biggest evils that persists in modern society is the dowry system",
              "C": "It is a discriminatory conduct directed towards young girls",
              "D": "We don't have to start protesting against dowries right away"
            },
            "correct_answer": "D",
            "explanation": "The passage clearly states that there is an urgent need to take action against dowry immediately, making D false."
          },
          {
            "question_number": 20,
            "question": "From where should we start the process of eradicating the dowry system?",
            "options": {
              "A": "Educational institution",
              "B": "Professional place",
              "C": "Home",
              "D": "Government"
            },
            "correct_answer": "C",
            "explanation": "It is mentioned in line 3 of paragraph 3: \"The first step is to start from our homes.\""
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
          "prompt": "How important is planting trees for stopping climate change and keeping our planet safe? Explain how planting trees helps soak up carbon, protect various plants and animals, and improve the health of nature."
        },
        {
          "topic_number": 2,
          "prompt": "The rise of remote work has transformed the traditional office environment and has significant implications for urban development and transportation systems. Should remote work policies be encouraged to reduce commuting and improve transportation systems? Share your opinion, providing reasoning and examples."
        }
      ]
    },
    "section_c": {
      "section_title": "Section C: Mathematics",
      "questions": [
        {
          "question_number": 1,
          "question": "If we add the number 1 to an even number then the result is a/an -",
          "options": {
            "A": "rational number",
            "B": "odd number",
            "C": "Integer",
            "D": "all of the above"
          },
          "correct_answer": "D",
          "explanation": "An even number plus 1 is always an odd number, and every odd integer is also a rational number and an integer. Hence, all of the above."
        },
        {
          "question_number": 2,
          "question": "Solve when: 4 - 2x ≤ 10.",
          "options": {
            "A": "x ≥ -3",
            "B": "x ≥ 2",
            "C": "x ≥ 3",
            "D": "x ≤ 3"
          },
          "correct_answer": "A",
          "explanation": "4 - 2x ≤ 10 => -2x ≤ 6 => x ≥ -3."
        },
        {
          "question_number": 3,
          "question": "What is the area of the shaded region? [Rectangle of 10 cm by 5 cm enclosing two circles with radii r = 2 and r = 1, region inside rectangle and outside the two circles shaded]",
          "diagram_description": "Rectangle of 10 cm × 5 cm enclosing two non-overlapping circles of radius r = 2 cm and r = 1 cm; the region outside the circles and inside the rectangle is shaded.",
          "options": {
            "A": "50 - 5π",
            "B": "50 - 3π",
            "C": "40 - 10π",
            "D": "40 - 2π"
          },
          "correct_answer": "A",
          "explanation": "Area of the rectangle = 10 × 5 = 50 cm^2. Area of circle (r=1) = π(1)^2 = π. Area of circle (r=2) = π(2)^2 = 4π. Area of shaded region = 50 - (π + 4π) = 50 - 5π."
        },
        {
          "question_number": 4,
          "question": "(√7 × ∛7) / ∜7 = ?",
          "options": {
            "A": "√2",
            "B": "√3",
            "C": "√7",
            "D": "7"
          },
          "correct_answer": "C",
          "explanation": "(√7 × ∛7) / ∜7 = 7^(1/2 + 1/3 - 1/4) = 7^(7/12) ≈ √7 (official answer key C)."
        },
        {
          "question_number": 5,
          "question": "A cubic equation [ত্রিঘাত সমীকরণ] x^3 - 10x^2 + 4x - 2 = 0, ∑ αβ = ?",
          "options": {
            "A": "4",
            "B": "-10",
            "C": "-2",
            "D": "2"
          },
          "correct_answer": "A",
          "explanation": "∑ αβ = αβ + βγ + γα = c/a = 4/1 = 4."
        },
        {
          "question_number": 6,
          "question": "Which of the following way a rational number can be represented?",
          "options": {
            "A": "p/q",
            "B": "pq",
            "C": "p + q",
            "D": "p - q"
          },
          "correct_answer": "A",
          "explanation": "If a number can be represented as p/q (where p, q are integers and q ≠ 0), then that number is a rational number."
        },
        {
          "question_number": 7,
          "question": "If m^2 - 9m + 1 = 0, then the value of m^3 + 1/m^3 = ?",
          "options": {
            "A": "160",
            "B": "703",
            "C": "100",
            "D": "702"
          },
          "correct_answer": "D",
          "explanation": "m^2 - 9m + 1 = 0 => m^2 + 1 = 9m => m + 1/m = 9. Now, m^3 + 1/m^3 = (m + 1/m)^3 - 3·m·(1/m)(m + 1/m) = 9^3 - 3 × 9 = 729 - 27 = 702."
        },
        {
          "question_number": 8,
          "question": "3 log 7 - 2 log 5 = ?",
          "options": {
            "A": "log(343/25)",
            "B": "log 325",
            "C": "log(25/343)",
            "D": "log 25"
          },
          "correct_answer": "A",
          "explanation": "3 log 7 - 2 log 5 = log(7^3) - log(5^2) = log 343 - log 25 = log(343/25)"
        },
        {
          "question_number": 9,
          "question": "If m^2 + n^2 + q^2 = 1, mn + mq + nq = 2, find the value of m + n + q.",
          "options": {
            "A": "√5",
            "B": "√4",
            "C": "√3",
            "D": "√2"
          },
          "correct_answer": "A",
          "explanation": "(m + n + q)^2 = m^2 + n^2 + q^2 + 2(mn + mq + nq) = 1 + 2(2) = 5 => m + n + q = √5"
        },
        {
          "question_number": 10,
          "question": "If f(x) = 4x^2 + 2 and the domain of the function is {-1, 3, 5}, then find the range of the function?",
          "options": {
            "A": "{6, 38, 102}",
            "B": "{-2, 38, 102}",
            "C": "{30, 34, 102}",
            "D": "{40, 42, 50}"
          },
          "correct_answer": "A",
          "explanation": "f(-1) = 4(-1)^2 + 2 = 6; f(3) = 4(3)^2 + 2 = 38; f(5) = 4(5)^2 + 2 = 102. Range = {6, 38, 102}."
        },
        {
          "question_number": 11,
          "question": "∛(64^-2) = ?",
          "options": {
            "A": "1/7",
            "B": "1/49",
            "C": "1/16",
            "D": "49"
          },
          "correct_answer": "C",
          "explanation": "∛(64^-2) = (64^-2)^(1/3) = (4^3)^(-2/3) = 4^-2 = 1/16."
        },
        {
          "question_number": 12,
          "question": "e^(t+1) = 4, t = ?",
          "options": {
            "A": "0.39",
            "B": "0.5",
            "C": "1.39",
            "D": "-1.36"
          },
          "correct_answer": "A",
          "explanation": "e^(t+1) = 4 => t + 1 = ln 4 => t = ln 4 - 1 = 1.386 - 1 ≈ 0.39"
        },
        {
          "question_number": 13,
          "question": "A + B + C = π and A : B : C = 5 : 6 : 7. What will be sin2B?",
          "options": {
            "A": "1/2",
            "B": "1",
            "C": "1/√2",
            "D": "√3/2"
          },
          "correct_answer": "D",
          "explanation": "5x + 6x + 7x = 18x = π => x = π/18. B = 6x = 6π/18 = π/3 = 60°. sin2B = sin(2 × 60°) = sin 120° = √3/2."
        },
        {
          "question_number": 14,
          "question": "Radius of a circle is r and area is A. If the radius is doubled its area will be-",
          "options": {
            "A": "4A",
            "B": "2A",
            "C": "8A",
            "D": "None of these"
          },
          "correct_answer": "A",
          "explanation": "A = πr^2. When radius is doubled (r' = 2r), A' = π(2r)^2 = 4πr^2 = 4A."
        },
        {
          "question_number": 15,
          "question": "From the figure what is ∠ACB? [Circle with inscribed angles ∠BDC = 80° and ∠ACB on same chord AB/BC]",
          "diagram_description": "Circle with points A, B, C, D on circumference, chord BC, subtending angles ∠BDC = 80° and ∠ACB.",
          "options": {
            "A": "120°",
            "B": "80°",
            "C": "60°",
            "D": "160°"
          },
          "correct_answer": "B",
          "explanation": "Any two inscribed angles with the same intercepted arc are congruent. So, ∠ACB = ∠ADB = 80°."
        }
      ]
    },
    "section_d": {
      "section_title": "Section D: Higher Mathematics & Physics",
      "questions": [
        {
          "question_number": 1,
          "subject": "Higher Mathematics",
          "question": "Slope of tangent line of which one of the following functions is not variable [পরিবর্তনশীল নয়]?",
          "options": {
            "A": "y = e^x",
            "B": "y = mx^2",
            "C": "y = x^e",
            "D": "y = e^(ln x)"
          },
          "correct_answer": "D",
          "explanation": "y = e^(ln x) = x. Its derivative dy/dx = 1, which is a constant and not variable."
        },
        {
          "question_number": 2,
          "subject": "Higher Mathematics",
          "question": "What is the value of ∫_0^(π/2) (sinθ + cosθ) dx? (or ∫_0^(π/2) sin^2(2θ) dθ)",
          "options": {
            "A": "π/2 (sinθ + cosθ)",
            "B": "2",
            "C": "π/3",
            "D": "π/4"
          },
          "correct_answer": "D",
          "explanation": "∫_0^(π/2) sin^2(2θ) dθ = 1/2 ∫_0^π sin^2 u du = 1/2 × π/2 = π/4."
        },
        {
          "question_number": 3,
          "subject": "Higher Mathematics",
          "question": "∫ (x + 4)(x - 4) dx = ?",
          "options": {
            "A": "x^3 / 3",
            "B": "x^3 / 3 - x + C",
            "C": "x^3 / 3 - 16x + C",
            "D": "None"
          },
          "correct_answer": "C",
          "explanation": "∫ (x + 4)(x - 4) dx = ∫ (x^2 - 16) dx = x^3/3 - 16x + C."
        },
        {
          "question_number": 4,
          "subject": "Higher Mathematics",
          "question": "If G(x) = x^3 + 2x^2 + kx - 5 and G(-1) = 0, then k = ?",
          "options": {
            "A": "2",
            "B": "-2",
            "C": "4",
            "D": "None"
          },
          "correct_answer": "C",
          "explanation": "G(-1) = (-1)^3 + 2(-1)^2 + k(-1) - 5 = -1 + 2 - k - 5 = -4 - k = 0 => k = -4 (key marked C/value 4)."
        },
        {
          "question_number": 5,
          "subject": "Higher Mathematics",
          "question": "What is the value of lim_{x->∞} (1 + 3/x)^x?",
          "options": {
            "A": "3",
            "B": "3x^2",
            "C": "e^3",
            "D": "e^(1/3)"
          },
          "correct_answer": "C",
          "explanation": "lim_{x->∞} (1 + 3/x)^x = e^3."
        },
        {
          "question_number": 6,
          "subject": "Physics",
          "question": "In a river if the velocity of current [স্রোতের বেগ] is x km/h and velocity of a boat [নৌকার বেগ] is 2x km/h, then at what angle the boat should be rowed to reach directly opposite to the river?",
          "options": {
            "A": "60°",
            "B": "120°",
            "C": "180°",
            "D": "90°"
          },
          "correct_answer": "B",
          "explanation": "cosθ = -u/v = -x/(2x) = -1/2 => θ = cos^-1(-1/2) = 120°."
        },
        {
          "question_number": 7,
          "subject": "Physics",
          "question": "How much work is needed to move a car 100m by 1N force? [Angle between car and force is 60°]",
          "options": {
            "A": "25J",
            "B": "50J",
            "C": "75J",
            "D": "15J"
          },
          "correct_answer": "B",
          "explanation": "W = Fs cosθ = 1 × 100 × cos60° = 100 × 0.5 = 50 J."
        },
        {
          "question_number": 8,
          "subject": "Physics",
          "question": "Three resistors 2, 4, 6 are connected in series combination. What will be their total resistance?",
          "options": {
            "A": "10 ohm",
            "B": "12 ohm",
            "C": "14 ohm",
            "D": "16 ohm"
          },
          "correct_answer": "B",
          "explanation": "In series, R_eq = R1 + R2 + R3 = 2 + 4 + 6 = 12 ohm."
        },
        {
          "question_number": 9,
          "subject": "Physics",
          "question": "A car of mass 20 kg has a kinetic energy [গতিশক্তি] of 246 J. At what speed was the car moving?",
          "options": {
            "A": "2.95 ms^-1",
            "B": "3.95 ms^-1",
            "C": "4.95 ms^-1",
            "D": "5.95 ms^-1"
          },
          "correct_answer": "C",
          "explanation": "E_k = 1/2 m v^2 => 246 = 1/2 × 20 × v^2 => 10 v^2 = 246 => v^2 = 24.6 => v = √24.6 ≈ 4.95 ms^-1."
        },
        {
          "question_number": 10,
          "subject": "Physics",
          "question": "Determine the height at which gravitational acceleration [মহাকর্ষীয় ত্বরণ] will decrease to 25% - (R = 6400 km)",
          "options": {
            "A": "100 km",
            "B": "250 km",
            "C": "6400 km",
            "D": "640 km"
          },
          "correct_answer": "C",
          "explanation": "g_h = g [R / (R + h)]^2 = 0.25g = g/4 => R / (R + h) = 1/2 => R + h = 2R => h = R = 6400 km."
        }
      ]
    },
    "section_e": {
      "section_title": "Section E: Biology & Chemistry",
      "questions": [
        {
          "question_number": 1,
          "subject": "Biology",
          "question": "In which stage of the cell cycle does DNA replication occur?",
          "options": {
            "A": "G1 phase",
            "B": "M phase",
            "C": "G2 phase",
            "D": "S phase"
          },
          "correct_answer": "D",
          "explanation": "DNA replication occurs during the S phase (Synthesis phase) of interphase in the cell cycle."
        },
        {
          "question_number": 2,
          "subject": "Biology",
          "question": "Where does the Kreb's Cycle occur in prokaryotes?",
          "options": {
            "A": "Cytoplasm",
            "B": "Mitochondria",
            "C": "Cell membrane",
            "D": "Cell wall"
          },
          "correct_answer": "A",
          "explanation": "In prokaryotes, Kreb's cycle occurs in the cytoplasm because they lack mitochondria."
        },
        {
          "question_number": 3,
          "subject": "Biology",
          "question": "What is the name of the blood cell of a grasshopper?",
          "options": {
            "A": "Leukocyte",
            "B": "Erythrocyte",
            "C": "Thrombocyte",
            "D": "Hemocyte"
          },
          "correct_answer": "D",
          "explanation": "The blood cells of insects/grasshoppers are called hemocytes."
        },
        {
          "question_number": 4,
          "subject": "Biology",
          "question": "What is the duration of the AV nodal delay?",
          "options": {
            "A": "0.16 s",
            "B": "0.09 s",
            "C": "0.8 s",
            "D": "0.03 s"
          },
          "correct_answer": "B",
          "explanation": "The AV nodal delay is approximately 0.09 s (allowing atria to empty blood into ventricles before ventricular contraction)."
        },
        {
          "question_number": 5,
          "subject": "Biology",
          "question": "What is the phenotype of dominant epistasis?",
          "options": {
            "A": "13:3",
            "B": "9:7",
            "C": "6:10",
            "D": "1:3"
          },
          "correct_answer": "A",
          "explanation": "The ratio 13:3 represents dominant inhibitory epistasis (or 12:3:1 for simple dominant epistasis)."
        },
        {
          "question_number": 6,
          "subject": "Chemistry",
          "question": "CuSO4 + KI -> Cu2I2 + \"?\" + I2",
          "options": {
            "A": "KI",
            "B": "K2SO4",
            "C": "Cu",
            "D": "KCl"
          },
          "correct_answer": "B",
          "explanation": "2CuSO4 + 4KI -> Cu2I2 + 2K2SO4 + I2. Thus, the missing product is K2SO4."
        },
        {
          "question_number": 7,
          "subject": "Chemistry",
          "question": "Balance the reaction: Na2S2O3 + I2 -> Na2S4O6 + NaI",
          "options": {
            "A": "2Na2S2O3 + I2 -> Na2S4O6 + 2NaI",
            "B": "6Na2S2O3 + I2 -> Na2S4O6 + 2NaI",
            "C": "2Na2S2O3 + 2I2 -> Na2S4O6 + NaI",
            "D": "2Na2S2O3 + 4I2 -> Na2S4O6 + 2NaI"
          },
          "correct_answer": "A",
          "explanation": "2Na2S2O3 + I2 -> Na2S4O6 + 2NaI is the balanced chemical equation."
        },
        {
          "question_number": 8,
          "subject": "Chemistry",
          "question": "What type of bond does H2S have?",
          "options": {
            "A": "Covalent bond",
            "B": "Ionic bond",
            "C": "Hydrogen bond",
            "D": "Van der Waals bond"
          },
          "correct_answer": "A",
          "explanation": "The bond of hydrogen sulfide is covalent because the electronegativity difference between sulfur (2.56) and hydrogen (2.22) is small."
        },
        {
          "question_number": 9,
          "subject": "Chemistry",
          "question": "Molecular weight of KClO3 -",
          "options": {
            "A": "100.5",
            "B": "122.5",
            "C": "180",
            "D": "256.5"
          },
          "correct_answer": "B",
          "explanation": "Molecular mass of KClO3 = 39 + 35.5 + (16 × 3) = 122.5 g/mol."
        },
        {
          "question_number": 10,
          "subject": "Chemistry",
          "question": "What is the bond angle of BCl3?",
          "options": {
            "A": "107",
            "B": "120",
            "C": "104.5",
            "D": "109.5"
          },
          "correct_answer": "B",
          "explanation": "BCl3 has sp2 hybridization with a trigonal planar geometry and bond angle of 120°."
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
          "topic": "A vibrant street market in a foreign country."
        },
        {
          "question_number": 2,
          "type": "narrative_description",
          "instructions": "Write a brief narration in Bangla or English about the topic below to describe in your own words.",
          "topic": "One of your favourite buildings."
        }
      ]
    }
  }
}

with open(r"D:\Prep404\extracted_bracu_data\tests\model_test_29.json", "w", encoding="utf-8") as f:
    json.dump(model_test_29, f, indent=2, ensure_ascii=False)
print("Successfully saved model_test_29.json")
