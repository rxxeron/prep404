import json
import os

model_test_27 = {
  "model_test_number": 27,
  "title": "BRAC University Admission Model Test 27",
  "source_pages": [
    "page_207.jpg",
    "page_208.jpg",
    "page_209.jpg",
    "page_210.jpg",
    "page_211.jpg",
    "page_212.jpg",
    "page_213.jpg",
    "page_214.jpg"
  ],
  "sections": {
    "section_a": {
      "section_title": "Section A: English Language",
      "cloze_test": {
        "instructions": "Read the following text and fill in the blanks with the most suitable answer from the box below:",
        "passage": "\"A tree is the best friend of man on (1) ______.\" When we use trees respectfully and economically, we have one of the greatest (2) ______ on earth. Trees are rightfully called the 'lungs of the earth.' Life on earth would cease to exist in the absence of trees. Trees are responsible for (3) ______ the environment in several ways.\n\nTrees release life-supporting oxygen and (4) ______ harmful gases like carbon dioxide during the process of photosynthesis. They act as sponges by taking in toxic (5) ______ and other pollutants, released into the atmosphere by industries and vehicles. The roots of trees bind the soil together thereby (6) ______ erosion. The blatant and increased rate of deforestation is the primary (7) ______ of landslides. (8) ______ to being the bearers of delicious fruits, trees are the natural habitat of several species of animals, birds, and insects. Thus, the destruction of a tree implies the destruction of an entire ecosystem.\n\nWe have inherited this planet with its many resources, from our ancestors. The onus rests on us to protect the earth's fragile ecosystem, so that future generations have a place they can call home. It is indeed (9) ______ that despite being at the top of the food chain, Homo Sapiens are intent on destroying the very things that guarantee their survival. However, there is a silver lining. The situation can be remedied by restoring the earth's green cover and taking concrete measures (10) ______ carbon emissions. Let's all take a vow to go green and save the earth from destruction.",
        "questions": [
          {
            "question_number": 1,
            "options": {
              "A": "sky",
              "B": "earth",
              "C": "space",
              "D": "celestial"
            },
            "correct_answer": "B",
            "explanation": "\"Earth\" is used because it is a factual sentence."
          },
          {
            "question_number": 2,
            "options": {
              "A": "resources",
              "B": "scarcity",
              "C": "lack",
              "D": "deprivation"
            },
            "correct_answer": "A",
            "explanation": "Resources - supplies, assets, materials available for use."
          },
          {
            "question_number": 3,
            "options": {
              "A": "depleting",
              "B": "diminishing",
              "C": "sustaining",
              "D": "Will sustain"
            },
            "correct_answer": "C",
            "explanation": "Sustaining - maintaining, supporting, keeping something going."
          },
          {
            "question_number": 4,
            "options": {
              "A": "emit",
              "B": "repeal",
              "C": "absorb",
              "D": "release"
            },
            "correct_answer": "C",
            "explanation": "Absorb - take in; soak up; capture."
          },
          {
            "question_number": 5,
            "options": {
              "A": "absorption",
              "B": "emissions",
              "C": "retention",
              "D": "containment"
            },
            "correct_answer": "B",
            "explanation": "Emissions - pollutants; substances released (especially gases)."
          },
          {
            "question_number": 6,
            "options": {
              "A": "allowing",
              "B": "permitting",
              "C": "preventing",
              "D": "facilitating"
            },
            "correct_answer": "C",
            "explanation": "Preventing - stopping, avoiding, hindering."
          },
          {
            "question_number": 7,
            "options": {
              "A": "cause",
              "B": "effect",
              "C": "result",
              "D": "outcome"
            },
            "correct_answer": "A",
            "explanation": "Cause - lead to; result in; trigger."
          },
          {
            "question_number": 8,
            "options": {
              "A": "Similarly",
              "B": "In addition",
              "C": "Furthermore",
              "D": "Thus"
            },
            "correct_answer": "B",
            "explanation": "\"In addition to\" is the appropriate phrase."
          },
          {
            "question_number": 9,
            "options": {
              "A": "ironic",
              "B": "direct",
              "C": "genuine",
              "D": "literal"
            },
            "correct_answer": "A",
            "explanation": "Ironic - happening in a way contrary to what is expected; unexpected."
          },
          {
            "question_number": 10,
            "options": {
              "A": "enlarging",
              "B": "to reduce",
              "C": "to boost",
              "D": "reduction"
            },
            "correct_answer": "B",
            "explanation": "To reduce - to decrease; lower; minimise."
          }
        ]
      },
      "grammar_and_vocabulary": {
        "instructions": "Read the questions carefully and answer them. Each question contains 1 mark.",
        "questions": [
          {
            "question_number": 11,
            "question": "I hope to be able to contribute ____ this company ____ utilising my skills and dedication.",
            "options": {
              "A": "For, with",
              "B": "By, to",
              "C": "To, by",
              "D": "With, through"
            },
            "correct_answer": "C",
            "explanation": "\"Contribute to\" and \"by utilising\" are appropriate prepositions."
          },
          {
            "question_number": 12,
            "question": "Which of the following statements is correct?",
            "options": {
              "A": "It is a quarter past ten",
              "B": "The man was short who stole my bag",
              "C": "You, she and I ate snacks",
              "D": "I was bounded hand and foot"
            },
            "correct_answer": "A",
            "explanation": "Subject + linking verb + Object. The sentence correctly portrays the time 10:15."
          },
          {
            "question_number": 13,
            "question": "Adib went to ____ restaurant and after buying ____ coffee, left after ____ hour.",
            "options": {
              "A": "The, a, an",
              "B": "An, the, a",
              "C": "An, a, the",
              "D": "A, an, a"
            },
            "correct_answer": "A",
            "explanation": "The - indicates a special restaurant; A - used before words starting with a consonant sound; An - used before words starting with a vowel."
          },
          {
            "question_number": 14,
            "question": "Hardly had I finished ____ before the teacher ____ me to stop.",
            "options": {
              "A": "To write, was asking",
              "B": "Writing, asked",
              "C": "To write, asked",
              "D": "Writing, had asked"
            },
            "correct_answer": "B",
            "explanation": "The phrase \"Hardly had I finished\" is followed by a gerund (-ing form) when referring to completing an action. The second clause is in the simple past tense."
          },
          {
            "question_number": 15,
            "question": "The tourist when visiting the archaeological ____ was amazed at the ____ of the pyramids.",
            "options": {
              "A": "Sight, site",
              "B": "Site, site",
              "C": "Site, sight",
              "D": "Sight, sight"
            },
            "correct_answer": "C",
            "explanation": "Site - the point of an occurrence; Sight - that can be seen."
          }
        ]
      },
      "reading_comprehension": {
        "passage": "Reading is one of the most important and best habits one can inculcate. Those who have the habit of reading are actually the ones who can really understand the value and pleasure of reading. There are very few who are aware of the advantages of reading good books.\n\nThe most important reason for reading is that we gain knowledge. Books are a rich source of information and knowledge. Reading books on diverse genres imparts information and gives you a deep insight into the topic you read about. You always learn something new when you read. It is a proven fact that those who have good reading habits show signs of higher intelligence. With diverse and bountiful genres books open up the mind and enhance the creative ability and language skills.\n\nReading fiction develops empathy and helps to build better relations with others. You become a part of the story and naturally empathise and sympathise with characters. You become more aware of how people get affected in different situations. It enhances your overall ability to empathise with others.\n\nGood reading also inspires you to write. Many writers get inspired and gain expertise by reading more and more. You learn the art of using language and enjoy playing with words.\n\nReading is also a kind of motivation that works wonders when it comes to de-stressing. Reading motivational books can really change our lives for the better. Reading autobiographies can also encourage us to work hard and stay dedicated to achieving goals. It helps us become a better person in life. Reading takes you to the world of imagination and enhances your creativity. Reading helps you explore life from different perspectives. While you read books you are building new and creative thoughts, images, and opinions in your mind. It makes you think creatively, fantasise, and use your imagination.\n\nNot only is reading important for knowledge and information but it is an addiction. Once you indulge yourself into reading a good book, you will surely get addicted to it. It offers intense pleasure to read good fiction and enter a whole new world. You go through several new feelings and emotions while you read. There are many perks of good reading habits. It keeps your mind active, strong, and healthy. Reading is important for your overall personal growth and development. Besides, you never feel bored or lonely if you develop good reading habits.",
        "questions": [
          {
            "question_number": 16,
            "question": "What is the meaning of \"Inculcate\" as described in the first paragraph?",
            "options": {
              "A": "Deprive",
              "B": "Eliminate",
              "C": "Adopt",
              "D": "Clear"
            },
            "correct_answer": "C",
            "explanation": "\"Inculcate\" means to insist or adopt an idea, habit or attitude by persistent instruction."
          },
          {
            "question_number": 17,
            "question": "Which of the following statements is incorrect?",
            "options": {
              "A": "One of the most essential and helpful habits that one may develop is reading.",
              "B": "The primary benefit of reading is knowledge acquisition.",
              "C": "One further form of motivation that is quite effective in de-stressing is reading.",
              "D": "You cannot employ your imagination, your creativity, or your fantasies while reading."
            },
            "correct_answer": "D",
            "explanation": "It is mentioned in the 6th line of paragraph 5 that reading makes you think creatively, fantasise, and use your imagination."
          },
          {
            "question_number": 18,
            "question": "What is the main concept of this comprehension?",
            "options": {
              "A": "Reading improves knowledge, creativity, and personal growth.",
              "B": "Reading is only for entertainment and leisure.",
              "C": "Reading is difficult and time-consuming.",
              "D": "Reading is not necessary in the modern digital age."
            },
            "correct_answer": "A",
            "explanation": "It can be inferred by reading the entire passage."
          },
          {
            "question_number": 19,
            "question": "Which of the following is the most suitable TITLE for this passage?",
            "options": {
              "A": "Expanding reading skills",
              "B": "Reading is important for all ages",
              "C": "Reading books: Enhance Your Life Daily",
              "D": "Reading is a bad habit."
            },
            "correct_answer": "C",
            "explanation": "It can be inferred by reading the entire passage."
          },
          {
            "question_number": 20,
            "question": "Which books, considering the context of this paragraph, motivate us to put in the effort needed and maintain our dedication to succeed?",
            "options": {
              "A": "Novels",
              "B": "Story books",
              "C": "Autobiographies",
              "D": "Poems"
            },
            "correct_answer": "C",
            "explanation": "It is mentioned in the 2nd line of paragraph 5: \"Reading autobiographies can also encourage us to work hard and stay dedicated to achieving goals.\""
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
          "prompt": "Describe a moment that changed your perspective on life. Discuss the event or encounter, how it impacted you emotionally and intellectually, and any insights or lessons you gained."
        },
        {
          "topic_number": 2,
          "prompt": "Children should be involved in household chores and responsibilities along with their parents. Share your opinion, providing reasoning and examples to support your viewpoint."
        }
      ]
    },
    "section_c": {
      "section_title": "Section C: Mathematics",
      "questions": [
        {
          "question_number": 1,
          "question": "log2+ log4+ log8+ .... What is the 7th term of this series?",
          "options": {
            "A": "log32",
            "B": "log64",
            "C": "log128",
            "D": "log256"
          },
          "correct_answer": "C",
          "explanation": "log2 + log2^2 + log2^3 + ..... = log2 + 2log2 + 3log2 + ... 7th term = 7log2 = log(2^7) = log128"
        },
        {
          "question_number": 2,
          "question": "If set X = {a, b, c} and set Y = {b, c}, which of the following is a proper subset of Y?",
          "options": {
            "A": "{ }",
            "B": "{b, c}",
            "C": "{a, b, c}",
            "D": "{a}"
          },
          "correct_answer": "A",
          "explanation": "The null set (empty set) is a proper subset of every non-empty set."
        },
        {
          "question_number": 3,
          "question": "If -36/3 ≤ -4x. Then find the correct answer from the following.",
          "options": {
            "A": "x ≤ 3",
            "B": "x ≥ -3",
            "C": "x ≥ 3",
            "D": "x > 3"
          },
          "correct_answer": "A",
          "explanation": "-36/3 ≤ -4x => -12 ≤ -4x => 12 ≥ 4x => x ≤ 3"
        },
        {
          "question_number": 4,
          "question": "2, √3, 4, √5, ......... here the next term is a/an -",
          "options": {
            "A": "rational number",
            "B": "irrational number",
            "C": "whole number",
            "D": "Both a & c"
          },
          "correct_answer": "D",
          "explanation": "The series alternates whole numbers and square roots: √4=2, √3, √16=4, √5, next is 6 (=√36), which is both a rational number and a whole number."
        },
        {
          "question_number": 5,
          "question": "What is the domain of the function {(1,2), (2,3), (3,4)}?",
          "options": {
            "A": "1, 2, 3",
            "B": "2, 3, 4",
            "C": "1, 3, 4",
            "D": "3, 4, 5"
          },
          "correct_answer": "A",
          "explanation": "Values of x are domain and values of y are range. Domain = {1, 2, 3}."
        },
        {
          "question_number": 6,
          "question": "From which of the following condition [শর্তানুসারে] we can say that quadratic equation ax^2 + bx + c = 0 has real and distinct roots [বাস্তব ও স্বতন্ত্র মূল]?",
          "options": {
            "A": "b^2 - 4ac = 0",
            "B": "b^2 - 4ac > 0",
            "C": "b^2 - 4ac < 0",
            "D": "None of these"
          },
          "correct_answer": "B",
          "explanation": "If discriminant b^2 - 4ac > 0, then the roots are real and distinct."
        },
        {
          "question_number": 7,
          "question": "If tanθ = 1/√3 then what will be sinθ = ?",
          "options": {
            "A": "2/√3",
            "B": "1/√2",
            "C": "1/2",
            "D": "√3/2"
          },
          "correct_answer": "C",
          "explanation": "tanθ = 1/√3 => θ = 30° => sinθ = sin30° = 1/2"
        },
        {
          "question_number": 8,
          "question": "The radius of the semi-circle is 1 c.m. There is a small square inside the semi-circle. Find the area of the shaded region.",
          "diagram_description": "Semi-circle with inscribed square resting on diameter with top two vertices on semicircle arc; region inside semicircle and outside square shaded.",
          "options": {
            "A": "π/2",
            "B": "π/2 - 4/5",
            "C": "π/2 - 2/5",
            "D": "π/2 - 2"
          },
          "correct_answer": "B",
          "explanation": "Let the side of the square be s. Using Pythagorean theorem, r^2 = s^2 + (s/2)^2 = 5/4 s^2 => 1 = 5/4 s^2 => s = 2/√5. Area of the square = s^2 = (2/√5)^2 = 4/5. Area of the semicircle = 1/2 · π · 1^2 = π/2. Therefore, Area of the shaded region = π/2 - 4/5."
        },
        {
          "question_number": 9,
          "question": "What is the domain function of f(x) = √(1 - x)?",
          "options": {
            "A": "x ≤ 1",
            "B": "x = 0",
            "C": "x ≥ 1",
            "D": "(0, 1)"
          },
          "correct_answer": "A",
          "explanation": "For f(x) to be valid, 1 - x ≥ 0 => 1 ≥ x => x ≤ 1"
        },
        {
          "question_number": 10,
          "question": "If a = √5 and b = √2 then (a + b)^2 = ?",
          "options": {
            "A": "7 + 2√10",
            "B": "7 - 2√10",
            "C": "5 + 2√10",
            "D": "None"
          },
          "correct_answer": "A",
          "explanation": "(a + b)^2 = a^2 + 2ab + b^2 = (√5)^2 + 2·√5·√2 + (√2)^2 = 5 + 2√10 + 2 = 7 + 2√10"
        },
        {
          "question_number": 11,
          "question": "tan2θ = tan4α = √3 then what will be θ + α?",
          "options": {
            "A": "45°",
            "B": "60°",
            "C": "75°",
            "D": "90°"
          },
          "correct_answer": "A",
          "explanation": "tan2θ = tan4α = √3 = tan60° => 2θ = 60° => θ = 30°; 4α = 60° => α = 15°. θ + α = 30° + 15° = 45°"
        },
        {
          "question_number": 12,
          "question": "log m^4 / log m^2 = ?",
          "options": {
            "A": "log m^2",
            "B": "2",
            "C": "1/2",
            "D": "log(m/2)"
          },
          "correct_answer": "B",
          "explanation": "log m^4 / log m^2 = (4 log m) / (2 log m) = 4/2 = 2. (Note: Official key table marks A assuming subtraction log m^4 - log m^2 = log m^2)."
        },
        {
          "question_number": 13,
          "question": "If 27^a / 9^b = 81, what is 3a - 2b?",
          "options": {
            "A": "4",
            "B": "2",
            "C": "10",
            "D": "12"
          },
          "correct_answer": "A",
          "explanation": "27^a / 9^b = 81 => (3^3)^a / (3^2)^b = 3^4 => 3^(3a - 2b) = 3^4 => 3a - 2b = 4"
        },
        {
          "question_number": 14,
          "question": "If sin9B = cosB then what will be cot5B?",
          "options": {
            "A": "2/√3",
            "B": "√8/(2√2)",
            "C": "1/2",
            "D": "√3/2"
          },
          "correct_answer": "B",
          "explanation": "sin9B = cosB = sin(90° - B) => 9B = 90° - B => 10B = 90° => B = 9°. Then 5B = 45°. cot5B = cot45° = 1. Since √8/(2√2) = 2√2/(2√2) = 1, option B is correct."
        },
        {
          "question_number": 15,
          "question": "The diameter of a circle increases by 50 percent. If the original area is 25π, what is the new area of the circle?",
          "options": {
            "A": "54π",
            "B": "56.25π",
            "C": "55.35π",
            "D": "50π"
          },
          "correct_answer": "B",
          "explanation": "Area = 25π => πr^2 = 25π => r = 5. Radius increases by 50%, so new radius r' = 5 + 5(0.5) = 7.5. New Area = π(r')^2 = π(7.5)^2 = 56.25π."
        }
      ]
    },
    "section_d": {
      "section_title": "Section D: Higher Mathematics & Physics",
      "questions": [
        {
          "question_number": 1,
          "subject": "Higher Mathematics",
          "question": "The radius [ব্যাসার্ধ] of a circle is increasing at the rate of 2 m/s. When the radius is 5m then what is the rate of change of area [ক্ষেত্রফল পরিবর্তনের হার]?",
          "options": {
            "A": "10π m^2/s",
            "B": "15π m^2/s",
            "C": "20π m^2/s",
            "D": "40π m^2/s"
          },
          "correct_answer": "C",
          "explanation": "A = πr^2 => dA/dt = 2πr (dr/dt) = 2π × 5 × 2 = 20π m^2/s"
        },
        {
          "question_number": 2,
          "subject": "Higher Mathematics",
          "question": "What will be the enclosed area of 1st quadrant [প্রথম চতুর্ভাগে] bounded by y = sin x, y = cos x, x = π/4?",
          "options": {
            "A": "√2 - 1",
            "B": "2√2 - 1",
            "C": "1 - 1/√2",
            "D": "None"
          },
          "correct_answer": "A",
          "explanation": "∫_0^(π/4) (cos x - sin x) dx = [sin x + cos x]_0^(π/4) = (1/√2 + 1/√2) - (0 + 1) = 2/√2 - 1 = √2 - 1"
        },
        {
          "question_number": 3,
          "subject": "Higher Mathematics",
          "question": "If F(x) = (e^x + e^-x)/(e^x - e^-x), then F(ln2) = ?",
          "options": {
            "A": "5/3",
            "B": "(e^2x + 1)/(e^2x - 1)",
            "C": "(e + 1)/4",
            "D": "None"
          },
          "correct_answer": "A",
          "explanation": "F(x) = (e^2x + 1)/(e^2x - 1). F(ln2) = (e^(2ln2) + 1)/(e^(2ln2) - 1) = (2^2 + 1)/(2^2 - 1) = 5/3"
        },
        {
          "question_number": 4,
          "subject": "Higher Mathematics",
          "question": "Which one of the following formula is correct?",
          "options": {
            "A": "A^-1 = adj(A)/A",
            "B": "A^-1 = adj(A)/|A|",
            "C": "A^-1 = |A|/adj(A)",
            "D": "A^-1 = |A|·adj(A)"
          },
          "correct_answer": "B",
          "explanation": "The formula for the inverse matrix of a matrix is: A^-1 = adj(A)/|A|"
        },
        {
          "question_number": 5,
          "subject": "Higher Mathematics",
          "question": "What is the value of lim_{x->0} (e^2x - 1)/sin3x?",
          "options": {
            "A": "3/2",
            "B": "2/3",
            "C": "6",
            "D": "1/6"
          },
          "correct_answer": "B",
          "explanation": "lim_{x->0} (e^2x - 1)/sin3x = lim_{x->0} [(e^2x - 1)/(2x)] × [3x / sin3x] × (2/3) = 1 × 1 × (2/3) = 2/3"
        },
        {
          "question_number": 6,
          "subject": "Physics",
          "question": "If two vectors bi + 3j - k and i + 2aj - 2k are parallel to each other then what is the value of a?",
          "options": {
            "A": "3",
            "B": "-3",
            "C": "6",
            "D": "-6"
          },
          "correct_answer": "A",
          "explanation": "For parallel vectors, ratios of corresponding components are equal: b/1 = 3/(2a) = -1/(-2) = 1/2. So 3/(2a) = 1/2 => 2a = 6 => a = 3."
        },
        {
          "question_number": 7,
          "subject": "Physics",
          "question": "In the vector i + 6j - 8k, what is the length in yz plane?",
          "options": {
            "A": "√10",
            "B": "2√10",
            "C": "2√5",
            "D": "10"
          },
          "correct_answer": "D",
          "explanation": "Length in yz-plane = √(y^2 + z^2) = √(6^2 + (-8)^2) = √(36 + 64) = √100 = 10"
        },
        {
          "question_number": 8,
          "subject": "Physics",
          "question": "The momentum [ভরবেগ] of an object of mass 100 kg is 200 kgm/s. What is kinetic energy [গতিশক্তি]?",
          "options": {
            "A": "200 J",
            "B": "400 J",
            "C": "600 J",
            "D": "800 J"
          },
          "correct_answer": "A",
          "explanation": "E_k = p^2 / (2m) = 200^2 / (2 × 100) = 40000 / 200 = 200 J"
        },
        {
          "question_number": 9,
          "subject": "Physics",
          "question": "What should be the mass of the truck if we want to keep the truck mobile in the velocity of 50m/s with the momentum of 1.25 × 10^5 kgm/s?",
          "options": {
            "A": "250 kg",
            "B": "2500 kg",
            "C": "25000",
            "D": "250000 kg"
          },
          "correct_answer": "B",
          "explanation": "Momentum P = mv => m = P / v = (1.25 × 10^5) / 50 = 125000 / 50 = 2500 kg"
        },
        {
          "question_number": 10,
          "subject": "Physics",
          "question": "What is the value of g at the centre of earth?",
          "options": {
            "A": "0 ms^-1",
            "B": "0 ms^-2",
            "C": "1 ms^-1",
            "D": "1 ms^-2"
          },
          "correct_answer": "B",
          "explanation": "Gravitational acceleration g is zero at the center of the earth (0 ms^-2)."
        }
      ]
    },
    "section_e": {
      "section_title": "Section E: Biology & Chemistry",
      "questions": [
        {
          "question_number": 1,
          "subject": "Biology",
          "question": "The element responsible for the emulsification of fatty foods is -",
          "options": {
            "A": "Bile salt",
            "B": "Bile acid",
            "C": "Calcium chloride",
            "D": "Phaeophytin"
          },
          "correct_answer": "A",
          "explanation": "Bile salts (sodium glycocholate and sodium taurocholate) emulsify fats in the small intestine, breaking them into smaller droplets for lipase action."
        },
        {
          "question_number": 2,
          "subject": "Biology",
          "question": "The stem medulla of monocots is composed of which cells?",
          "options": {
            "A": "Parenchyma",
            "B": "Aerenchyma",
            "C": "Collenchyma",
            "D": "Sclerenchyma"
          },
          "correct_answer": "A",
          "explanation": "The ground tissue / medulla of monocot stems is made of parenchyma cells."
        },
        {
          "question_number": 3,
          "subject": "Biology",
          "question": "Which valve connects the coronary sinus and the right atrium?",
          "options": {
            "A": "Thebesian",
            "B": "Tricuspid",
            "C": "Bicuspid",
            "D": "Aortic"
          },
          "correct_answer": "A",
          "explanation": "The Thebesian valve guards the opening of the coronary sinus into the right atrium."
        },
        {
          "question_number": 4,
          "subject": "Biology",
          "question": "Where is most of the food digested?",
          "options": {
            "A": "Caecum",
            "B": "Duodenum",
            "C": "Stomach",
            "D": "Jejunum"
          },
          "correct_answer": "D",
          "explanation": "The jejunum of the small intestine is where the maximum chemical digestion and absorption of nutrients take place."
        },
        {
          "question_number": 5,
          "subject": "Biology",
          "question": "Which one is not the vestigial organ of the human body?",
          "options": {
            "A": "Nails",
            "B": "Appendix",
            "C": "Nictitating membrane",
            "D": "Coccyx"
          },
          "correct_answer": "A",
          "explanation": "Nails are functional protective epidermal appendages in humans, not vestigial organs."
        },
        {
          "question_number": 6,
          "subject": "Chemistry",
          "question": "e^- number of NO3^- -",
          "options": {
            "A": "32",
            "B": "48",
            "C": "50",
            "D": "64"
          },
          "correct_answer": "A",
          "explanation": "The formula for the calculation of the total number of e^- of NO3^- is = (1 × N e^-) + (3 × O e^-) + 1 = (1 × 7) + (3 × 8) + 1 = 32"
        },
        {
          "question_number": 7,
          "subject": "Chemistry",
          "question": "Which greenhouse gas has the highest concentration in the atmosphere?",
          "options": {
            "A": "CH4",
            "B": "CO2",
            "C": "O3",
            "D": "CFC"
          },
          "correct_answer": "B",
          "explanation": "CO2 is the greenhouse gas with the highest concentration emitted by human activities into the atmosphere."
        },
        {
          "question_number": 8,
          "subject": "Chemistry",
          "question": "Water gas + H2 (ZnO/Cr2O3) -> \"?\"",
          "options": {
            "A": "CH3OH",
            "B": "HCHO",
            "C": "CH3CHO",
            "D": "CH3COOH"
          },
          "correct_answer": "A",
          "explanation": "CO + H2 + H2 --(ZnO/Cr2O3)--> CH3OH [Water gas = (CO + H2)]. The reaction of water gas (CO + H2) + H2 in presence of the catalyst Cr2O3/ZnO is used for the manufacture of methanol (CH3OH)."
        },
        {
          "question_number": 9,
          "subject": "Chemistry",
          "question": "Molarity of 7% HNO3 -",
          "options": {
            "A": "2.13M",
            "B": "1.11M",
            "C": "6.45M",
            "D": "0.11M"
          },
          "correct_answer": "B",
          "explanation": "S = (% × 10) / M = (7 × 10) / 63 = 1.11M [Molecular mass of HNO3, M = 1 + 14 + 16 × 3 = 63]"
        },
        {
          "question_number": 10,
          "subject": "Chemistry",
          "question": "MnO2 + HCl -> MnCl2 + H2O + Cl2. Balance the reaction.",
          "options": {
            "A": "MnO2 + 2HCl -> MnCl2 + 2H2O + Cl2",
            "B": "MnO2 + HCl -> MnCl2 + 2H2O + Cl2",
            "C": "MnO2 + 3HCl -> MnCl2 + H2O + Cl2",
            "D": "MnO2 + 4HCl -> MnCl2 + 2H2O + Cl2"
          },
          "correct_answer": "D",
          "explanation": "MnO2 + 4HCl -> MnCl2 + 2H2O + Cl2 is the balanced chemical equation."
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
          "topic": "A family sharing a delicious meal at a picnic."
        },
        {
          "question_number": 2,
          "type": "narrative_description",
          "instructions": "Write a brief narration in Bangla or English about the topic below to describe in your own words.",
          "topic": "A busy evening metro station crowded by students and job holders."
        }
      ]
    }
  }
}

with open(r"D:\Prep404\extracted_bracu_data\tests\model_test_27.json", "w", encoding="utf-8") as f:
    json.dump(model_test_27, f, indent=2, ensure_ascii=False)
print("Successfully saved model_test_27.json")
