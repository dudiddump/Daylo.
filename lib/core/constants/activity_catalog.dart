import '../../models/activity.dart';

class ActivityCatalog {
  static const activities = <Activity>[
    Activity(
      id: 'nature_04', title: '15-Minute Fresh Air', category: 'nature',
      description: 'Put your phone away and take a short walk somewhere safe and nearby.',
      minCost: 0, maxCost: 0, duration: '15 minutes', mapsQuery: 'public park',
    ),
    Activity(
      id: 'creative_04', title: 'Pocket Sketch', category: 'creative',
      description: 'Take a piece of paper and sketch an everyday object without scrolling.',
      minCost: 0, maxCost: 0, duration: '10 minutes', mapsQuery: '',
    ),
    Activity(
      id: 'photo_04', title: 'Little Details', category: 'photography',
      description: 'Notice three interesting details nearby and capture one photo to remember.',
      minCost: 0, maxCost: 0, duration: '15 minutes', mapsQuery: 'public garden',
    ),
    Activity(
      id: 'nature_01',
      title: 'Sunset Picnic',
      category: 'nature',
      description:
          'Bring some snacks, find a cozy spot, '
          'and enjoy the golden hour.',
      minCost: 0,
      maxCost: 50000,
      duration: '1 - 2 hours',
      mapsQuery: 'public park',
    ),
    Activity(
      id: 'nature_02',
      title: 'Morning Walk',
      category: 'nature',
      description:
          'Start your day with fresh air and '
          'a peaceful walk outside.',
      minCost: 0,
      maxCost: 0,
      duration: '30 - 60 minutes',
      mapsQuery: 'public park jogging track',
    ),
    Activity(
      id: 'food_01',
      title: 'Cafe Hopping',
      category: 'food',
      description:
          'Discover a new cafe and try '
          'something you have never ordered.',
      minCost: 25000,
      maxCost: 100000,
      duration: '1 - 3 hours',
      mapsQuery: 'coffee shop',
    ),
    Activity(
      id: 'food_02',
      title: 'Street Food Hunt',
      category: 'food',
      description:
          'Explore local street food and '
          'find your new favorite snack.',
      minCost: 10000,
      maxCost: 75000,
      duration: '1 - 2 hours',
      mapsQuery: 'street food market',
    ),
    Activity(
      id: 'art_01',
      title: 'Museum Date',
      category: 'art',
      description:
          'Spend an afternoon discovering '
          'art, history, and culture.',
      minCost: 0,
      maxCost: 50000,
      duration: '1 - 3 hours',
      mapsQuery: 'museum',
    ),
    Activity(
      id: 'art_02',
      title: 'Gallery Hopping',
      category: 'art',
      description:
          'Visit an art gallery and discover '
          'something that inspires you.',
      minCost: 0,
      maxCost: 100000,
      duration: '1 - 2 hours',
      mapsQuery: 'art gallery',
    ),
    Activity(
      id: 'sports_01',
      title: 'Badminton Session',
      category: 'sports',
      description:
          'Get moving and challenge '
          'your favorite people.',
      minCost: 25000,
      maxCost: 100000,
      duration: '1 - 2 hours',
      mapsQuery: 'badminton court',
      companions: ['duo', 'group'],
    ),
    Activity(
      id: 'sports_02',
      title: 'Cycling Day',
      category: 'sports',
      description:
          'Explore a new route and '
          'enjoy the outdoors.',
      minCost: 0,
      maxCost: 100000,
      duration: '1 - 2 hours',
      mapsQuery: 'cycling track',
    ),
    Activity(
      id: 'wellness_01',
      title: 'Mindful Morning',
      category: 'wellness',
      description:
          'Take a quiet moment to breathe '
          'and reconnect with yourself.',
      minCost: 0,
      maxCost: 0,
      duration: '30 minutes',
      mapsQuery: 'quiet public park',
    ),
    Activity(
      id: 'wellness_02',
      title: 'Spa Day',
      category: 'wellness',
      description:
          'Give yourself a relaxing '
          'little treat.',
      minCost: 150000,
      maxCost: 500000,
      duration: '1 - 3 hours',
      mapsQuery: 'spa and wellness',
    ),
    Activity(
      id: 'creative_01',
      title: 'Pottery Workshop',
      category: 'creative',
      description:
          'Make something with your hands '
          'and take home a new memory.',
      minCost: 150000,
      maxCost: 350000,
      duration: '2 - 3 hours',
      mapsQuery: 'pottery workshop',
    ),
    Activity(
      id: 'creative_02',
      title: 'Sketch Outside',
      category: 'creative',
      description:
          'Bring a notebook and draw '
          'whatever catches your eye.',
      minCost: 0,
      maxCost: 0,
      duration: '30 - 60 minutes',
      mapsQuery: 'public garden',
    ),
    Activity(
      id: 'entertainment_01',
      title: 'Movie Night',
      category: 'entertainment',
      description:
          'Put your phone away and '
          'enjoy a movie on the big screen.',
      minCost: 35000,
      maxCost: 150000,
      duration: '2 - 3 hours',
      mapsQuery: 'cinema',
    ),
    Activity(
      id: 'entertainment_02',
      title: 'Karaoke Night',
      category: 'entertainment',
      description:
          'Sing your favorite songs '
          'with your favorite people.',
      minCost: 50000,
      maxCost: 200000,
      duration: '1 - 3 hours',
      mapsQuery: 'karaoke',
      companions: ['duo', 'group'],
    ),
    Activity(
      id: 'shopping_01',
      title: 'Thrift Hunt',
      category: 'shopping',
      description:
          'Find unique pieces and '
          'give them a second life.',
      minCost: 25000,
      maxCost: 250000,
      duration: '1 - 3 hours',
      mapsQuery: 'thrift store',
    ),
    Activity(
      id: 'shopping_02',
      title: 'Window Shopping',
      category: 'shopping',
      description:
          'Explore new stores without '
          'committing to a purchase.',
      minCost: 0,
      maxCost: 0,
      duration: '1 - 2 hours',
      mapsQuery: 'shopping mall',
    ),
    Activity(
      id: 'travel_01',
      title: 'Explore Your City',
      category: 'travel',
      description:
          'Visit a neighborhood you '
          'have never explored before.',
      minCost: 0,
      maxCost: 100000,
      duration: '2 - 4 hours',
      mapsQuery: 'local tourist attraction',
    ),
    Activity(
      id: 'travel_02',
      title: 'Weekend Escape',
      category: 'travel',
      description:
          'Plan a short getaway and '
          'discover somewhere new.',
      minCost: 500000,
      maxCost: 1500000,
      duration: '1 - 2 days',
      mapsQuery: 'weekend getaway destination',
    ),
    Activity(
      id: 'learning_01',
      title: 'Library Date',
      category: 'learning',
      description:
          'Find a new book and spend '
          'some time reading offline.',
      minCost: 0,
      maxCost: 0,
      duration: '1 - 2 hours',
      mapsQuery: 'public library',
    ),
    Activity(
      id: 'learning_02',
      title: 'Learn Something New',
      category: 'learning',
      description:
          'Join a workshop and discover '
          'a skill you have always wanted.',
      minCost: 0,
      maxCost: 500000,
      duration: '2 - 4 hours',
      mapsQuery: 'community workshop',
    ),
    Activity(
      id: 'social_01',
      title: 'Volunteer Day',
      category: 'social',
      description:
          'Give your time to a cause '
          'that matters to you.',
      minCost: 0,
      maxCost: 0,
      duration: '2 - 4 hours',
      mapsQuery: 'volunteer community center',
    ),
    Activity(
      id: 'social_02',
      title: 'Board Game Hangout',
      category: 'social',
      description:
          'Get together and enjoy '
          'a friendly competition.',
      minCost: 25000,
      maxCost: 100000,
      duration: '1 - 3 hours',
      mapsQuery: 'board game cafe',
      companions: ['duo', 'group'],
    ),
    Activity(
      id: 'photo_01',
      title: 'Photo Walk',
      category: 'photography',
      description:
          'Capture little moments '
          'around your neighborhood.',
      minCost: 0,
      maxCost: 0,
      duration: '1 - 2 hours',
      mapsQuery: 'photogenic public places',
    ),
    Activity(
      id: 'photo_02',
      title: 'Photo Booth Memories',
      category: 'photography',
      description:
          'Make silly poses and '
          'bring home some memories.',
      minCost: 25000,
      maxCost: 100000,
      duration: '30 - 60 minutes',
      mapsQuery: 'photo booth',
    ),

    Activity(
      id: 'nature_03',
      title: 'Park Cleanup',
      category: 'nature',
      description: 'Spend a little time caring for a public green space.',
      minCost: 0,
      maxCost: 0,
      duration: '15 - 30 minutes',
      mapsQuery: 'public park',
      companions: ['solo', 'duo', 'group'],
    ),
    Activity(
      id: 'food_03',
      title: 'Breakfast Discovery',
      category: 'food',
      description: 'Try a breakfast spot you have not visited.',
      minCost: 15000,
      maxCost: 75000,
      duration: '30 - 60 minutes',
      mapsQuery: 'breakfast restaurant',
      companions: ['solo', 'duo', 'group'],
    ),
    Activity(
      id: 'art_03',
      title: 'Live Theatre Night',
      category: 'art',
      description: 'Watch a local stage performance.',
      minCost: 100000,
      maxCost: 450000,
      duration: '2 - 3 hours',
      mapsQuery: 'theatre performance',
      companions: ['solo', 'duo', 'group'],
    ),
    Activity(
      id: 'sports_03',
      title: 'Try a New Sport',
      category: 'sports',
      description: 'Book a beginner-friendly activity or lesson.',
      minCost: 100000,
      maxCost: 350000,
      duration: '1 - 2 hours',
      mapsQuery: 'beginner sports class',
      companions: ['solo', 'duo', 'group'],
    ),
    Activity(
      id: 'wellness_03',
      title: 'Slow Afternoon',
      category: 'wellness',
      description: 'Take a gentle offline break outdoors.',
      minCost: 0,
      maxCost: 0,
      duration: '15 - 30 minutes',
      mapsQuery: 'public garden',
      companions: ['solo', 'duo', 'group'],
    ),
    Activity(
      id: 'creative_03',
      title: 'Creative Masterclass',
      category: 'creative',
      description: 'Learn a new craft through an extended class.',
      minCost: 350000,
      maxCost: 800000,
      duration: '3 - 5 hours',
      mapsQuery: 'creative art workshop',
      companions: ['solo', 'duo', 'group'],
    ),
    Activity(
      id: 'entertainment_03',
      title: 'Live Music Outing',
      category: 'entertainment',
      description: 'Enjoy an in-person music performance.',
      minCost: 50000,
      maxCost: 300000,
      duration: '1 - 3 hours',
      mapsQuery: 'live music venue',
      companions: ['solo', 'duo', 'group'],
    ),
    Activity(
      id: 'shopping_03',
      title: 'Local Makers Market',
      category: 'shopping',
      description: 'Discover products from local makers.',
      minCost: 0,
      maxCost: 100000,
      duration: '1 - 2 hours',
      mapsQuery: 'artisan market',
      companions: ['solo', 'duo', 'group'],
    ),
    Activity(
      id: 'travel_03',
      title: 'Guided Day Trip',
      category: 'travel',
      description: 'Discover a destination on a planned day trip.',
      minCost: 300000,
      maxCost: 900000,
      duration: '4 - 8 hours',
      mapsQuery: 'guided day tour',
      companions: ['solo', 'duo', 'group'],
    ),
    Activity(
      id: 'learning_03',
      title: 'Free Learning Hour',
      category: 'learning',
      description: 'Attend a free public talk or read a new topic.',
      minCost: 0,
      maxCost: 0,
      duration: '30 - 60 minutes',
      mapsQuery: 'free public lecture library',
      companions: ['solo', 'duo', 'group'],
    ),
    Activity(
      id: 'social_03',
      title: 'Community Meetup',
      category: 'social',
      description: 'Meet new people through a public community event.',
      minCost: 0,
      maxCost: 100000,
      duration: '1 - 2 hours',
      mapsQuery: 'community meetup',
      companions: ['solo', 'duo', 'group'],
    ),
    Activity(
      id: 'photo_03',
      title: 'Photo Studio Session',
      category: 'photography',
      description: 'Plan a creative studio photo session.',
      minCost: 250000,
      maxCost: 750000,
      duration: '1 - 2 hours',
      mapsQuery: 'photo studio',
      companions: ['solo', 'duo', 'group'],
    ),
  ];
}
