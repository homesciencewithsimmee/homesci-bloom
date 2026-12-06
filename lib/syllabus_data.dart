import 'package:flutter/material.dart';
import 'models_and_data.dart';

String _enNotes(String code, String title, String desc) => '''
  <div style="background:#FFF0F5; border-left:4px solid #C2185B; padding:12px; border-radius:10px; margin-bottom:14px;">
    <strong style="color:#880E4F;">Topic $code: $title</strong><br/>$desc
  </div>
  <h3 style="color:#6A1B9A;">Key Exam Focus Areas</h3>
  <ul>
    <li>Revise core concepts, definitions, and classifications covered under <strong>$title</strong>.</li>
    <li>Practice Match-the-Following, Assertion-Reason, and sequence questions from this topic.</li>
  </ul>
  <details style="background:#F3E5F5; padding:12px; border-radius:10px; margin-top:10px;">
    <summary style="font-weight:bold; color:#4A148C;">Tap to Reveal Revision Tip</summary>
    <p style="margin-top:8px;">Make sure you revise every sub-point mentioned in the syllabus: <em>$desc</em></p>
  </details>
''';

String _hiNotes(String code, String titleHi, String desc) => '''
  <div style="background:#FFF0F5; border-left:4px solid #C2185B; padding:12px; border-radius:10px; margin-bottom:14px;">
    <strong style="color:#880E4F;">टॉपिक $code: $titleHi</strong><br/>$desc
  </div>
  <h3 style="color:#6A1B9A;">परीक्षा के मुख्य बिंदु</h3>
  <ul>
    <li><strong>$titleHi</strong> के अंतर्गत मुख्य परिभाषाओं, सिद्धांतों और वर्गीकरण को अच्छी तरह दोहराएं।</li>
    <li>इस टॉपिक से सूची मिलान और अभिकथन-कारण प्रश्नों का नियमित अभ्यास करें।</li>
  </ul>
  <details style="background:#F3E5F5; padding:12px; border-radius:10px; margin-top:10px;">
    <summary style="font-weight:bold; color:#4A148C;">रिवीज़न ट्रिक देखने के लिए टैप करें</summary>
    <p style="margin-top:8px;">पाठ्यक्रम के सभी उप-बिंदुओं का क्रमबद्ध अध्ययन करें।</p>
  </details>
''';

SubTopic _sub({
  required String id,
  required String code,
  required String title,
  required String titleHi,
  required String desc,
  List<VideoItem>? videos,
  String? notesEn,
  String? notesHi,
  List<QuizQuestion>? mocks,
  List<QuizQuestion>? pyqs,
}) {
  return SubTopic(
    id: id,
    code: code,
    title: title,
    titleHi: titleHi,
    description: desc,
    videos: videos ??
        [
          VideoItem(
            title: 'Part 1: $title',
            youtubeVideoId: 'kKKM8Y-u7ds', // Replace with your YouTube Video ID
            duration: '20:10',
          ),
          VideoItem(
            title: 'Part 2: Revision & Exam Questions',
            youtubeVideoId: 'i7idZfS8t8w', // Replace with your YouTube Video ID
            duration: '14:25',
          ),
        ],
    notesContent: notesEn ?? _enNotes(code, title, desc),
    notesContentHi: notesHi ?? _hiNotes(code, titleHi, desc),
    mockQuestions: mocks ??
        [
          QuizQuestion(
            id: '${id}_m1',
            type: QuestionType.assertionReason,
            question: 'Read the following statements regarding "$title":',
            questionHi: '"$titleHi" के संदर्भ में निम्नलिखित कथन पढ़ें:',
            assertion:
                'Thorough preparation of $title strengthens conceptual accuracy in Home Science Paper II.',
            assertionHi:
                '$titleHi की गहन तैयारी गृह विज्ञान पेपर II में सटीकता बढ़ाती है।',
            reason:
                'UGC NET tests both theoretical depth and applied understanding across all syllabus units.',
            reasonHi:
                'UGC NET सभी यूनिट्स में सैद्धांतिक और व्यावहारिक समझ दोनों की जांच करता है।',
            options: const [
              'Both (A) and (R) are true and (R) is the correct explanation of (A)',
              'Both (A) and (R) are true but (R) is NOT the correct explanation of (A)',
              '(A) is true but (R) is false',
              '(A) is false but (R) is true',
            ],
            optionsHi: const [
              '(A) और (R) दोनों सत्य हैं तथा (R), (A) की सही व्याख्या है',
              '(A) और (R) दोनों सत्य हैं परंतु (R), (A) की सही व्याख्या नहीं है',
              '(A) सत्य है परंतु (R) असत्य है',
              '(A) असत्य है परंतु (R) सत्य है',
            ],
            correctIndex: 0,
            explanation: 'Both statements accurately reflect the Home Science Paper II exam pattern.',
            explanationHi: 'दोनों कथन गृह विज्ञान पेपर II परीक्षा पैटर्न के अनुरूप हैं।',
          ),
        ],
    pyqQuestions: pyqs ??
        [
          QuizQuestion(
            id: '${id}_p1',
            yearTag: 'UGC NET PYQ',
            type: QuestionType.mcq,
            question: 'Which topic covers: "$desc"?',
            questionHi: '"$desc" किस टॉपिक के अंतर्गत पढ़ाया जाता है?',
            options: [title, 'Unrelated General Topic', 'None of the above', 'Only Practical Lab'],
            optionsHi: [titleHi, 'असंबंधित सामान्य विषय', 'उपरोक्त में से कोई नहीं', 'केवल प्रैक्टिकल लैब'],
            correctIndex: 0,
            explanation: 'This forms the core syllabus coverage of $code $title.',
            explanationHi: 'यह $code $titleHi के मुख्य पाठ्यक्रम का हिस्सा है।',
          ),
        ],
  );
}

// ==========================================
// COMPLETE ACTUAL SYLLABUS: 13 UNITS & 59 TOPICS (FROM YOUR PDF!)
// ==========================================

final List<SyllabusUnit> actualHomeScienceUnits = [
  // UNIT 01 | Food Science
  SyllabusUnit(
    unitNumber: 1,
    romanNumeral: 'Unit 01',
    title: 'Food Science',
    titleHi: 'खाद्य विज्ञान (Food Science)',
    shortTitle: 'Food Science',
    icon: Icons.restaurant_menu_rounded,
    color: const Color(0xFFC2185B),
    subTopics: [
      _sub(
        id: 'u1_s1',
        code: '1.1',
        title: 'Food Groups',
        titleHi: 'खाद्य समूह (Food Groups)',
        desc: 'Classification of food items (carbohydrates, proteins, fats, vitamins, minerals, water, etc.), importance of a balanced diet.',
        notesEn: '''
          <div style="background:#FFF0F5; border-left:4px solid #C2185B; padding:12px; border-radius:10px; margin-bottom:14px;">
            <strong style="color:#880E4F;">1.1 Food Groups & Balanced Diet:</strong> Classification of food items (carbohydrates, proteins, fats, vitamins, minerals, water) and their role in daily health.
          </div>
          <h3 style="color:#880E4F;">ICMR Basic Five Food Groups</h3>
          <table border="1" cellpadding="8" style="border-collapse:collapse; width:100%; border-color:#F8BBD0;">
            <tr style="background:#FCE4EC; color:#880E4F;"><th>Food Group</th><th>Main Nutrients</th></tr>
            <tr><td><strong>1. Cereals & Millets</strong></td><td>Energy, Carbohydrates, B-vitamins</td></tr>
            <tr><td><strong>2. Pulses & Legumes</strong></td><td>Proteins, Fiber, Iron</td></tr>
            <tr><td><strong>3. Milk & Meat Products</strong></td><td>High-quality Protein, Calcium, B12</td></tr>
            <tr><td><strong>4. Fruits & Vegetables</strong></td><td>Vitamins, Minerals, Antioxidants</td></tr>
            <tr><td><strong>5. Fats & Sugars</strong></td><td>Concentrated Energy, Essential Fatty Acids</td></tr>
          </table>
        ''',
        notesHi: '''
          <div style="background:#FFF0F5; border-left:4px solid #C2185B; padding:12px; border-radius:10px; margin-bottom:14px;">
            <strong style="color:#880E4F;">1.1 खाद्य समूह और संतुलित आहार:</strong> खाद्य पदार्थों का वर्गीकरण (कार्बोहाइड्रेट, प्रोटीन, वसा, विटामिन, खनिज, जल) और संतुलित आहार का महत्व।
          </div>
          <h3 style="color:#880E4F;">ICMR के पांच मूल खाद्य समूह</h3>
          <table border="1" cellpadding="8" style="border-collapse:collapse; width:100%; border-color:#F8BBD0;">
            <tr style="background:#FCE4EC; color:#880E4F;"><th>खाद्य समूह</th><th>मुख्य पोषक तत्व</th></tr>
            <tr><td><strong>1. अनाज और मोटे अनाज</strong></td><td>ऊर्जा, कार्बोहाइड्रेट, विटामिन B</td></tr>
            <tr><td><strong>2. दालें और फलियाँ</strong></td><td>प्रोटीन, फाइबर, आयरन</td></tr>
            <tr><td><strong>3. दूध और मांस उत्पाद</strong></td><td>उच्च गुणवत्ता प्रोटीन, कैल्शियम, B12</td></tr>
            <tr><td><strong>4. फल और सब्जियाँ</strong></td><td>विटामिन, खनिज, एंटीऑक्सीडेंट</td></tr>
            <tr><td><strong>5. वसा और शर्करा</strong></td><td>सघन ऊर्जा, आवश्यक फैटी एसिड</td></tr>
          </table>
        ''',
        mocks: const [
          QuizQuestion(
            id: 'u1_s1_m1',
            type: QuestionType.matchList,
            question: 'Match List I (Food Group) with List II (Primary Nutrient):',
            questionHi: 'सूची I (खाद्य समूह) को सूची II (मुख्य पोषक तत्व) से सुमेलित कीजिए:',
            matchRows: [
              ['A. Cereals & Millets', 'I. Calcium & Complete Protein'],
              ['B. Pulses & Legumes', 'II. Energy & Carbohydrates'],
              ['C. Milk & Dairy', 'III. Protective Vitamins & Minerals'],
              ['D. Fruits & Vegetables', 'IV. Plant Protein & Fiber'],
            ],
            matchRowsHi: [
              ['A. अनाज और मोटे अनाज', 'I. कैल्शियम व पूर्ण प्रोटीन'],
              ['B. दालें और फलियाँ', 'II. ऊर्जा व कार्बोहाइड्रेट'],
              ['C. दूध और डेयरी', 'III. सुरक्षात्मक विटामिन व खनिज'],
              ['D. फल और सब्जियाँ', 'IV. वनस्पति प्रोटीन व फाइबर'],
            ],
            options: [
              'A-II, B-IV, C-I, D-III',
              'A-I, B-II, C-III, D-IV',
              'A-II, B-I, C-IV, D-III',
              'A-IV, B-II, C-I, D-III',
            ],
            correctIndex: 0,
            explanation: 'Cereals supply energy, pulses supply plant protein, milk supplies calcium, and fruits/vegetables supply protective micronutrients.',
            explanationHi: 'अनाज ऊर्जा, दालें वनस्पति प्रोटीन, दूध कैल्शियम और फल-सब्जियाँ सुरक्षात्मक विटामिन-खनिज प्रदान करते हैं।',
          ),
        ],
        pyqs: const [
          QuizQuestion(
            id: 'u1_s1_p1',
            yearTag: 'UGC NET PYQ',
            type: QuestionType.mcq,
            question: 'Which food group is primarily classified as "Protective Foods" in a balanced diet?',
            questionHi: 'संतुलित आहार में किस खाद्य समूह को मुख्य रूप से "सुरक्षात्मक भोजन" कहा जाता है?',
            options: ['Cereals & Sugar', 'Fats & Oils', 'Fruits & Vegetables', 'Pure Starch'],
            optionsHi: ['अनाज और शर्करा', 'वसा और तेल', 'फल और सब्जियाँ', 'शुद्ध स्टार्च'],
            correctIndex: 2,
            explanation: 'Fruits and vegetables are rich in vitamins, minerals, and antioxidants that protect against deficiency diseases.',
            explanationHi: 'फल और सब्जियाँ विटामिन, खनिज और एंटीऑक्सीडेंट से भरपूर होते हैं जो रोगों से रक्षा करते हैं।',
          ),
        ],
      ),
      _sub(id: 'u1_s2', code: '1.2', title: 'Food Preparation', titleHi: 'भोजन बनाना (Food Preparation)', desc: 'Cooking methods (boiling, frying, steaming, etc.), food safety, handling and hygiene.'),
      _sub(id: 'u1_s3', code: '1.3', title: 'Food Preservation', titleHi: 'खाद्य संरक्षण (Food Preservation)', desc: 'Methods like refrigeration, freezing, canning, pickling, drying, and using preservatives.'),
      _sub(id: 'u1_s4', code: '1.4', title: 'Food Science & Food Analysis', titleHi: 'खाद्य विज्ञान एवं खाद्य विश्लेषण', desc: 'Chemical composition of food, food testing techniques, sensory evaluation.'),
      _sub(id: 'u1_s5', code: '1.5', title: 'Food Processing', titleHi: 'खाद्य प्रसंस्करण (Food Processing)', desc: 'Techniques and technologies used in processing foods for preservation, such as pasteurization, extrusion, and fortification.'),
    ],
  ),

  // UNIT 02 | Nutrition Science
  SyllabusUnit(
    unitNumber: 2,
    romanNumeral: 'Unit 02',
    title: 'Nutrition Science',
    titleHi: 'पोषण विज्ञान (Nutrition Science)',
    shortTitle: 'Nutrition Science',
    icon: Icons.science_rounded,
    color: const Color(0xFF8E24AA),
    subTopics: [
      _sub(id: 'u2_s1', code: '2.1', title: 'Fundamentals of Nutrition', titleHi: 'पोषण के मूल सिद्धांत', desc: 'Role of nutrients, types of nutrients, daily requirements.'),
      _sub(id: 'u2_s2', code: '2.2', title: 'Nutritional Biochemistry', titleHi: 'पोषण जैव रसायन (Nutritional Biochemistry)', desc: 'Metabolism, digestion, and biochemical pathways of nutrient absorption.'),
      _sub(id: 'u2_s3', code: '2.3', title: 'Food Microbiology', titleHi: 'खाद्य सूक्ष्मजीव विज्ञान (Food Microbiology)', desc: 'Role of microorganisms in food, fermentation, foodborne diseases, and food safety.'),
      _sub(id: 'u2_s4', code: '2.4', title: 'Public Nutrition & HACCP', titleHi: 'जन पोषण और HACCP', desc: 'National nutrition programs, food security, nutrition policy, public health nutrition issues, and HACCP.'),
    ],
  ),

  // UNIT 03 | Food and Nutrition
  SyllabusUnit(
    unitNumber: 3,
    romanNumeral: 'Unit 03',
    title: 'Food and Nutrition',
    titleHi: 'भोजन और पोषण (Food & Nutrition)',
    shortTitle: 'Food & Nutrition',
    icon: Icons.spa_rounded,
    color: const Color(0xFF00897B),
    subTopics: [
      _sub(id: 'u3_s1', code: '3.1', title: 'Food Science and Quality Control', titleHi: 'खाद्य विज्ञान और गुणवत्ता नियंत्रण', desc: 'Quality standards, food testing for contamination, food grading.'),
      _sub(id: 'u3_s2', code: '3.2', title: 'Macro and Micro Nutrients', titleHi: 'मैक्रो और माइक्रो पोषक तत्व', desc: 'Detailed study of proteins, carbohydrates, fats (macro) and vitamins, minerals (micro), and their functions.'),
      _sub(id: 'u3_s3', code: '3.3', title: 'Human Nutritional Requirements', titleHi: 'मानव पोषण आवश्यकताएँ', desc: 'Nutritional needs at different life stages (infants, children, adults, elderly).'),
      _sub(id: 'u3_s4', code: '3.4', title: 'Assessment of Nutritional Status', titleHi: 'पोषण स्थिति का मूल्यांकन', desc: 'Tools and methods for assessing nutritional health (BMI, dietary surveys, biochemical tests).'),
    ],
  ),

  // UNIT 04 | Institutional Management
  SyllabusUnit(
    unitNumber: 4,
    romanNumeral: 'Unit 04',
    title: 'Institutional Management',
    titleHi: 'संस्थागत प्रबंधन (Institutional Management)',
    shortTitle: 'Institutional Mgmt',
    icon: Icons.apartment_rounded,
    color: const Color(0xFF5E35B1),
    subTopics: [
      _sub(id: 'u4_s1', code: '4.1', title: 'Management of Hospitality Institutes', titleHi: 'आतिथ्य संस्थानों का प्रबंधन', desc: 'Roles in hotels, restaurants, cafes, and outdoor catering services. Organization, staffing, and operational functions.'),
      _sub(id: 'u4_s2', code: '4.2', title: 'Management of Social Institutes', titleHi: 'सामाजिक संस्थानों का प्रबंधन', desc: 'Family management, child care, geriatric care, and community institutions like Panchayats.'),
      _sub(id: 'u4_s3', code: '4.3', title: 'Management of Educational Institutes', titleHi: 'शैक्षणिक संस्थानों का प्रबंधन', desc: 'Preschool to university management, curriculum planning, staffing, and administration.'),
      _sub(id: 'u4_s4', code: '4.4', title: 'Challenges and Problems', titleHi: 'चुनौतियाँ और समस्याएँ', desc: 'Resource management issues, societal problems faced by institutions, and solutions.'),
    ],
  ),

  // UNIT 05 | Clothing
  SyllabusUnit(
    unitNumber: 5,
    romanNumeral: 'Unit 05',
    title: 'Clothing',
    titleHi: 'वस्त्र एवं परिधान (Clothing)',
    shortTitle: 'Clothing',
    icon: Icons.checkroom_rounded,
    color: const Color(0xFFD81B60),
    subTopics: [
      _sub(id: 'u5_s1', code: '5.1', title: 'Principle of Clothing', titleHi: 'वस्त्र के सिद्धांत', desc: 'Psychological and sociological aspects of clothing, family clothing needs, cultural influences on clothing.'),
      _sub(id: 'u5_s2', code: '5.2', title: 'Clothing Construction', titleHi: 'वस्त्र निर्माण (Clothing Construction)', desc: 'Basic methods like drafting patterns, flat patterns, draping techniques.'),
      _sub(id: 'u5_s3', code: '5.3', title: 'Textile Design', titleHi: 'टेक्सटाइल डिजाइन', desc: 'Principles of design, design elements (line, color, texture, etc.), and concepts in textile creation.'),
      _sub(id: 'u5_s4', code: '5.4', title: 'Fashion Design', titleHi: 'फैशन डिजाइन', desc: 'Understanding fashion cycles, business of fashion, merchandising.'),
      _sub(id: 'u5_s5', code: '5.5', title: 'Care and Maintenance', titleHi: 'वस्त्रों की देखभाल और रखरखाव', desc: 'Laundering techniques, agents used in cleaning, and proper care of different fabrics.'),
    ],
  ),

  // UNIT 06 | Textiles
  SyllabusUnit(
    unitNumber: 6,
    romanNumeral: 'Unit 06',
    title: 'Textiles',
    titleHi: 'वस्त्र विज्ञान (Textiles)',
    shortTitle: 'Textiles',
    icon: Icons.texture_rounded,
    color: const Color(0xFFAD1457),
    subTopics: [
      _sub(id: 'u6_s1', code: '6.1', title: 'General Properties and Fine Structure of Textiles', titleHi: 'वस्त्रों के सामान्य गुण और सूक्ष्म संरचना', desc: 'Structure of fibers (natural vs. man-made), characteristics of textile fibers.'),
      _sub(id: 'u6_s2', code: '6.2', title: 'Processing and Manufacture of Fibers', titleHi: 'रेशों का प्रसंस्करण और निर्माण', desc: 'Spinning, weaving, knitting processes of different fibers.'),
      _sub(id: 'u6_s3', code: '6.3', title: 'Yarn Definition and Classification', titleHi: 'सूत की परिभाषा और वर्गीकरण', desc: 'Types of yarn, their characteristics, and use in fabrics.'),
      _sub(id: 'u6_s4', code: '6.4', title: 'Fabric Construction', titleHi: 'कपड़ा निर्माण (Fabric Construction)', desc: 'Techniques like weaving, knitting, non-woven, and specialty fabric construction.'),
      _sub(id: 'u6_s5', code: '6.5', title: 'Testing and Quality Control', titleHi: 'परीक्षण और गुणवत्ता नियंत्रण', desc: 'Methods to assess fiber strength, fabric durability, and other quality parameters.'),
    ],
  ),

  // UNIT 07 | Clothing and Textiles
  SyllabusUnit(
    unitNumber: 7,
    romanNumeral: 'Unit 07',
    title: 'Clothing and Textiles',
    titleHi: 'परिधान एवं वस्त्र विज्ञान',
    shortTitle: 'Clothing & Textiles',
    icon: Icons.palette_rounded,
    color: const Color(0xFF7B1FA2),
    subTopics: [
      _sub(id: 'u7_s1', code: '7.1', title: 'Textile Chemistry', titleHi: 'वस्त्र रसायन (Textile Chemistry)', desc: 'The role of fibers, dyes, and chemicals in textile production.'),
      _sub(id: 'u7_s2', code: '7.2', title: 'Dyeing, Printing, and Finishing', titleHi: 'रंगाई, छपाई और परिसज्जा', desc: 'Techniques of dyeing fibers, printing fabrics, and finishing textiles for different uses.'),
      _sub(id: 'u7_s3', code: '7.3', title: 'Textile Industry Fundamentals', titleHi: 'वस्त्र उद्योग के मूल सिद्धांत', desc: 'Business aspects, quality control, marketing in the textile and apparel industry.'),
      _sub(id: 'u7_s4', code: '7.4', title: 'Traditional Textiles', titleHi: 'पारंपरिक भारतीय वस्त्र', desc: 'Study of historical and cultural textiles, especially from India.'),
    ],
  ),

  // UNIT 08 | Family Resource Management
  SyllabusUnit(
    unitNumber: 8,
    romanNumeral: 'Unit 08',
    title: 'Family Resource Management',
    titleHi: 'पारिवारिक संसाधन प्रबंधन',
    shortTitle: 'Family Resource Mgmt',
    icon: Icons.chair_rounded,
    color: const Color(0xFF00695C),
    subTopics: [
      _sub(id: 'u8_s1', code: '8.1', title: 'Concept of Home Management', titleHi: 'गृह प्रबंधन की अवधारणा', desc: 'Basic principles of managing a household, human resources, and decision-making.'),
      _sub(id: 'u8_s2', code: '8.2', title: 'Management of Human Resources', titleHi: 'मानव संसाधन प्रबंधन', desc: 'Classifying resources, methods of resolving conflicts, efficient use of time, energy, and money.'),
      _sub(id: 'u8_s3', code: '8.3', title: 'Work Simplification', titleHi: 'कार्य सरलीकरण (Work Simplification)', desc: 'Techniques to streamline household tasks for efficiency.'),
      _sub(id: 'u8_s4', code: '8.4', title: 'Housing and Interior Design', titleHi: 'आवास और आंतरिक सज्जा', desc: 'Principles of interior design, color schemes, furniture selection, space utilization.'),
      _sub(id: 'u8_s5', code: '8.5', title: 'Consumer Education', titleHi: 'उपभोक्ता शिक्षा (Consumer Education)', desc: 'Consumer rights, identifying adulteration, laws protecting consumers.'),
    ],
  ),

  // UNIT 09 | Human Development
  SyllabusUnit(
    unitNumber: 9,
    romanNumeral: 'Unit 09',
    title: 'Human Development',
    titleHi: 'मानव विकास (Human Development)',
    shortTitle: 'Human Development',
    icon: Icons.child_friendly_rounded,
    color: const Color(0xFFE91E63),
    subTopics: [
      _sub(id: 'u9_s1', code: '9.1', title: 'Child Development', titleHi: 'बाल विकास (Child Development)', desc: 'Stages and principles of child growth, milestones, and developmental psychology.'),
      _sub(id: 'u9_s2', code: '9.2', title: 'Life Span Development', titleHi: 'जीवन काल विकास', desc: 'Theories of human development across different ages.'),
      _sub(id: 'u9_s3', code: '9.3', title: 'Child Rearing and Socialization', titleHi: 'बाल पालन-पोषण और समाजीकरण', desc: 'Parenting styles, socialization dynamics in family settings.'),
      _sub(id: 'u9_s4', code: '9.4', title: 'Developmental Problems', titleHi: 'विकासात्मक समस्याएँ', desc: 'Child disabilities, guidance, counseling, and intervention programs.'),
      _sub(id: 'u9_s5', code: '9.5', title: 'Women\'s Studies and Family Welfare', titleHi: 'महिला अध्ययन और परिवार कल्याण', desc: 'Women\'s health, family welfare programs, and children at risk (e.g., child labor, street children).'),
    ],
  ),

  // UNIT 10 | Non-formal Education and Extension Education
  SyllabusUnit(
    unitNumber: 10,
    romanNumeral: 'Unit 10',
    title: 'Non-formal Education and Extension Education',
    titleHi: 'अनौपचारिक एवं प्रसार शिक्षा',
    shortTitle: 'Non-formal & Extension',
    icon: Icons.menu_book_rounded,
    color: const Color(0xFF6A1B9A),
    subTopics: [
      _sub(id: 'u10_s1', code: '10.1', title: 'History of Home Science in Education', titleHi: 'शिक्षा में गृह विज्ञान का इतिहास', desc: 'The role of Home Science in formal and non-formal education systems.'),
      _sub(id: 'u10_s2', code: '10.2', title: 'Curriculum Development', titleHi: 'पाठ्यक्रम विकास (Curriculum Development)', desc: 'Principles for developing and implementing home science education programs.'),
      _sub(id: 'u10_s3', code: '10.3', title: 'Management and Supervision', titleHi: 'प्रबंधन और पर्यवेक्षण', desc: 'Administrative practices for both formal and non-formal education settings.'),
      _sub(id: 'u10_s4', code: '10.4', title: 'Vocationalization', titleHi: 'व्यावसायीकरण (Vocationalization)', desc: 'Integrating vocational training into home science education.'),
      _sub(id: 'u10_s5', code: '10.5', title: 'Guidance and Counseling', titleHi: 'मार्गदर्शन और परामर्श', desc: 'Theories and practices of guidance in educational settings.'),
    ],
  ),

  // UNIT 11 | Developmental and Educational Communication
  SyllabusUnit(
    unitNumber: 11,
    romanNumeral: 'Unit 11',
    title: 'Developmental and Educational Communication',
    titleHi: 'विकासात्मक एवं शैक्षिक संचार',
    shortTitle: 'Dev & Edu Communication',
    icon: Icons.record_voice_over_rounded,
    color: const Color(0xFF00838F),
    subTopics: [
      _sub(id: 'u11_s1', code: '11.1', title: 'Concept of Communication', titleHi: 'संचार की अवधारणा', desc: 'Types of communication (verbal, non-verbal, written), and methods used in Home Science education.'),
      _sub(id: 'u11_s2', code: '11.2', title: 'Traditional Methods', titleHi: 'पारंपरिक संचार विधियाँ', desc: 'Use of visual aids, folk media, and other traditional communication tools.'),
      _sub(id: 'u11_s3', code: '11.3', title: 'Modern Methods', titleHi: 'आधुनिक संचार विधियाँ', desc: 'Use of digital media, social media, and new technologies for educational communication.'),
      _sub(id: 'u11_s4', code: '11.4', title: 'Strategies for Developmental Communication', titleHi: 'विकासात्मक संचार की रणनीतियाँ', desc: 'How to use communication for social change and development.'),
    ],
  ),

  // UNIT 12 | Home Science Extension Education
  SyllabusUnit(
    unitNumber: 12,
    romanNumeral: 'Unit 12',
    title: 'Home Science Extension Education',
    titleHi: 'गृह विज्ञान प्रसार शिक्षा',
    shortTitle: 'Home Sci Extension',
    icon: Icons.diversity_3_rounded,
    color: const Color(0xFFAB47BC),
    subTopics: [
      _sub(id: 'u12_s1', code: '12.1', title: 'Curriculum for Home Science', titleHi: 'गृह विज्ञान के लिए पाठ्यक्रम', desc: 'Development of curriculum for formal education in home sciences.'),
      _sub(id: 'u12_s2', code: '12.2', title: 'Methods of Teaching', titleHi: 'शिक्षण विधियाँ (Methods of Teaching)', desc: 'Special methods for teaching home science, media, and materials for educational purposes.'),
      _sub(id: 'u12_s3', code: '12.3', title: 'Extension Education', titleHi: 'प्रसार शिक्षा (Extension Education)', desc: 'Teaching home science to a wider audience, including non-formal education and adult education.'),
      _sub(id: 'u12_s4', code: '12.4', title: 'Entrepreneurship', titleHi: 'उद्यमिता (Entrepreneurship)', desc: 'Self-employment opportunities through home science.'),
    ],
  ),

  // UNIT 13 | Methods of Research
  SyllabusUnit(
    unitNumber: 13,
    romanNumeral: 'Unit 13',
    title: 'Methods of Research',
    titleHi: 'अनुसंधान की विधियाँ (Methods of Research)',
    shortTitle: 'Methods of Research',
    icon: Icons.biotech_rounded,
    color: const Color(0xFF4527A0),
    subTopics: [
      _sub(id: 'u13_s1', code: '13.1', title: 'Research Trends in Home Science', titleHi: 'गृह विज्ञान में अनुसंधान प्रवृत्तियाँ', desc: 'Current methodologies and research developments in Home Science.'),
      _sub(id: 'u13_s2', code: '13.2', title: 'Research Designs and Sampling Techniques', titleHi: 'शोध अभिकल्प और प्रतिचयन तकनीकें', desc: 'Different research methodologies (qualitative, quantitative), and methods for selecting samples.'),
      _sub(id: 'u13_s3', code: '13.3', title: 'Data Collection', titleHi: 'आंकड़ा संकलन (Data Collection)', desc: 'Tools for gathering data (surveys, interviews, observations), data classification and coding.'),
      _sub(id: 'u13_s4', code: '13.4', title: 'Data Analysis', titleHi: 'आंकड़ा विश्लेषण (Data Analysis)', desc: 'Methods for analyzing data using statistical tools (parametric and non-parametric statistics).'),
      _sub(id: 'u13_s5', code: '13.5', title: 'Report Writing', titleHi: 'प्रतिवेदन लेखन (Report Writing)', desc: 'Best practices for presenting research findings, including interpretation and discussion.'),
    ],
  ),
];
