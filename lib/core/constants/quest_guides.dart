class QuestGuide {
  final List<String> steps;
  final List<String> places;
  final int minimumPeople;
  const QuestGuide(this.steps, this.places, {this.minimumPeople = 1});
}

const questGuides = <String, QuestGuide>{
  'nature_04': QuestGuide(
    ['Choose a safe nearby route.', 'Walk at your own pace for up to 15 minutes.', 'Capture one detail once safely stopped.'],
    ['Pedestrian walkway', 'Public park'],
  ),
  'creative_04': QuestGuide(
    ['Choose something you can see.', 'Sketch it for 10 minutes.', 'Save a photo of your sketch.'],
    ['Anywhere you can sit comfortably'],
  ),
  'photo_04': QuestGuide(
    ['Look around for three interesting details.', 'Photograph one detail with permission if needed.', 'Save the moment.'],
    ['Public garden', 'Safe nearby public space'],
  ),
  'nature_01': QuestGuide(
    [
      'Choose a safe outdoor spot.',
      'Bring water and a snack if you want.',
      'Enjoy the view and take one photo.',
    ],
    ['Public park', 'Botanical garden', 'Sunset viewpoint'],
  ),
  'nature_02': QuestGuide(
    [
      'Choose a safe walking route.',
      'Walk for at least 30 minutes at your own pace.',
      'Capture one detail along the way.',
    ],
    ['Public park', 'Jogging track', 'Pedestrian walkway'],
  ),
  'food_01': QuestGuide(
    [
      'Pick a cafe you have not visited.',
      'Check the menu against your budget.',
      'Try one item and capture the experience.',
    ],
    ['Coffee shop', 'Local cafe', 'Bakery cafe'],
  ),
  'food_02': QuestGuide(
    [
      'Choose a food market.',
      'Try one affordable local snack.',
      'Photograph your favorite discovery.',
    ],
    ['Street food market', 'Traditional market', 'Food court'],
  ),
  'art_01': QuestGuide(
    [
      'Check museum hours and tickets.',
      'Explore at least one exhibition.',
      'Photograph a permitted area or the entrance.',
    ],
    ['Museum', 'History museum', 'Cultural center'],
  ),
  'art_02': QuestGuide(
    [
      'Find a gallery with an open exhibition.',
      'Look closely at three artworks.',
      'Document a permitted area or the entrance.',
    ],
    ['Art gallery', 'Art space', 'Cultural center'],
  ),
  'sports_01': QuestGuide(
    [
      'Invite at least one partner.',
      'Book a court or find a suitable free space.',
      'Play at your own pace and document the session.',
    ],
    ['Badminton court', 'Sports center', 'Community sports hall'],
    minimumPeople: 2,
  ),
  'sports_02': QuestGuide(
    [
      'Prepare a safe bicycle and helmet.',
      'Choose a suitable cycling route.',
      'Capture one photo when safely stopped.',
    ],
    ['Cycling track', 'City park', 'Car free day route'],
  ),
  'wellness_01': QuestGuide(
    [
      'Find a calm place.',
      'Spend a few minutes away from your phone.',
      'Take a photo of the surroundings.',
    ],
    ['Quiet park', 'Public garden', 'Open green space'],
  ),
  'wellness_02': QuestGuide(
    [
      'Check available treatments and prices.',
      'Book a session if required.',
      'Document the outing without photographing others.',
    ],
    ['Spa', 'Wellness center', 'Massage studio'],
  ),
  'creative_01': QuestGuide(
    [
      'Check workshop availability and cost.',
      'Make one pottery piece.',
      'Photograph your creation.',
    ],
    ['Pottery studio', 'Ceramics workshop', 'Craft studio'],
  ),
  'creative_02': QuestGuide(
    [
      'Bring paper and a pencil.',
      'Choose something to sketch.',
      'Spend at least 15 minutes drawing and photograph the result.',
    ],
    ['Public garden', 'Park', 'Art space'],
  ),
  'entertainment_01': QuestGuide(
    [
      'Choose a movie and check its age rating.',
      'Check showtimes and ticket prices.',
      'Photograph your ticket or cinema lobby, not the film.',
    ],
    ['Cinema', 'Independent cinema', 'Film screening venue'],
  ),
  'entertainment_02': QuestGuide(
    [
      'Invite at least one friend.',
      'Check room prices and availability.',
      'Sing a few songs and capture a permitted photo.',
    ],
    ['Karaoke venue', 'Family karaoke', 'Entertainment center'],
    minimumPeople: 2,
  ),
  'shopping_01': QuestGuide(
    [
      'Set a spending limit.',
      'Browse a thrift shop and find one interesting item.',
      'Photograph your find if permitted; buying is optional.',
    ],
    ['Thrift store', 'Preloved market', 'Vintage shop'],
  ),
  'shopping_02': QuestGuide(
    [
      'Visit a shopping area.',
      'Browse three displays without pressure to buy.',
      'Photograph one interesting detail if permitted.',
    ],
    ['Shopping mall', 'Local shopping street', 'Lifestyle market'],
  ),
  'travel_01': QuestGuide(
    [
      'Choose a public neighborhood or landmark.',
      'Plan a safe route and travel budget.',
      'Explore and photograph one new discovery.',
    ],
    ['Tourist attraction', 'Historic district', 'City landmark'],
  ),
  'travel_02': QuestGuide(
    [
      'Choose a destination within your budget.',
      'Plan transportation and accommodation if needed.',
      'Capture a photo of your trip.',
    ],
    ['Weekend destination', 'Nature resort', 'Tourist town'],
  ),
  'learning_01': QuestGuide(
    [
      'Find a library open to visitors.',
      'Read something new for at least 20 minutes.',
      'Photograph the book or a permitted area.',
    ],
    ['Public library', 'Reading room', 'Community library'],
  ),
  'learning_02': QuestGuide(
    [
      'Find a workshop that suits your interests.',
      'Check eligibility, schedule and costs.',
      'Attend and document one thing you learned.',
    ],
    ['Community workshop', 'Learning center', 'Creative class'],
  ),
  'social_01': QuestGuide(
    [
      'Contact a volunteer organization and confirm availability.',
      'Join an approved activity; you may attend alone.',
      'Document a permitted moment without exposing others.',
    ],
    ['Volunteer organization', 'Community center', 'Charity event'],
  ),
  'social_02': QuestGuide(
    [
      'Invite at least one friend.',
      'Choose a game and a suitable place.',
      'Play a round and document the game.',
    ],
    ['Board game cafe', 'Community space', 'Cafe'],
    minimumPeople: 2,
  ),
  'photo_01': QuestGuide(
    [
      'Choose a safe walking area.',
      'Photograph three details you find interesting.',
      'Choose one favorite photo for your LoreCard.',
    ],
    ['Public park', 'Historic district', 'City landmark'],
  ),
  'photo_02': QuestGuide(
    [
      'Find a photo booth and check the price.',
      'Take a set of photos.',
      'Save one photo as your documentation.',
    ],
    ['Photo booth', 'Self photo studio', 'Shopping mall'],
  ),
  'nature_03': QuestGuide(
    [
      'Choose a safe public park.',
      'Collect ordinary litter only with appropriate protection; avoid sharp or hazardous waste.',
      'Dispose of it properly and take a photo.',
    ],
    ['Public park', 'Community garden', 'Green space'],
  ),
  'food_03': QuestGuide(
    [
      'Find a breakfast place within budget.',
      'Try one new dish.',
      'Photograph your meal.',
    ],
    ['Breakfast cafe', 'Local food stall', 'Traditional market'],
  ),
  'art_03': QuestGuide(
    [
      'Check performance dates and eligibility.',
      'Choose a ticket within your budget.',
      'Photograph the programme or permitted lobby.',
    ],
    ['Theatre', 'Cultural center', 'Performing arts venue'],
  ),
  'sports_03': QuestGuide(
    [
      'Pick a beginner-friendly sport.',
      'Check equipment, price and safety requirements.',
      'Attend the session and take a photo afterwards.',
    ],
    ['Sports center', 'Climbing gym', 'Fitness studio'],
  ),
  'wellness_03': QuestGuide(
    [
      'Find a calm public spot.',
      'Spend 15 minutes resting or walking.',
      'Capture a peaceful detail.',
    ],
    ['Public garden', 'City park', 'Quiet green space'],
  ),
  'creative_03': QuestGuide(
    [
      'Compare available workshops and costs.',
      'Confirm skill level and supplies.',
      'Complete a piece and photograph it.',
    ],
    ['Art workshop', 'Craft studio', 'Creative learning center'],
  ),
  'entertainment_03': QuestGuide(
    [
      'Check event schedule, age rules and ticket price.',
      'Attend the show.',
      'Capture a permitted moment without disturbing others.',
    ],
    ['Live music venue', 'Concert hall', 'Community music event'],
  ),
  'shopping_03': QuestGuide(
    [
      'Find a market open to visitors.',
      'Browse local products and stay within budget.',
      'Photograph a permitted detail.',
    ],
    ['Artisan market', 'Creative bazaar', 'Local craft market'],
  ),
  'travel_03': QuestGuide(
    [
      'Compare tours and transportation.',
      'Check eligibility, timing and safety.',
      'Document one highlight.',
    ],
    ['Local tour operator', 'Tourist information center', 'Nature destination'],
  ),
  'learning_03': QuestGuide(
    [
      'Find a free talk or public library.',
      'Spend at least 30 minutes learning.',
      'Document a note or permitted photo.',
    ],
    ['Public library', 'Community center', 'Public lecture venue'],
  ),
  'social_03': QuestGuide(
    [
      'Find an open community event and check its participant requirements.',
      'Introduce yourself if comfortable.',
      'Take a photo of the venue or an object, with permission if people are visible.',
    ],
    ['Community center', 'Public meetup venue', 'Creative space'],
  ),
  'photo_03': QuestGuide(
    [
      'Compare packages and costs.',
      'Book a suitable session.',
      'Choose a favorite photo.',
    ],
    ['Photo studio', 'Portrait studio', 'Self photo studio'],
  ),
};
