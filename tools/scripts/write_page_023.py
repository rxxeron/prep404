import json

questions = [
  {
    "question_number": 94,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "Biology",
    "unit": "A Unit",
    "stem_bn": "কোনটি মিথোজীবীর ক্ষেত্রে সত্য?",
    "stem_en": "Which is true in the case of mutualism?",
    "options": [
      { "label": "a", "text_bn": "একজন উপকৃত", "text_en": "One benefits" },
      { "label": "b", "text_bn": "উভয়েই উপকৃত", "text_en": "Both benefit" },
      { "label": "c", "text_bn": "উভয়েই অপকৃত", "text_en": "Both harmed" },
      { "label": "d", "text_bn": "একজন অপকৃত", "text_en": "One harmed" }
    ],
    "correct_option": "b",
    "correct_answer_text": "উভয়েই উপকৃত",
    "explanation_bn": "মিথোজীবিতায় (Mutualism) দুটি ভিন্ন প্রজাতির জীব একসাথে বসবাস করে এবং উভয়েই পরস্পরের দ্বারা উপকৃত হয়।",
    "explanation_en": "In mutualism, both interacting biological species derive mutual benefit from the association.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 95,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "Biology",
    "unit": "A Unit",
    "stem_bn": "ভাইরাসের আক্রমণে দেহে স্বতঃস্ফূর্তভাবে তৈরি হয় কোনটি?",
    "stem_en": "Which substance is produced spontaneously by host cells in response to viral infection?",
    "options": [
      { "label": "a", "text_bn": "ইন্টারফেরন", "text_en": "Interferon" },
      { "label": "b", "text_bn": "হিস্টোন", "text_en": "Histone" },
      { "label": "c", "text_bn": "এন্টিজেন", "text_en": "Antigen" },
      { "label": "d", "text_bn": "লাইসোজোম", "text_en": "Lysosome" }
    ],
    "correct_option": "a",
    "correct_answer_text": "ইন্টারফেরন",
    "explanation_bn": "ভাইরাস আক্রান্ত পোষক কোষ থেকে ইন্টারফেরন নামক গ্লাইকোপ্রোটিন নিঃসৃত হয়ে সুস্থ কোষকে ভাইরাস আক্রমণ থেকে রক্ষা করে।",
    "explanation_en": "Interferons are signaling cytokines released by viral-infected host cells to trigger antiviral defenses in neighboring cells.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 96,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "Biology",
    "unit": "A Unit",
    "stem_bn": "পনির তৈরিতে ব্যবহৃত এনজাইমের নাম-",
    "stem_en": "The name of the enzyme used in cheese production is-",
    "options": [
      { "label": "a", "text_bn": "পেকটিন", "text_en": "Pectin" },
      { "label": "b", "text_bn": "রেনিন", "text_en": "Rennin" },
      { "label": "c", "text_bn": "ক্যাটালেজ", "text_en": "Catalase" },
      { "label": "d", "text_bn": "পেপেইন", "text_en": "Papain" }
    ],
    "correct_option": "b",
    "correct_answer_text": "রেনিন",
    "explanation_bn": "দুধের প্রোটিন কেসিনকে জমাট বাঁধিয়ে ছানা ও পনির তৈরিতে রেনিন (বা কাইমোসিন) ব্যবহৃত হয়।",
    "explanation_en": "Rennin (chymosin) curdles milk casein during the manufacture of cheese.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 97,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "Biology",
    "unit": "A Unit",
    "stem_bn": "গ্লাইকোলাইসিস কোথায় সংঘটিত হয়?",
    "stem_en": "Where does glycolysis occur?",
    "options": [
      { "label": "a", "text_bn": "নিউক্লিয়াস", "text_en": "Nucleus" },
      { "label": "b", "text_bn": "মাইটোকন্ড্রিয়া", "text_en": "Mitochondria" },
      { "label": "c", "text_bn": "সাইটোপ্লাজম", "text_en": "Cytoplasm" },
      { "label": "d", "text_bn": "রাইবোজোম", "text_en": "Ribosome" }
    ],
    "correct_option": "c",
    "correct_answer_text": "সাইটোপ্লাজম",
    "explanation_bn": "শ্বসনের প্রথম পর্যায় গ্লাইকোলাইসিস কোষের সাইটোপ্লাজমে সম্পন্ন হয়।",
    "explanation_en": "Glycolysis takes place in the cytoplasm (cytosol) of the cell.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 98,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "Biology",
    "unit": "A Unit",
    "stem_bn": "কোনটি নগ্নবীজী উদ্ভিদ?",
    "stem_en": "Which of the following is a gymnosperm?",
    "options": [
      { "label": "a", "text_bn": "বাঁশ", "text_en": "Bamboo" },
      { "label": "b", "text_bn": "ধান", "text_en": "Paddy" },
      { "label": "c", "text_bn": "গম", "text_en": "Wheat" },
      { "label": "d", "text_bn": "সাইকাস", "text_en": "Cycas" }
    ],
    "correct_option": "d",
    "correct_answer_text": "সাইকাস",
    "explanation_bn": "সাইকাস (Cycas) একটি নগ্নবীজী (Gymnosperm) উদ্ভিদ। অন্যগুলো আবৃতবীজী একবীজপত্রী উদ্ভিদ।",
    "explanation_en": "Cycas is a gymnosperm; bamboo, paddy, and wheat are angiosperms.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 99,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "Biology",
    "unit": "A Unit",
    "stem_bn": "কমা আকৃতির ব্যাক্টেরিয়া কোনটি?",
    "stem_en": "Which of the following is a comma-shaped bacterium?",
    "options": [
      { "label": "a", "text_bn": "Spirillum", "text_en": "Spirillum" },
      { "label": "b", "text_bn": "Pseudomonas", "text_en": "Pseudomonas" },
      { "label": "c", "text_bn": "Vibrio", "text_en": "Vibrio" },
      { "label": "d", "text_bn": "Sarcina", "text_en": "Sarcina" }
    ],
    "correct_option": "c",
    "correct_answer_text": "Vibrio",
    "explanation_bn": "ভিব্রিও (যেমন Vibrio cholerae) ব্যাকটেরিয়াগুলো কমা আকৃতির হয়।",
    "explanation_en": "Vibrio species exhibit a characteristic comma-shaped morphology.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 100,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "Biology",
    "unit": "A Unit",
    "stem_bn": "সূর্যের আলোর কোন বর্ণালীতে সর্বাধিক সালোকসংশ্লেষণ হয়?",
    "stem_en": "In which wavelength of sunlight does maximum photosynthesis occur?",
    "options": [
      { "label": "a", "text_bn": "সবুজ", "text_en": "Green" },
      { "label": "b", "text_bn": "নীল", "text_en": "Blue" },
      { "label": "c", "text_bn": "লাল", "text_en": "Red" },
      { "label": "d", "text_bn": "কমলা", "text_en": "Orange" }
    ],
    "correct_option": "c",
    "correct_answer_text": "লাল",
    "explanation_bn": "দৃশ্যমান আলোর লাল বর্ণালীতে (প্রায় ৬৮০ ন্যানোমিটার) সালোকসংশ্লেষণের হার সর্বাধিক হয়।",
    "explanation_en": "Red light provides optimal quantum yield for chlorophyll absorption and photosynthesis.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 87,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "Biology",
    "unit": "A Unit",
    "stem_bn": "কোন জৈব উপাদানে গ্লুটামিক এসিড থাকে?",
    "stem_en": "In which organic nutrient is glutamic acid found?",
    "options": [
      { "label": "a", "text_bn": "শর্করা", "text_en": "Carbohydrate" },
      { "label": "b", "text_bn": "আমিষ", "text_en": "Protein" },
      { "label": "c", "text_bn": "স্নেহ জাতীয়", "text_en": "Lipid" },
      { "label": "d", "text_bn": "ভিটামিন", "text_en": "Vitamin" }
    ],
    "correct_option": "b",
    "correct_answer_text": "আমিষ",
    "explanation_bn": "গ্লুটামিক এসিড একটি অ্যামিনো এসিড যা প্রোটিন বা আমিষের গাঠনিক উপাদান।",
    "explanation_en": "Glutamic acid is an amino acid that serves as a building block of proteins.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 88,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "Biology",
    "unit": "A Unit",
    "stem_bn": "প্রোটিনের অ্যামাইনো এসিডগুলো একে অপরের সাথে কোন বন্ধনে যুক্ত হয়?",
    "stem_en": "Which bond links amino acids together in proteins?",
    "options": [
      { "label": "a", "text_bn": "পেপটাইড", "text_en": "Peptide" },
      { "label": "b", "text_bn": "গ্লাইকোসাইডিক", "text_en": "Glycosidic" },
      { "label": "c", "text_bn": "এস্টার", "text_en": "Ester" },
      { "label": "d", "text_bn": "হাইড্রোজেন", "text_en": "Hydrogen" }
    ],
    "correct_option": "a",
    "correct_answer_text": "পেপটাইড",
    "explanation_bn": "একটি অ্যামিনো এসিডের -COOH ও অপর অ্যামিনো এসিডের -NH₂ মূলক মিলে পেপটাইড বন্ধন (-CO-NH-) গঠন করে।",
    "explanation_en": "Peptide bonds link consecutive amino acids together into polypeptide chains.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 90,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "Biology",
    "unit": "A Unit",
    "stem_bn": "প্রাণীর আচরণের বিজ্ঞানকে কী বলে?",
    "stem_en": "What is the scientific study of animal behavior called?",
    "options": [
      { "label": "a", "text_bn": "ইকোলজি", "text_en": "Ecology" },
      { "label": "b", "text_bn": "ইথোলজি", "text_en": "Ethology" },
      { "label": "c", "text_bn": "ইথনোজুওলজি", "text_en": "Ethnozoology" },
      { "label": "d", "text_bn": "এনিমেল বিহেভিওর", "text_en": "Animal behavior" }
    ],
    "correct_option": "b",
    "correct_answer_text": "ইথোলজি",
    "explanation_bn": "প্রাণীর স্বভাব ও আচরণ সম্পর্কিত বিজ্ঞানকে ইথোলজি (Ethology) বলা হয়।",
    "explanation_en": "Ethology is the scientific study of animal behavior under natural conditions.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 93,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "Biology",
    "unit": "A Unit",
    "stem_bn": "মানব মস্তিষ্কের সবচেয়ে বড় অংশের নাম কী?",
    "stem_en": "What is the largest part of the human brain?",
    "options": [
      { "label": "a", "text_bn": "সেরেব্রাম", "text_en": "Cerebrum" },
      { "label": "b", "text_bn": "সেরিবেলাম", "text_en": "Cerebellum" },
      { "label": "c", "text_bn": "মেডুলা অবলাংগাটা", "text_en": "Medulla oblongata" },
      { "label": "d", "text_bn": "মধ্যমস্তিষ্ক", "text_en": "Midbrain" }
    ],
    "correct_option": "a",
    "correct_answer_text": "সেরেব্রাম",
    "explanation_bn": "সেরেব্রাম (গুরুমস্তিষ্ক) মানব মস্তিষ্কের সর্ববৃহৎ অংশ যা মোট মস্তিষ্কের প্রায় ৮০% দখল করে।",
    "explanation_en": "The cerebrum comprises about 80% of human brain mass and is its largest part.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 101,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "ICT",
    "unit": "A Unit",
    "stem_bn": "প্রোগ্রাম ফ্লোচার্টে হীরক/রম্বস প্রতীকটি কী নির্দেশ করে?",
    "stem_en": "What does the diamond/rhombus symbol represent in a program flowchart?",
    "options": [
      { "label": "a", "text_bn": "সিদ্ধান্ত", "text_en": "Decision" },
      { "label": "b", "text_bn": "লুপ", "text_en": "Loop" },
      { "label": "c", "text_bn": "সাবরুটিন", "text_en": "Subroutine" },
      { "label": "d", "text_bn": "শেষ", "text_en": "End" }
    ],
    "correct_option": "a",
    "correct_answer_text": "সিদ্ধান্ত",
    "explanation_bn": "ফ্লোচার্টে রম্বস বা হীরক আকৃতির প্রতীক সিদ্ধান্ত গ্রহণ (Decision) বা শর্ত পরীক্ষাকে নির্দেশ করে।",
    "explanation_en": "The diamond symbol represents a decision/conditional branch in a flowchart.",
    "has_figure": True,
    "figure": {
      "tikz": "\\begin{tikzpicture}\n  \\draw[thick] (0,0.6) -- (1,0) -- (0,-0.6) -- (-1,0) -- cycle;\n  \\node at (0,0) {?};\n\\end{tikzpicture}",
      "svg": "<svg width=\"80\" height=\"60\" viewBox=\"0 0 80 60\" xmlns=\"http://www.w3.org/2000/svg\"><polygon points=\"40,5 75,30 40,55 5,30\" fill=\"#f5f5f5\" stroke=\"black\" stroke-width=\"1.5\"/><text x=\"36\" y=\"35\" font-size=\"14\" font-family=\"Arial\">?</text></svg>"
    }
  },
  {
    "question_number": 102,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "ICT",
    "unit": "A Unit",
    "stem_bn": "for (i=2; i<=5; i++) { if(i==3) printf(\"Welcome to University!\"); } এই প্রোগ্রাম অংশটিতে 'printf()' স্টেটমেন্টটি কতবার এক্সিকিউট হবে?",
    "stem_en": "In for (i=2; i<=5; i++) { if(i==3) printf(\"Welcome to University!\"); }, how many times will printf() be executed?",
    "options": [
      { "label": "a", "text_bn": "1", "text_en": "1" },
      { "label": "b", "text_bn": "2", "text_en": "2" },
      { "label": "c", "text_bn": "4", "text_en": "4" },
      { "label": "d", "text_bn": "5", "text_en": "5" }
    ],
    "correct_option": "a",
    "correct_answer_text": "1",
    "explanation_bn": "i এর মান 2, 3, 4, 5 এর জন্য লুপটি ঘুরবে, কিন্তু কেবল i == 3 হলে শর্তটি সত্য হবে। তাই printf() মাত্র ১ বার চলবে।",
    "explanation_en": "The loop runs for i = 2, 3, 4, 5. The condition i == 3 is true only once.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 103,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "ICT",
    "unit": "A Unit",
    "stem_bn": "C ভাষায় (1/2 + pow(8, 0) + 5%2 + 10) এর মান পূর্ণ সংখ্যায় কত?",
    "stem_en": "In C language, what is the integer value of (1/2 + pow(8, 0) + 5%2 + 10)?",
    "options": [
      { "label": "a", "text_bn": "12", "text_en": "12" },
      { "label": "b", "text_bn": "13", "text_en": "13" },
      { "label": "c", "text_bn": "19", "text_en": "19" },
      { "label": "d", "text_bn": "20", "text_en": "20" }
    ],
    "correct_option": "a",
    "correct_answer_text": "12",
    "explanation_bn": "C ভাষায় পূর্ণসংখ্যায় ভাগ $1/2 = 0$ (অথবা ভগ্নাংশে $0.5$); $\\text{pow}(8, 0) = 1$; $5\\%2 = 1$। সমষ্টি $= 0 + 1 + 1 + 10 = 12$।",
    "explanation_en": "Integer division 1/2 = 0, pow(8,0) = 1, 5%2 = 1. Total = 0 + 1 + 1 + 10 = 12.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 104,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "ICT",
    "unit": "A Unit",
    "stem_bn": "কোন ডিভাইসটিতে ডাটা ফিল্টারিং সম্ভব?",
    "stem_en": "In which device is data filtering possible?",
    "options": [
      { "label": "a", "text_bn": "সুইচ", "text_en": "Switch" },
      { "label": "b", "text_bn": "হাব", "text_en": "Hub" },
      { "label": "c", "text_bn": "রিপিটার", "text_en": "Repeater" },
      { "label": "d", "text_bn": "রাউটার", "text_en": "Router" }
    ],
    "correct_option": "a",
    "correct_answer_text": "সুইচ",
    "explanation_bn": "সুইচ MAC ঠিকানার ওপর ভিত্তি করে ডাটা প্যাকেট ফিল্টারিং ও নির্দিষ্ট পোর্টে ফরোয়ার্ড করতে পারে।",
    "explanation_en": "A network switch filters and forwards frames based on dynamic MAC address tables.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 105,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "ICT",
    "unit": "A Unit",
    "stem_bn": "কোন প্রজন্মের মোবাইল ফোনে LTE (Long Term Evolution) স্ট্যান্ডার্ড অন্তর্ভুক্ত করা হয়েছে?",
    "stem_en": "In which generation of mobile communication was the LTE standard introduced?",
    "options": [
      { "label": "a", "text_bn": "১ম", "text_en": "1st" },
      { "label": "b", "text_bn": "২য়", "text_en": "2nd" },
      { "label": "c", "text_bn": "৩য়", "text_en": "3rd" },
      { "label": "d", "text_bn": "৪র্থ", "text_en": "4th" }
    ],
    "correct_option": "d",
    "correct_answer_text": "৪র্থ",
    "explanation_bn": "LTE (Long Term Evolution) হলো চতুর্থ প্রজন্মের (4G) ওয়্যারলেস সেলুলার প্রযুক্তির মানদণ্ড।",
    "explanation_en": "LTE was introduced as the high-speed standard for fourth generation (4G) mobile communication.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 106,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "ICT",
    "unit": "A Unit",
    "stem_bn": "একটি Citizen Database-এ কোনটি প্রাইমারি-কী হতে পারে?",
    "stem_en": "Which attribute can be a primary key in a Citizen Database?",
    "options": [
      { "label": "a", "text_bn": "নাম", "text_en": "Name" },
      { "label": "b", "text_bn": "বয়স", "text_en": "Age" },
      { "label": "c", "text_bn": "ঠিকানা", "text_en": "Address" },
      { "label": "d", "text_bn": "NID নম্বর", "text_en": "NID Number" }
    ],
    "correct_option": "d",
    "correct_answer_text": "NID নম্বর",
    "explanation_bn": "প্রতিটি নাগরিকের জাতীয় পরিচয়পত্র (NID) নম্বর অনন্য ও অপরিবর্তনীয় হওয়ায় এটি প্রাইমারি-কী হিসেবে উপযুক্ত।",
    "explanation_en": "NID number is uniquely assigned to every individual citizen, making it the appropriate primary key.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 107,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "ICT",
    "unit": "A Unit",
    "stem_bn": "প্রোগ্রামের ভুলত্রুটি খুঁজে বের করে তা সংশোধনের পদ্ধতিকে কী বলে?",
    "stem_en": "What is the process of finding and fixing errors in a program called?",
    "options": [
      { "label": "a", "text_bn": "এনকোডিং", "text_en": "Encoding" },
      { "label": "b", "text_bn": "ডিবাগিং", "text_en": "Debugging" },
      { "label": "c", "text_bn": "কোডিং", "text_en": "Coding" },
      { "label": "d", "text_bn": "ডিকোডিং", "text_en": "Decoding" }
    ],
    "correct_option": "b",
    "correct_answer_text": "ডিবাগিং",
    "explanation_bn": "সফটওয়্যার কোডে থাকা ভুল বা বাগ খুঁজে বের করে তা সংশোধন করার প্রক্রিয়াকে ডিবাগিং বলা হয়।",
    "explanation_en": "Debugging is the systematic process of finding and removing bugs or errors from source code.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 108,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "ICT",
    "unit": "A Unit",
    "stem_bn": "HTML কোড <p>CH<sub>3</sub>CH</p> এর ফলাফল কোনটি?",
    "stem_en": "What is the rendered output of the HTML code <p>CH<sub>3</sub>CH</p>?",
    "options": [
      { "label": "a", "text_bn": "CH3CH", "text_en": "CH3CH" },
      { "label": "b", "text_bn": "CH₃CH", "text_en": "CH₃CH" },
      { "label": "c", "text_bn": "CH³CH", "text_en": "CH³CH" },
      { "label": "d", "text_bn": "CH", "text_en": "CH" }
    ],
    "correct_option": "b",
    "correct_answer_text": "CH₃CH",
    "explanation_bn": "HTML-এ <sub> ট্যাগটি সাবস্ক্রিপ্ট টেক্সট রেন্ডার করে, তাই '3' হরফটি নিচে প্রদর্শিত হয়ে CH₃CH হবে।",
    "explanation_en": "The <sub> tag renders text in subscript format, producing CH₃CH.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 109,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "ICT",
    "unit": "A Unit",
    "stem_bn": "কোনটি এসিনক্রোনাস কাউন্টার?",
    "stem_en": "Which of the following is an asynchronous counter?",
    "options": [
      { "label": "a", "text_bn": "রিং কাউন্টার", "text_en": "Ring counter" },
      { "label": "b", "text_bn": "MOD-10 কাউন্টার", "text_en": "MOD-10 counter" },
      { "label": "c", "text_bn": "রিপল কাউন্টার", "text_en": "Ripple counter" },
      { "label": "d", "text_bn": "সবগুলো", "text_en": "All of them" }
    ],
    "correct_option": "c",
    "correct_answer_text": "রিপল কাউন্টার",
    "explanation_bn": "রিপল কাউন্টার একটি এসিনক্রোনাস কাউন্টার, যেখানে পূর্ববর্তী ফ্লিপ-ফ্লপের আউটপুট পরবর্তী ফ্লিপ-ফ্লপের ক্লক হিসেবে কাজ করে।",
    "explanation_en": "A ripple counter is asynchronous because the clock input ripples through subsequent flip-flops sequentially.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 110,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "ICT",
    "unit": "A Unit",
    "stem_bn": "(1F)₁₆ এর সাথে 1 যোগ করলে যোগফল কত হবে?",
    "stem_en": "What is the result of adding 1 to (1F)₁₆ in hexadecimal?",
    "options": [
      { "label": "a", "text_bn": "(HF)₁₆", "text_en": "(HF)₁₆" },
      { "label": "b", "text_bn": "(2F)₁₆", "text_en": "(2F)₁₆" },
      { "label": "c", "text_bn": "(20)₁₆", "text_en": "(20)₁₆" },
      { "label": "d", "text_bn": "(21)₁₆", "text_en": "(21)₁₆" }
    ],
    "correct_option": "c",
    "correct_answer_text": "(20)₁₆",
    "explanation_bn": "হেক্সাডেসিমেল পদ্ধতিতে F + 1 = 16 = (10)₁₆। সুতরাং (1F)₁₆ + 1 = (20)₁₆।",
    "explanation_en": "In base 16, F + 1 = (10)₁₆, with carry 1 added to 1 yielding (20)₁₆.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 111,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "ICT",
    "unit": "A Unit",
    "stem_bn": "বাংলা বর্ণমালা কোন কোডের অন্তর্ভুক্ত?",
    "stem_en": "Under which character encoding standard is the Bengali alphabet included?",
    "options": [
      { "label": "a", "text_bn": "BCD", "text_en": "BCD" },
      { "label": "b", "text_bn": "ASCII", "text_en": "ASCII" },
      { "label": "c", "text_bn": "UNICODE", "text_en": "UNICODE" },
      { "label": "d", "text_bn": "EBCDIC", "text_en": "EBCDIC" }
    ],
    "correct_option": "c",
    "correct_answer_text": "UNICODE",
    "explanation_bn": "বিশ্বের সকল ভাষার বর্ণকে একটি সর্বজনীন মানে স্থান দিতে ১৬ বা ৩২ বিটের ইউনিকোড (UNICODE) ব্যবহৃত হয়।",
    "explanation_en": "Unicode is the universal character set containing letters of all writing systems including Bengali.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 112,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "ICT",
    "unit": "A Unit",
    "stem_bn": "UPDATE এবং ALTER কমান্ডদ্বয় যথাক্রমে কোন ধরনের স্টেটমেন্ট?",
    "stem_en": "UPDATE and ALTER commands are which types of statements respectively?",
    "options": [
      { "label": "a", "text_bn": "DML ও DDL", "text_en": "DML and DDL" },
      { "label": "b", "text_bn": "DDL ও DDL", "text_en": "DDL and DDL" },
      { "label": "c", "text_bn": "DDL ও DML", "text_en": "DDL and DML" },
      { "label": "d", "text_bn": "DML ও DML", "text_en": "DML and DML" }
    ],
    "correct_option": "a",
    "correct_answer_text": "DML ও DDL",
    "explanation_bn": "UPDATE কমান্ড টেবিলের ডেটা পরিবর্তনের জন্য (DML) এবং ALTER কমান্ড টেবিলের গঠন পরিবর্তনের জন্য (DDL) ব্যবহৃত হয়।",
    "explanation_en": "UPDATE is a Data Manipulation Language (DML) statement while ALTER is Data Definition Language (DDL).",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 113,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "ICT",
    "unit": "A Unit",
    "stem_bn": "WiMAX প্রযুক্তিতে ব্যাপ্ত এলাকা (মিটারে) কত?",
    "stem_en": "What is the coverage range (in meters) of WiMAX technology?",
    "options": [
      { "label": "a", "text_bn": "10-50", "text_en": "10-50" },
      { "label": "b", "text_bn": "100-500", "text_en": "100-500" },
      { "label": "c", "text_bn": "1000-5000", "text_en": "1000-5000" },
      { "label": "d", "text_bn": "10000-50000", "text_en": "10000-50000" }
    ],
    "correct_option": "d",
    "correct_answer_text": "10000-50000",
    "explanation_bn": "WiMAX একটি ওয়্যারলেস মেট্রোপলিটন এরিয়া নেটওয়ার্ক (MAN) যার কাভারেজ ব্যাপ্তি ১০ থেকে ৫০ কিলোমিটার (১০,০০০ থেকে ৫০,০০০ মিটার)।",
    "explanation_en": "WiMAX MAN technology delivers broad coverage ranging from 10 to 50 km (10,000 to 50,000 meters).",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 114,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "ICT",
    "unit": "A Unit",
    "stem_bn": "কোন সংখ্যাটি সবচেয়ে বড়?",
    "stem_en": "Which number is the largest?",
    "options": [
      { "label": "a", "text_bn": "(100000)₂", "text_en": "(100000)₂" },
      { "label": "b", "text_bn": "(32)₁₀", "text_en": "(32)₁₀" },
      { "label": "c", "text_bn": "(40)₈", "text_en": "(40)₈" },
      { "label": "d", "text_bn": "(24)₁₆", "text_en": "(24)₁₆" }
    ],
    "correct_option": "d",
    "correct_answer_text": "(24)₁₆",
    "explanation_bn": "দশমিকে রূপান্তর:\n(100000)₂ = 32₁₀\n(32)₁₀ = 32₁₀\n(40)₈ = 4 × 8 = 32₁₀\n(24)₁₆ = 2 × 16 + 4 = 36₁₀। অতএব (24)₁₆ বৃহত্তম।",
    "explanation_en": "Decimal values: (100000)₂ = 32, (32)₁₀ = 32, (40)₈ = 32, (24)₁₆ = 36. Hence (24)₁₆ is greatest.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 115,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "ICT",
    "unit": "A Unit",
    "stem_bn": "কোনটি সোর্স কোডকে মেশিন কোডে রূপান্তরিত করে?",
    "stem_en": "Which converts source code into machine code?",
    "options": [
      { "label": "a", "text_bn": "কম্পাইলার", "text_en": "Compiler" },
      { "label": "b", "text_bn": "ইন্টারপ্রেটার", "text_en": "Interpreter" },
      { "label": "c", "text_bn": "অ্যাসেম্বলার", "text_en": "Assembler" },
      { "label": "d", "text_bn": "সবকটি", "text_en": "All of them" }
    ],
    "correct_option": "d",
    "correct_answer_text": "সবকটি",
    "explanation_bn": "কম্পাইলার, ইন্টারপ্রেটার এবং অ্যাসেম্বলার তিনটিই অনুবাদক প্রোগ্রাম যা সোর্স বা অ্যাসেম্বলি কোডকে মেশিন ভাষায় রূপান্তর করে।",
    "explanation_en": "Compilers, interpreters, and assemblers all translate written source code into binary machine code.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 116,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "ICT",
    "unit": "A Unit",
    "stem_bn": "কোনটি অনলাইন ভিডিও মিটিং প্ল্যাটফর্ম নয়?",
    "stem_en": "Which of the following is not a dedicated online video meeting platform?",
    "options": [
      { "label": "a", "text_bn": "হোয়াটসঅ্যাপ", "text_en": "WhatsApp" },
      { "label": "b", "text_bn": "ওয়েবেক্স", "text_en": "WebEx" },
      { "label": "c", "text_bn": "জুম", "text_en": "Zoom" },
      { "label": "d", "text_bn": "গুগল মিট", "text_en": "Google Meet" }
    ],
    "correct_option": "a",
    "correct_answer_text": "হোয়াটসঅ্যাপ",
    "explanation_bn": "ওয়েবেক্স, জুম ও গুগল মিট মূলত ডেডিকেটেড ভিডিও মিটিং ও কনফারেন্সিং প্ল্যাটফর্ম, পক্ষান্তরে হোয়াটসঅ্যাপ একটি ইনস্ট্যান্ট মেসেজিং অ্যাপ।",
    "explanation_en": "WhatsApp is primarily an instant messaging application, while the others are specialized video meeting platforms.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 117,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "ICT",
    "unit": "A Unit",
    "stem_bn": "(AB) · (A + B) এর সরলীকৃত মান কত?",
    "stem_en": "What is the simplified value of (AB) · (A + B)?",
    "options": [
      { "label": "a", "text_bn": "A + B", "text_en": "A + B" },
      { "label": "b", "text_bn": "AB", "text_en": "AB" },
      { "label": "c", "text_bn": "Ā + B̄", "text_en": "Ā + B̄" },
      { "label": "d", "text_bn": "A ⊕ B", "text_en": "A ⊕ B" }
    ],
    "correct_option": "b",
    "correct_answer_text": "AB",
    "explanation_bn": "$$(AB)(A+B) = (AB)A + (AB)B = AB + AB = AB$$",
    "explanation_en": "$$(AB)(A+B) = ABA + ABB = AB + AB = AB$$",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 118,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "ICT",
    "unit": "A Unit",
    "stem_bn": "কোনটি ডাটাবেজের সবচেয়ে বড় ডাটা টাইপ?",
    "stem_en": "Which is the largest data type in MS Access database?",
    "options": [
      { "label": "a", "text_bn": "টেক্সট", "text_en": "Text" },
      { "label": "b", "text_bn": "নাম্বার", "text_en": "Number" },
      { "label": "c", "text_bn": "কারেন্সি", "text_en": "Currency" },
      { "label": "d", "text_bn": "মেমো", "text_en": "Memo" }
    ],
    "correct_option": "d",
    "correct_answer_text": "মেমো",
    "explanation_bn": "ডাটাবেজে মেমো (বা লং টেক্সট) ফিল্ডে ৬৫,৫৩৬ বা তদূর্ধ্ব সংখ্যক ক্যারেক্টার সংরক্ষণ করা যায়, যা টেক্সট ফিল্ডের (২৫৫ ক্যারেক্টার) চেয়ে অনেক বড়।",
    "explanation_en": "Memo (long text) holds up to 65,536 alphanumeric characters, making it the largest among standard fields.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 119,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "ICT",
    "unit": "A Unit",
    "stem_bn": "লুপ শেষ হবার পূর্বেই লুপ থেকে বের হওয়ার জন্য C ভাষায় কোন স্টেটমেন্ট ব্যবহৃত হয়?",
    "stem_en": "Which statement is used in C language to terminate and exit from a loop prematurely?",
    "options": [
      { "label": "a", "text_bn": "continue;", "text_en": "continue;" },
      { "label": "b", "text_bn": "goto;", "text_en": "goto;" },
      { "label": "c", "text_bn": "break;", "text_en": "break;" },
      { "label": "d", "text_bn": "getch;", "text_en": "getch;" }
    ],
    "correct_option": "c",
    "correct_answer_text": "break;",
    "explanation_bn": "লুপের স্বাভাবিক সমাপ্তির পূর্বেই তাৎক্ষণিকভাবে লুপ ভেঙে বেরিয়ে আসার জন্য break; স্টেটমেন্ট ব্যবহৃত হয়।",
    "explanation_en": "The break statement unconditionally terminates the execution of the nearest enclosing loop.",
    "has_figure": False,
    "figure": None
  },
  {
    "question_number": 120,
    "institution": "GST Cluster Universities (গুচ্ছভুক্ত বিশ্ববিদ্যালয়সমূহ)",
    "academic_session": "2020-2021",
    "subject": "ICT",
    "unit": "A Unit",
    "stem_bn": "অদ্বিতীয়ভাবে একজন ব্যক্তিকে সনাক্ত করার জন্য কোন তথ্যটি ব্যবহৃত হয় না?",
    "stem_en": "Which biological trait is not used to uniquely identify an individual?",
    "options": [
      { "label": "a", "text_bn": "চোখের মণি", "text_en": "Pupil of the eye" },
      { "label": "b", "text_bn": "কণ্ঠস্বর", "text_en": "Voice" },
      { "label": "c", "text_bn": "আঙুলের ছাপ", "text_en": "Fingerprint" },
      { "label": "d", "text_bn": "ডিএনএ", "text_en": "DNA" }
    ],
    "correct_option": "a",
    "correct_answer_text": "চোখের মণি",
    "explanation_bn": "বায়োমেট্রিক্সে রেটিনা ও আইরিশ ব্যবহৃত হয়, কিন্তু চোখের মণি (pupil) আলোর তীব্রতার সাথে প্রতিনিয়ত সংকুচিত-প্রসারিত হওয়ায় এটি শনাক্তকরণে ব্যবহৃত হয় না।",
    "explanation_en": "The pupil expands and contracts dynamically based on light intensity, so it is not a biometric identifier like the iris, retina, DNA, or fingerprints.",
    "has_figure": False,
    "figure": None
  }
]

out_file = r'D:\Prep404\extracted_public_data\batches\GST_PYQ_page_023.json'
with open(out_file, 'w', encoding='utf-8') as f:
    json.dump(questions, f, ensure_ascii=False, indent=2)

print('Successfully wrote', len(questions), 'questions to', out_file)
