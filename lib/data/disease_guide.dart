/// Offline disease-management guidance, bundled with the app so farmers get
/// actionable advice even with no connectivity.
///
/// Advice is general good practice. Always follow local agricultural extension
/// recommendations and pesticide label instructions.
class DiseaseGuide {
  final String summary;
  final String cause;
  final List<String> symptoms;
  final List<String> actions;
  final List<String> prevention;

  const DiseaseGuide({
    required this.summary,
    required this.cause,
    required this.symptoms,
    required this.actions,
    required this.prevention,
  });
}

const _healthy = DiseaseGuide(
  summary: 'No disease detected. The leaf looks healthy.',
  cause: '—',
  symptoms: [],
  actions: [
    'No treatment needed.',
    'Keep scouting the field weekly, checking the undersides of leaves too.',
  ],
  prevention: [
    'Water at the base of plants, ideally in the morning.',
    'Keep good spacing for airflow and remove weeds.',
    'Use balanced fertilisation; avoid excess nitrogen.',
    'Clean tools between fields.',
  ],
);

DiseaseGuide guideFor(String rawLabel) {
  if (rawLabel.toLowerCase().endsWith('healthy')) return _healthy;
  return _guides[rawLabel] ??
      const DiseaseGuide(
        summary: 'Disease detected.',
        cause: 'Unknown',
        symptoms: [],
        actions: [
          'Isolate affected plants and remove badly infected leaves.',
          'Consult your local agricultural extension officer.',
        ],
        prevention: ['Practise crop rotation and field sanitation.'],
      );
}

const Map<String, DiseaseGuide> _guides = {
  'Apple___Apple_scab': DiseaseGuide(
    summary: 'A common fungal disease that scars leaves and fruit.',
    cause: 'Fungus (Venturia inaequalis)',
    symptoms: [
      'Olive-green to brown velvety spots on leaves',
      'Dark, scabby, cracked spots on fruit',
      'Early leaf drop',
    ],
    actions: [
      'Rake up and destroy fallen leaves to reduce spores.',
      'Apply a protectant fungicide (e.g. captan or mancozeb) from green tip through petal fall, following the label.',
      'Prune to open the canopy so leaves dry faster.',
    ],
    prevention: [
      'Plant scab-resistant varieties.',
      'Avoid overhead irrigation.',
    ],
  ),
  'Apple___Black_rot': DiseaseGuide(
    summary: 'Fungal disease causing leaf spots, cankers and fruit rot.',
    cause: 'Fungus (Botryosphaeria obtusa)',
    symptoms: [
      '"Frog-eye" leaf spots: purple edges with tan centres',
      'Rotting fruit that turns black and mummifies',
      'Sunken cankers on branches',
    ],
    actions: [
      'Prune out dead wood and cankers during dry weather.',
      'Remove mummified fruit from trees and the ground.',
      'Use a labelled fungicide (e.g. captan) during the growing season.',
    ],
    prevention: [
      'Keep trees vigorous and avoid wounding bark.',
      'Clear orchard debris regularly.',
    ],
  ),
  'Apple___Cedar_apple_rust': DiseaseGuide(
    summary: 'Rust disease that needs both apple and juniper/cedar hosts.',
    cause: 'Fungus (Gymnosporangium juniperi-virginianae)',
    symptoms: [
      'Bright yellow-orange spots on upper leaf surface',
      'Small tube-like structures under the spots',
    ],
    actions: [
      'Apply a labelled fungicide (e.g. myclobutanil) from pink bud to early fruit set.',
      'Remove severely affected leaves.',
    ],
    prevention: [
      'Remove nearby juniper/red cedar hosts where possible.',
      'Plant rust-resistant apple varieties.',
    ],
  ),
  'Cherry_(including_sour)___Powdery_mildew': DiseaseGuide(
    summary: 'White powdery fungal growth on leaves and shoots.',
    cause: 'Fungus (Podosphaera clandestina)',
    symptoms: [
      'White powdery patches on leaves',
      'Curled or distorted young leaves',
    ],
    actions: [
      'Prune infected shoots and improve airflow.',
      'Apply sulfur or another labelled fungicide at first signs.',
    ],
    prevention: [
      'Avoid excess nitrogen fertiliser.',
      'Prune for an open canopy.',
    ],
  ),
  'Corn_(maize)___Cercospora_leaf_spot Gray_leaf_spot': DiseaseGuide(
    summary: 'Gray leaf spot can cause major yield loss in humid weather.',
    cause: 'Fungus (Cercospora zeae-maydis)',
    symptoms: [
      'Long, narrow, rectangular grey-tan lesions between leaf veins',
      'Lesions merge and kill whole leaves',
    ],
    actions: [
      'If disease reaches upper leaves before tasseling, apply a labelled foliar fungicide (strobilurin/triazole).',
      'Remove heavily infected lower leaves where practical.',
    ],
    prevention: [
      'Rotate with non-host crops (e.g. legumes) for at least one season.',
      'Plant resistant hybrids; till or bury infected residue.',
    ],
  ),
  'Corn_(maize)___Common_rust_': DiseaseGuide(
    summary: 'Rust pustules on leaves; serious mainly on susceptible varieties.',
    cause: 'Fungus (Puccinia sorghi)',
    symptoms: [
      'Small, oval, cinnamon-brown powdery pustules on both leaf sides',
      'Leaves yellow and dry when heavily infected',
    ],
    actions: [
      'Apply a labelled fungicide if pustules spread rapidly before tasseling.',
      'Monitor neighbouring plants closely.',
    ],
    prevention: [
      'Plant rust-resistant hybrids.',
      'Plant early to avoid peak rust periods.',
    ],
  ),
  'Corn_(maize)___Northern_Leaf_Blight': DiseaseGuide(
    summary: 'Large leaf lesions that reduce photosynthesis and yield.',
    cause: 'Fungus (Exserohilum turcicum)',
    symptoms: [
      'Long, cigar-shaped grey-green to tan lesions (2.5–15 cm)',
      'Lesions start on lower leaves and move up',
    ],
    actions: [
      'Apply a labelled foliar fungicide when lesions appear on upper leaves around tasseling.',
    ],
    prevention: [
      'Use resistant hybrids.',
      'Rotate crops and manage residue.',
    ],
  ),
  'Grape___Black_rot': DiseaseGuide(
    summary: 'Destructive fungal disease of grape leaves and berries.',
    cause: 'Fungus (Guignardia bidwellii)',
    symptoms: [
      'Reddish-brown leaf spots with dark borders',
      'Berries shrivel into hard black "mummies"',
    ],
    actions: [
      'Remove mummified berries and infected leaves.',
      'Apply labelled fungicides (e.g. mancozeb, myclobutanil) from early shoot growth to berry set.',
    ],
    prevention: [
      'Prune for good airflow and sunlight.',
      'Clean up all debris after harvest.',
    ],
  ),
  'Grape___Esca_(Black_Measles)': DiseaseGuide(
    summary: 'A trunk disease complex; no cure once established.',
    cause: 'Fungi complex (Phaeomoniella, Phaeoacremonium spp.)',
    symptoms: [
      '"Tiger-stripe" yellow/red bands between leaf veins',
      'Dark spots on berries; sudden vine collapse',
    ],
    actions: [
      'Mark and remove severely affected vines.',
      'Cut out infected wood well below symptoms and protect pruning wounds.',
    ],
    prevention: [
      'Prune in dry weather and seal large pruning cuts.',
      'Disinfect pruning tools between vines.',
    ],
  ),
  'Grape___Leaf_blight_(Isariopsis_Leaf_Spot)': DiseaseGuide(
    summary: 'Leaf spot that can cause early defoliation.',
    cause: 'Fungus (Pseudocercospora vitis)',
    symptoms: [
      'Dark brown, irregular spots on leaves',
      'Leaves dry and drop early',
    ],
    actions: [
      'Remove and destroy infected leaves.',
      'Apply a copper-based or other labelled fungicide.',
    ],
    prevention: [
      'Improve canopy airflow; avoid wetting foliage.',
    ],
  ),
  'Orange___Haunglongbing_(Citrus_greening)': DiseaseGuide(
    summary: 'Serious bacterial disease spread by psyllid insects. No cure.',
    cause: 'Bacterium (Candidatus Liberibacter spp.), spread by Asian citrus psyllid',
    symptoms: [
      'Blotchy, uneven yellow mottling on leaves',
      'Small, lopsided, bitter fruit that stays green',
      'Twig dieback',
    ],
    actions: [
      'Report suspected cases to your local agriculture office.',
      'Remove confirmed infected trees to protect the rest of the orchard.',
      'Control psyllids with labelled insecticides.',
    ],
    prevention: [
      'Buy certified disease-free planting material.',
      'Monitor regularly for psyllids.',
    ],
  ),
  'Peach___Bacterial_spot': DiseaseGuide(
    summary: 'Bacterial disease of leaves and fruit, worse in warm wet weather.',
    cause: 'Bacterium (Xanthomonas arboricola pv. pruni)',
    symptoms: [
      'Small, angular, water-soaked leaf spots that turn purple-brown',
      'Leaf centres fall out ("shot-hole")',
      'Pitted, cracked fruit',
    ],
    actions: [
      'Apply copper-based bactericide at leaf fall and early spring, per label.',
      'Prune out infected twigs.',
    ],
    prevention: [
      'Plant resistant varieties.',
      'Avoid excess nitrogen and overhead watering.',
    ],
  ),
  'Pepper_bell___Bacterial_spot': DiseaseGuide(
    summary: 'Bacterial leaf and fruit spot.',
    cause: 'Bacterium (Xanthomonas spp.)',
    symptoms: [
      'Small, water-soaked spots that turn brown',
      'Yellowing leaves and leaf drop',
      'Raised scabby spots on fruit',
    ],
    actions: [
      'Remove infected plants/leaves.',
      'Spray copper-based bactericide, following the label.',
    ],
    prevention: [
      'Use certified disease-free seed and transplants.',
      'Rotate crops for 2–3 years; avoid working in wet fields.',
    ],
  ),
  'Potato___Early_blight': DiseaseGuide(
    summary: 'Common fungal leaf disease, usually on older leaves first.',
    cause: 'Fungus (Alternaria solani)',
    symptoms: [
      'Brown spots with concentric "target" rings',
      'Yellowing around spots on lower leaves',
    ],
    actions: [
      'Remove infected lower leaves.',
      'Apply a labelled fungicide (e.g. mancozeb or chlorothalonil).',
    ],
    prevention: [
      'Rotate crops (avoid tomato/potato in same plot for 2–3 years).',
      'Keep plants well fertilised and avoid drought stress.',
    ],
  ),
  'Potato___Late_blight': DiseaseGuide(
    summary: 'Very destructive; can wipe out a field within days in cool, wet weather.',
    cause: 'Oomycete (Phytophthora infestans)',
    symptoms: [
      'Large dark, water-soaked patches on leaves',
      'White fuzzy growth on leaf undersides in humid conditions',
      'Brown rot in tubers',
    ],
    actions: [
      'Act immediately: remove and destroy (do not compost) infected plants.',
      'Apply a labelled late-blight fungicide to protect healthy plants.',
      'Harvest tubers only after vines are dead and dry.',
    ],
    prevention: [
      'Plant certified disease-free seed potatoes.',
      'Destroy volunteer potatoes and cull piles.',
    ],
  ),
  'Squash___Powdery_mildew': DiseaseGuide(
    summary: 'White powder on leaves that weakens plants.',
    cause: 'Fungi (Podosphaera xanthii and others)',
    symptoms: [
      'White powdery spots on upper and lower leaf surfaces',
      'Leaves yellow and dry out',
    ],
    actions: [
      'Remove badly infected leaves.',
      'Spray sulfur, potassium bicarbonate, neem oil or another labelled fungicide.',
    ],
    prevention: [
      'Plant resistant varieties; space plants for airflow.',
    ],
  ),
  'Strawberry___Leaf_scorch': DiseaseGuide(
    summary: 'Fungal leaf disease that weakens plants over time.',
    cause: 'Fungus (Diplocarpon earlianum)',
    symptoms: [
      'Small, dark purple spots on leaves',
      'Leaves look burnt/scorched when spots merge',
    ],
    actions: [
      'Remove and destroy infected leaves after harvest.',
      'Apply a labelled fungicide if infection is severe.',
    ],
    prevention: [
      'Use drip irrigation; avoid wetting leaves.',
      'Renew plantings every few years.',
    ],
  ),
  'Tomato___Bacterial_spot': DiseaseGuide(
    summary: 'Bacterial spots on leaves, stems and fruit.',
    cause: 'Bacterium (Xanthomonas spp.)',
    symptoms: [
      'Small, dark, greasy spots on leaves',
      'Raised, scabby spots on fruit',
    ],
    actions: [
      'Remove infected plant parts.',
      'Spray copper-based bactericide per label.',
    ],
    prevention: [
      'Use clean seed and transplants; rotate crops.',
      'Avoid overhead irrigation and handling wet plants.',
    ],
  ),
  'Tomato___Early_blight': DiseaseGuide(
    summary: 'Common fungal disease of tomato leaves, stems and fruit.',
    cause: 'Fungus (Alternaria solani)',
    symptoms: [
      'Brown spots with concentric "target" rings on older leaves',
      'Yellow tissue around spots',
    ],
    actions: [
      'Remove lower infected leaves.',
      'Apply a labelled fungicide (e.g. chlorothalonil, mancozeb, copper).',
      'Mulch to stop soil splashing onto leaves.',
    ],
    prevention: [
      'Rotate crops; stake plants for airflow.',
    ],
  ),
  'Tomato___Late_blight': DiseaseGuide(
    summary: 'Fast-spreading and destructive in cool, wet weather.',
    cause: 'Oomycete (Phytophthora infestans)',
    symptoms: [
      'Large, greasy grey-green to brown patches on leaves',
      'White mould on undersides in humid weather',
      'Firm brown rot on fruit',
    ],
    actions: [
      'Remove and destroy infected plants immediately (bag or burn).',
      'Protect remaining plants with a labelled late-blight fungicide.',
    ],
    prevention: [
      'Avoid planting near potatoes; use resistant varieties.',
      'Water at the base, in the morning.',
    ],
  ),
  'Tomato___Leaf_Mold': DiseaseGuide(
    summary: 'Fungal disease favoured by high humidity, common in greenhouses.',
    cause: 'Fungus (Passalora fulva)',
    symptoms: [
      'Pale yellow spots on upper leaf surface',
      'Olive-green to brown velvety mould underneath',
    ],
    actions: [
      'Improve ventilation and lower humidity.',
      'Remove infected leaves; apply a labelled fungicide if needed.',
    ],
    prevention: [
      'Space and prune plants; use resistant varieties.',
    ],
  ),
  'Tomato___Septoria_leaf_spot': DiseaseGuide(
    summary: 'Many small leaf spots that cause heavy leaf loss.',
    cause: 'Fungus (Septoria lycopersici)',
    symptoms: [
      'Many small round spots with dark edges and grey centres',
      'Tiny black dots inside spots',
    ],
    actions: [
      'Remove infected lower leaves.',
      'Apply a labelled fungicide (e.g. chlorothalonil or copper).',
    ],
    prevention: [
      'Mulch, avoid overhead watering, rotate crops.',
      'Remove plant debris after harvest.',
    ],
  ),
  'Tomato___Spider_mites Two-spotted_spider_mite': DiseaseGuide(
    summary: 'Tiny pests (not a disease) that suck plant sap, worse in hot dry weather.',
    cause: 'Mite (Tetranychus urticae)',
    symptoms: [
      'Tiny yellow/white speckles on leaves',
      'Fine webbing on leaf undersides',
      'Leaves bronze and dry',
    ],
    actions: [
      'Spray leaf undersides with a strong stream of water.',
      'Use insecticidal soap, neem oil or a labelled miticide.',
    ],
    prevention: [
      'Avoid drought stress; keep weeds down.',
      'Protect natural predators (avoid broad-spectrum insecticides).',
    ],
  ),
  'Tomato___Target_Spot': DiseaseGuide(
    summary: 'Fungal disease affecting leaves, stems and fruit in warm humid weather.',
    cause: 'Fungus (Corynespora cassiicola)',
    symptoms: [
      'Brown spots with light centres and target-like rings',
      'Sunken spots on fruit',
    ],
    actions: [
      'Remove infected leaves and improve airflow.',
      'Apply a labelled fungicide (e.g. chlorothalonil).',
    ],
    prevention: [
      'Rotate crops and remove crop debris.',
    ],
  ),
  'Tomato___Tomato_Yellow_Leaf_Curl_Virus': DiseaseGuide(
    summary: 'Viral disease spread by whiteflies. No cure for infected plants.',
    cause: 'Virus (TYLCV), spread by whiteflies',
    symptoms: [
      'Upward curling, yellow-edged small leaves',
      'Stunted plants with few fruits',
    ],
    actions: [
      'Pull out and destroy infected plants to stop spread.',
      'Control whiteflies (yellow sticky traps, neem, labelled insecticides).',
    ],
    prevention: [
      'Use resistant varieties and insect-proof nets on seedlings.',
      'Remove weeds that host whiteflies.',
    ],
  ),
  'Tomato___Tomato_mosaic_virus': DiseaseGuide(
    summary: 'Highly contagious virus spread by hands, tools and seed.',
    cause: 'Virus (ToMV)',
    symptoms: [
      'Light and dark green mottled (mosaic) leaves',
      'Distorted, fern-like leaves; stunted growth',
    ],
    actions: [
      'Remove and destroy infected plants.',
      'Wash hands and disinfect tools (e.g. 10% bleach) after handling.',
    ],
    prevention: [
      'Use certified virus-free seed and resistant varieties.',
      'Do not use tobacco products while handling plants.',
    ],
  ),
};
