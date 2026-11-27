import json
import os

model_test_28 = {
  "model_test_number": 28,
  "title": "BRAC University Admission Model Test 28",
  "source_pages": [
    "page_215.jpg",
    "page_216.jpg",
    "page_217.jpg",
    "page_218.jpg",
    "page_219.jpg",
    "page_220.jpg",
    "page_221.jpg",
    "page_222.jpg"
  ],
  "sections": {
    "section_a": {
      "section_title": "Section A: English Language",
      "cloze_test": {
        "instructions": "Read the following text and fill in the blanks with the most suitable answer from the box below:",
        "passage": "The Covid-19 pandemic (1) ______ a deadly pandemic that has affected the whole world. It was a viral infection that (2) ______ almost everyone in some way or the other. However, the effects have been felt differently depending on various factors. As it is a virus, it will change with time, and different variants might keep (3) ______. The virus has affected the lifestyle of human beings. The (4) ______ has affected the education system and the economy of the world as well. Many people have lost their lives, jobs, near and dear ones, etc.\n\nThe Covid-19 pandemic was (5) ______ due to a man-made virus called coronavirus. It is an (6) ______ disease that has affected millions of people's lives. The pandemic has affected the entire world differently. It was initially diagnosed in 2019 in Wuhan, China but later, in March 2020, WHO (7) ______ that it was a pandemic that was affecting the whole world like wildfire. Covid-19 is a contagious disease. Since it is a viral disease, the virus spreads rapidly in various forms. The main symptoms of this disease were loss of smell and taste, loss of energy, pale skin, sneezing, coughing, reduction of oxygen level, etc. Therefore, all the affected people were asked to isolate themselves from the unaffected ones. The affected people were isolated from their family members in a separate room. The government has taken (8) ______ steps to ensure the safety of the people. The frontline workers were like superheroes who worked selflessly for the safety of the people. A lot of doctors had to stay away from their families and their babies for the (9) ______ of their patients and their close ones. The government has taken significant steps, and various protocols were imposed for the safety of the people. The government (10) ______ a lockdown and shutdown throughout the country.",
        "questions": [
          {
            "question_number": 1,
            "options": {
              "A": "was",
              "B": "had been",
              "C": "have been",
              "D": "will be"
            },
            "correct_answer": "A",
            "explanation": "'Was' is used because Covid-19 pandemic occurred in the past."
          },
          {
            "question_number": 2,
            "options": {
              "A": "unaffected",
              "B": "affected",
              "C": "unfeigned",
              "D": "spontaneous"
            },
            "correct_answer": "B",
            "explanation": "Affected - impacted; influenced."
          },
          {
            "question_number": 3,
            "options": {
              "A": "remaining",
              "B": "coming",
              "C": "going",
              "D": "is coming"
            },
            "correct_answer": "B",
            "explanation": "Coming - approaching, arriving, upcoming."
          },
          {
            "question_number": 4,
            "options": {
              "A": "endemic",
              "B": "localised",
              "C": "pandemic",
              "D": "epidemic"
            },
            "correct_answer": "C",
            "explanation": "Pandemic - a global disease outbreak."
          },
          {
            "question_number": 5,
            "options": {
              "A": "hindered",
              "B": "caused",
              "C": "avoided",
              "D": "obstructed"
            },
            "correct_answer": "B",
            "explanation": "Caused - led to, brought about, triggered."
          },
          {
            "question_number": 6,
            "options": {
              "A": "sterile",
              "B": "uncontaminated",
              "C": "infectious",
              "D": "effect"
            },
            "correct_answer": "C",
            "explanation": "Infectious - capable of spreading disease; contagious."
          },
          {
            "question_number": 7,
            "options": {
              "A": "declared",
              "B": "will declare",
              "C": "unspoken",
              "D": "secretive"
            },
            "correct_answer": "A",
            "explanation": "Declared - announced, proclaimed, officially stated."
          },
          {
            "question_number": 8,
            "options": {
              "A": "trivial",
              "B": "significant",
              "C": "minor",
              "D": "unimportant"
            },
            "correct_answer": "B",
            "explanation": "Significant - important, meaningful, notable."
          },
          {
            "question_number": 9,
            "options": {
              "A": "risk",
              "B": "hazard",
              "C": "safety",
              "D": "danger"
            },
            "correct_answer": "C",
            "explanation": "Safety - protection, security."
          },
          {
            "question_number": 10,
            "options": {
              "A": "imposed",
              "B": "optional",
              "C": "chosen",
              "D": "elected"
            },
            "correct_answer": "A",
            "explanation": "Imposed - enforced, applied to, put in place by authority."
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
              "A": "The company had several goals for the upcoming year; they wanted to increase revenue by 20%, expand into new markets, and improve customer satisfaction.",
              "B": "The company had several goals for the upcoming year; they wanted to increase revenue by 20% expand into new markets and improve customer satisfaction.",
              "C": "The company had several goals for the upcoming year they wanted to increase revenue by 20%, expand into new markets, and improve customer satisfaction.",
              "D": "The company had several goals for the upcoming year; they wanted to increase revenue by 20% expand into new markets, and improve customer satisfaction."
            },
            "correct_answer": "A",
            "explanation": "The semicolon (;) separates two independent but related clauses. Commas separate items in the list properly."
          },
          {
            "question_number": 12,
            "question": "Which of the following statements is correct?",
            "options": {
              "A": "I forbade him to going",
              "B": "He died of cholera",
              "C": "Man poses but God disposes",
              "D": "He is comparatively better today"
            },
            "correct_answer": "B",
            "explanation": "\"Died of\" is used to indicate the cause of death."
          },
          {
            "question_number": 13,
            "question": "Ehan saw ____ owl in ____ tree behind ____ house.",
            "options": {
              "A": "An, a, the",
              "B": "The, an, a",
              "C": "A, the, an",
              "D": "A, a, a"
            },
            "correct_answer": "A",
            "explanation": "An - used before words starting with a vowel; A - used before words starting with a consonant sound; The - indicates a specific house."
          },
          {
            "question_number": 14,
            "question": "Swimming ____ a good exercise ____ your body fit and healthy.",
            "options": {
              "A": "Was, keeping",
              "B": "Is, keeping",
              "C": "Is, to keep",
              "D": "Had been, to keep"
            },
            "correct_answer": "C",
            "explanation": "\"Is\" is used as a linking verb to connect the subject with the rest of the sentence. To keep - infinitive."
          },
          {
            "question_number": 15,
            "question": "____ for the old woman, every other person present in the room ____ the condition.",
            "options": {
              "A": "Accept, excepted",
              "B": "Except, accepted",
              "C": "Except, excepted",
              "D": "Accepted, accept"
            },
            "correct_answer": "B",
            "explanation": "Accept - receive; Except - excluding."
          }
        ]
      },
      "reading_comprehension": {
        "passage": "Science is the investigation of any marvel or thing that can be watched and recorded. The information about that thing or marvel can be sorted out efficiently in predefined rules. Science is everywhere around us. We have just barely started to comprehend the laws and the rules that oversee the working of our general surroundings in a manner that can be clarified in normal terms.\n\nEverything that can be clarified intelligently can be called science. In the old occasions since science was seen as clarifying a ton of occasions, that were viewed as wonders of God, Christianity was against it. It shut down convictions, for example, human development, the earth being the focal point of the universe and so on. Today, the life of solace that we live is facilitated by science.\n\nScience gets rationale and reasonability to all that occurs around us. As opposed to living in a condition of forecasts and expectation, we can be genuinely sure about how the morrow will spread out. Clinical Science has helped us comprehend the workings of the human body. This has empowered the clinical investigations that find medicines making headways on personal satisfaction.\n\nThe modern world is totally founded on the standards of science. Present-day transport also is an endowment of science whether it is on water, land, or air; and these are turning out to be increasingly more progressed with the death of years. Science has made it conceivable to discover a clarification for most things that happen around us. In antiquated occasions, individuals were getting exploited by people having even a touch of handle over the laws of Science. Individuals' apprehensions were controlled into a bit of leeway for the deceitful components. Science has generally disposed of that badgering.\n\nScience has truly done marvels for us all and our lives. Science has found laws, and has designed numerous new items. Architects, specialists, and researchers have made various contraptions and apparatuses for use at homes, workplaces, or enterprises. Building science has brought to us structures that are utilising better assets and making them more secure, particularly in regions inclined to quakes, floods, volcanoes, and so on. Data Technology as a science is making the trade of data simple and productive, thanks to the web and PCs. Veterinary science is helping creatures in having a superior life. They can be dealt with, relieved, and given a superior sickness free life.",
        "questions": [
          {
            "question_number": 16,
            "question": "What is the most suitable TITLE for this passage?",
            "options": {
              "A": "How Science Helps Our Daily Life",
              "B": "Pros & Cons of Science",
              "C": "The History of Science",
              "D": "Discovery of Science"
            },
            "correct_answer": "A",
            "explanation": "It can be inferred by reading the entire passage."
          },
          {
            "question_number": 17,
            "question": "Which best defines the word 'facilitate' as it is used in the second paragraph?",
            "options": {
              "A": "Hinder",
              "B": "Accelerate",
              "C": "Impede",
              "D": "Retard"
            },
            "correct_answer": "B",
            "explanation": "\"Facilitate\" means to make something easier; accelerate."
          },
          {
            "question_number": 18,
            "question": "Which of the following statements is incorrect?",
            "options": {
              "A": "The norms of science serve as the foundation for the modern world.",
              "B": "Science has genuinely improved our lives and made us a lot better equipped.",
              "C": "Science gives all that happens around us meaning and rationality.",
              "D": "None of the following"
            },
            "correct_answer": "D",
            "explanation": "All the statements A, B, and C are correct according to paragraphs 3 and 4, so none of them is incorrect."
          },
          {
            "question_number": 19,
            "question": "What do you understand by this sentence, 'Science has generally disposed of badgering'?",
            "options": {
              "A": "In general, science has advanced beyond that pestering.",
              "B": "Science is not cope up with modern generation",
              "C": "Science is far from us",
              "D": "Science need proper audience to glorify"
            },
            "correct_answer": "A",
            "explanation": "It is the last line of paragraph 4."
          },
          {
            "question_number": 20,
            "question": "Which parts of speech is 'conceivable' mentioned in the second last paragraph?",
            "options": {
              "A": "Noun",
              "B": "Verb",
              "C": "Adverb",
              "D": "Adjective"
            },
            "correct_answer": "D",
            "explanation": "\"Conceivable\" is used as an adjective to describe the object \"it\"."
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
          "prompt": "Describe a goal or dream you have pursued with determination. Discuss the steps you took to achieve it, the obstacles you encountered along the way, and the satisfaction or fulfillment you gained from reaching your goal."
        },
        {
          "topic_number": 2,
          "prompt": "Between society and family, which has the most significant impact on a child's upbringing? Share your opinion, providing reasons and examples to support your viewpoint."
        }
      ]
    },
    "section_c": {
      "section_title": "Section C: Mathematics",
      "questions": [
        {
          "question_number": 1,
          "question": "5 + 8 + 11 + 14 + .... + 62 series -\ni. Arithmetic\nii. Geometric\niii. 19th term is 59\nWhich one is correct?",
          "options": {
            "A": "i & ii",
            "B": "i & iii",
            "C": "ii & iii",
            "D": "All of the above"
          },
          "correct_answer": "B",
          "explanation": "Here, common difference d = 8 - 5 = 3 is constant, so it is an arithmetic progression. 19th term = a + (n - 1)d = 5 + (19 - 1)3 = 5 + 54 = 59. Thus i and iii are correct."
        },
        {
          "question_number": 2,
          "question": "a^3 + b^3 + 3ab(a + b) = ?",
          "options": {
            "A": "a^3 + b^3",
            "B": "a^3 - b^3",
            "C": "(a + b)^3",
            "D": "both a and c"
          },
          "correct_answer": "C",
          "explanation": "(a + b)^3 = a^3 + b^3 + 3ab(a + b)."
        },
        {
          "question_number": 3,
          "question": "If p + 1/p = 2 then what is the value of p^100 + 1/p^100 = ?",
          "options": {
            "A": "2",
            "B": "1",
            "C": "0",
            "D": "-1"
          },
          "correct_answer": "A",
          "explanation": "Given, p + 1/p = 2 => p^2 - 2p + 1 = 0 => (p - 1)^2 = 0 => p = 1. Therefore, p^100 + 1/p^100 = 1^100 + 1/1^100 = 1 + 1 = 2."
        },
        {
          "question_number": 4,
          "question": "If 2^(x+2) - 2^x = 3(2^11) what is the value for x? (or 3(2^15))",
          "options": {
            "A": "13",
            "B": "15",
            "C": "10",
            "D": "18"
          },
          "correct_answer": "B",
          "explanation": "2^(x+2) - 2^x = 3(2^15) => 2^x (2^2 - 1) = 3(2^15) => 3·2^x = 3·2^15 => 2^x = 2^15 => x = 15."
        },
        {
          "question_number": 5,
          "question": "(a^p)^(q-r) × (a^q)^(r-p) × (a^r)^(p-q) + 1 = ?",
          "options": {
            "A": "0",
            "B": "1",
            "C": "2",
            "D": "3"
          },
          "correct_answer": "C",
          "explanation": "(a^p)^(q-r) × (a^q)^(r-p) × (a^r)^(p-q) + 1 = a^(pq - pr + qr - pq + pr - qr) + 1 = a^0 + 1 = 1 + 1 = 2"
        },
        {
          "question_number": 6,
          "question": "What will be the range of the function f(x) = -3x - 3 if the domain is {-2, 1, 2, 5}?",
          "options": {
            "A": "{3, -6, -18, 9}",
            "B": "{3, -6, -9, 18}",
            "C": "{-6, -9, -10}",
            "D": "{3, -6, -9, -18}"
          },
          "correct_answer": "D",
          "explanation": "Input the values of domain in the equation: f(-2) = -3(-2) - 3 = 3; f(1) = -3(1) - 3 = -6; f(2) = -3(2) - 3 = -9; f(5) = -3(5) - 3 = -18. Range = {3, -6, -9, -18}."
        },
        {
          "question_number": 7,
          "question": "What is the domain of f(x) = x / (x - 6)?",
          "options": {
            "A": "All the real values of x such that x ≠ 7",
            "B": "All the real values of x such that x ≠ 6",
            "C": "All the real values of x such that x ≠ 0",
            "D": "All real values of x"
          },
          "correct_answer": "B",
          "explanation": "The given function is defined for every real value of x except 6 (where denominator is zero)."
        },
        {
          "question_number": 8,
          "question": "Find the argument of 1/4 + 1/4 i.",
          "options": {
            "A": "30°",
            "B": "45°",
            "C": "90°",
            "D": "60°"
          },
          "correct_answer": "B",
          "explanation": "Let z = 1/4 + 1/4 i. Here x > 0 and y > 0 (1st quadrant), then arg(z) = tan^-1(y/x) = tan^-1((1/4)/(1/4)) = tan^-1(1) = 45°."
        },
        {
          "question_number": 9,
          "question": "Suppose α and β are the roots [মূল] of the equation 2x^2 + 5x + 9 = 0, What will be the equation whose roots [মূল] are 1/p and 1/q?",
          "options": {
            "A": "2x^2 + 5x + 9 = 0",
            "B": "9x^2 + 5x + 2 = 0",
            "C": "2x^2 - 5x - 9 = 0",
            "D": "9x^2 - 5x + 2 = 0"
          },
          "correct_answer": "B",
          "explanation": "By replacing x with 1/x: 2(1/x)^2 + 5(1/x) + 9 = 0 => 2/x^2 + 5/x + 9 = 0 => 9x^2 + 5x + 2 = 0"
        },
        {
          "question_number": 10,
          "question": "If sinA = x/y then sinB will be - [A + B = 90]",
          "options": {
            "A": "√(y^2 - x^2) / y",
            "B": "√(x^2 - y^2) / y",
            "C": "(y^2 - x^2) / x",
            "D": "(x^2 - y^2) / y"
          },
          "correct_answer": "A",
          "explanation": "sinB = sin(90° - A) = cosA = √(1 - sin^2 A) = √(1 - (x/y)^2) = √(y^2 - x^2) / y"
        },
        {
          "question_number": 11,
          "question": "Which of the following is an example of a proper subset?",
          "options": {
            "A": "{1, 2, 3} is a subset of {1, 2, 3}",
            "B": "{1, 2, 3} is a subset of {1, 2, 3, 4}",
            "C": "{a, b, c} is a subset of {a, b, c}",
            "D": "{1, 2, 3} is a subset of {1, 2}"
          },
          "correct_answer": "B",
          "explanation": "A set is not a proper subset of itself. {1, 2, 3} is a proper subset of {1, 2, 3, 4} because all elements of the first set are in the second, and the second contains an additional element."
        },
        {
          "question_number": 12,
          "question": "If a > b and c < 0 then which of the following option is true?",
          "options": {
            "A": "ac < bc",
            "B": "ac > bc",
            "C": "ac = bc",
            "D": "ac + bc = 0"
          },
          "correct_answer": "A",
          "explanation": "Multiplying by a negative number reverses the direction of the inequality. Since c < 0 and a > b, ac < bc."
        },
        {
          "question_number": 13,
          "question": "Find the value of x when 5log x + 5 = 35",
          "options": {
            "A": "10^9",
            "B": "10^6",
            "C": "10^2",
            "D": "log 10"
          },
          "correct_answer": "B",
          "explanation": "5log x + 5 = 35 => 5log x = 30 => log x = 6 => x = 10^6"
        },
        {
          "question_number": 14,
          "question": "Find the distance from the origin to the line 4y = 3x + 4",
          "options": {
            "A": "1/5",
            "B": "1/4",
            "C": "4/5",
            "D": "5/4"
          },
          "correct_answer": "C",
          "explanation": "Line equation: 3x - 4y + 4 = 0. Origin (0, 0). Distance d = |Ax1 + By1 + C| / √(A^2 + B^2) = |3(0) - 4(0) + 4| / √(3^2 + (-4)^2) = 4 / √25 = 4/5"
        },
        {
          "question_number": 15,
          "question": "What is the perimeter of ABCD? [Parallelogram with side lengths 7 and 4]",
          "diagram_description": "Parallelogram ABCD with AD = 7 and AB = 4.",
          "options": {
            "A": "28",
            "B": "11",
            "C": "22",
            "D": "24"
          },
          "correct_answer": "C",
          "explanation": "Perimeter of parallelogram ABCD = 2(AD + AB) = 2(7 + 4) = 2(11) = 22"
        }
      ]
    },
    "section_d": {
      "section_title": "Section D: Higher Mathematics & Physics",
      "questions": [
        {
          "question_number": 1,
          "subject": "Higher Mathematics",
          "question": "If f(x) = ln(ax)^x then dy/dx = ?",
          "options": {
            "A": "1 + ln(ax)",
            "B": "ln(ax)",
            "C": "1 + 1/x",
            "D": "1"
          },
          "correct_answer": "A",
          "explanation": "y = ln(ax)^x = x ln(ax). dy/dx = d/dx [x ln(ax)] = 1 · ln(ax) + x · (a / ax) = ln(ax) + 1 = 1 + ln(ax)"
        },
        {
          "question_number": 2,
          "subject": "Higher Mathematics",
          "question": "What is the value of ∫_0^(a/2) dx / (a^2 - x^2)?",
          "options": {
            "A": "3/2 ln5",
            "B": "3/(2a) ln3",
            "C": "1/(2a) ln3",
            "D": "1/(2a) ln5"
          },
          "correct_answer": "C",
          "explanation": "∫_0^(a/2) dx / (a^2 - x^2) = [1/(2a) ln((a + x)/(a - x))]_0^(a/2) = 1/(2a) [ln((3a/2)/(a/2)) - ln(1)] = 1/(2a) ln3"
        },
        {
          "question_number": 3,
          "subject": "Higher Mathematics",
          "question": "What's the area under the curve y = 3 on the interval [3, 7]?",
          "options": {
            "A": "15",
            "B": "11",
            "C": "12",
            "D": "16"
          },
          "correct_answer": "C",
          "explanation": "Area = ∫_3^7 3 dx = [3x]_3^7 = 3(7 - 3) = 12"
        },
        {
          "question_number": 4,
          "subject": "Higher Mathematics",
          "question": "lim_{x->∞} (x^5 + 3x - 1) / (4x^5 + x^2 - 2) = ?",
          "options": {
            "A": "0.25",
            "B": "0.5",
            "C": "0.75",
            "D": "none"
          },
          "correct_answer": "A",
          "explanation": "Dividing numerator and denominator by x^5: lim_{x->∞} (1 + 3/x^4 - 1/x^5)/(4 + 1/x^3 - 2/x^5) = 1/4 = 0.25"
        },
        {
          "question_number": 5,
          "subject": "Higher Mathematics",
          "question": "If H(x) = kx^2 + 2x + 1 and H(5) = 86, then k = ?",
          "options": {
            "A": "3",
            "B": "2",
            "C": "-3",
            "D": "none"
          },
          "correct_answer": "A",
          "explanation": "H(5) = k(5)^2 + 2(5) + 1 = 86 => 25k + 10 + 1 = 86 => 25k = 75 => k = 3"
        },
        {
          "question_number": 6,
          "subject": "Physics",
          "question": "Value of maximum gravitational potential [মহাকর্ষীয় বিভব] is -",
          "options": {
            "A": "0 V",
            "B": "∞",
            "C": "1 V",
            "D": "6.67 × 10^-11 V"
          },
          "correct_answer": "A",
          "explanation": "Gravitational potential U = -G(M)/r. At infinity, r -> ∞, U = 0, which is the maximum value of gravitational potential because it is negative everywhere else."
        },
        {
          "question_number": 7,
          "subject": "Physics",
          "question": "An object of mass 5 kg is dropped from a building of height 0.02km. Find out its potential energy.",
          "options": {
            "A": "80 J",
            "B": "90 J",
            "C": "890 J",
            "D": "980 J"
          },
          "correct_answer": "D",
          "explanation": "E_p = mgh = 5 × 9.8 × (0.02 × 1000) = 5 × 9.8 × 20 = 980 J"
        },
        {
          "question_number": 8,
          "subject": "Physics",
          "question": "Who is the inventor of X-rays?",
          "options": {
            "A": "Rontgen",
            "B": "Einstein",
            "C": "Marry curie",
            "D": "Van laue"
          },
          "correct_answer": "A",
          "explanation": "Wilhelm Conrad Röntgen discovered X-rays in 1895."
        },
        {
          "question_number": 9,
          "subject": "Physics",
          "question": "In what angle if two vectors acts then their scalar product and dot product will be equal? (scalar product and vector product)",
          "options": {
            "A": "0°",
            "B": "45°",
            "C": "90°",
            "D": "120°"
          },
          "correct_answer": "B",
          "explanation": "Scalar product = AB cosθ; Vector product magnitude = AB sinθ. When equal: AB cosθ = AB sinθ => tanθ = 1 => θ = 45°."
        },
        {
          "question_number": 10,
          "subject": "Physics",
          "question": "What will be the required force to throw an object of mass 10kg with an acceleration of 1.2 m/s^2 vertically upward?",
          "options": {
            "A": "100 N",
            "B": "200 N",
            "C": "300 N",
            "D": "110 N"
          },
          "correct_answer": "D",
          "explanation": "F - mg = ma => F = m(g + a) = 10(9.8 + 1.2) = 10(11) = 110 N"
        }
      ]
    },
    "section_e": {
      "section_title": "Section E: Biology & Chemistry",
      "questions": [
        {
          "question_number": 1,
          "subject": "Biology",
          "question": "Which cell organelle is responsible for synthesizing \"catalase\"?",
          "options": {
            "A": "Plastid",
            "B": "Mitochondria",
            "C": "Peroxisome",
            "D": "Glyoxysome"
          },
          "correct_answer": "C",
          "explanation": "Peroxisomes contain catalase enzymes that break down toxic hydrogen peroxide into water and oxygen."
        },
        {
          "question_number": 2,
          "subject": "Biology",
          "question": "Which of the following is an example of simple protein?",
          "options": {
            "A": "Nucleoprotein",
            "B": "Glycoprotein",
            "C": "Globulin",
            "D": "Peptone"
          },
          "correct_answer": "C",
          "explanation": "Globulin is a simple protein (composed only of amino acids). Nucleoprotein and glycoprotein are conjugated proteins."
        },
        {
          "question_number": 3,
          "subject": "Biology",
          "question": "Which is the largest phylum of the animal kingdom?",
          "options": {
            "A": "Porifera",
            "B": "Arthropoda",
            "C": "Nematoda",
            "D": "Mollusca"
          },
          "correct_answer": "B",
          "explanation": "Arthropoda is the largest phylum in the animal kingdom, comprising over 80% of all described animal species."
        },
        {
          "question_number": 4,
          "subject": "Biology",
          "question": "Which of the following compounds is responsible for activating pepsin?",
          "options": {
            "A": "Trypsin",
            "B": "HCl",
            "C": "HNO3",
            "D": "NaOH"
          },
          "correct_answer": "B",
          "explanation": "Hydrochloric acid (HCl) in gastric juice creates the acidic environment needed to convert inactive pepsinogen into active pepsin."
        },
        {
          "question_number": 5,
          "subject": "Biology",
          "question": "Which part of the human body controls blood pH?",
          "options": {
            "A": "Kidney",
            "B": "Liver",
            "C": "Lungs",
            "D": "Heart"
          },
          "correct_answer": "A",
          "explanation": "The kidneys regulate blood pH by excreting hydrogen ions and reabsorbing bicarbonate from urine."
        },
        {
          "question_number": 6,
          "subject": "Chemistry",
          "question": "What is the number of orbitals in p sublevel?",
          "options": {
            "A": "3",
            "B": "4",
            "C": "5",
            "D": "7"
          },
          "correct_answer": "A",
          "explanation": "P sublevel has 3 orbitals (px, py, pz) which can occupy a maximum of 6 electrons."
        },
        {
          "question_number": 7,
          "subject": "Chemistry",
          "question": "PCl3 (g) + Cl2 (g) ⇌ \"?\"",
          "options": {
            "A": "PH3",
            "B": "PCl5",
            "C": "H3PO4",
            "D": "HCl"
          },
          "correct_answer": "B",
          "explanation": "PCl3 (g) + Cl2 (g) ⇌ PCl5 (g)"
        },
        {
          "question_number": 8,
          "subject": "Chemistry",
          "question": "2KClO3(s) -> 2KCl(s) + 3O2(g)↑ is a -",
          "options": {
            "A": "Reversible reaction",
            "B": "Irreversible Reaction",
            "C": "Elimination Reaction",
            "D": "Addition Reaction"
          },
          "correct_answer": "B",
          "explanation": "2KClO3 (s) -> 2KCl (s) + 3O2 (g)↑ is a thermal decomposition and irreversible reaction when gas escapes."
        },
        {
          "question_number": 9,
          "subject": "Chemistry",
          "question": "What is the volume occupied by 2.34 grams of carbon dioxide gas at STP.",
          "options": {
            "A": "1.19 L",
            "B": "1.09 L",
            "C": "1.11 L",
            "D": "1.01 L"
          },
          "correct_answer": "A",
          "explanation": "Given value, W = 2.34g. Molar Mass of CO2, M = 12 + (16 × 2) = 44. T = 273 K, P = 1 atm. We know, PV = nRT => V = (W · R · T) / (P · M) = (2.34 × 0.082 × 273)/(1 × 44) = 1.19 L."
        },
        {
          "question_number": 10,
          "subject": "Chemistry",
          "question": "Electronic configuration of \"Ni\" -",
          "options": {
            "A": "1s^2 2s^2 2p^6 3s^2 3p^6 4s^2 3d^8",
            "B": "1s^2 2s^2 2p^6 3s^2 3p^6 4s^2 3d^9",
            "C": "1s^2 2s^2 2p^6 3s^2 3p^6 4s^1 3d^10",
            "D": "1s^2 2s^2 2p^6 3s^2 3p^6 4s^2 3d^10"
          },
          "correct_answer": "A",
          "explanation": "28Ni - 1s^2 2s^2 2p^6 3s^2 3p^6 4s^2 3d^8"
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
          "topic": "A busy street corner with people of different age groups."
        },
        {
          "question_number": 2,
          "type": "narrative_description",
          "instructions": "Write a brief narration in Bangla or English about the topic below to describe in your own words.",
          "topic": "Budget-friendly clothing stores in your city."
        }
      ]
    }
  }
}

with open(r"D:\Prep404\extracted_bracu_data\tests\model_test_28.json", "w", encoding="utf-8") as f:
    json.dump(model_test_28, f, indent=2, ensure_ascii=False)
print("Successfully saved model_test_28.json")
