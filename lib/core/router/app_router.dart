import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../screens/placeholder_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const PlaceholderScreen(title: 'Home'),
    ),
    GoRoute(
      path: '/doctor/:doctorId',
      builder: (context, state) => PlaceholderScreen(
        title: 'Doctor Details: ${state.pathParameters['doctorId']}',
      ),
    ),
    GoRoute(
      path: '/booking/:doctorId',
      builder: (context, state) => PlaceholderScreen(
        title: 'Book Appointment: ${state.pathParameters['doctorId']}',
      ),
    ),
    GoRoute(
      path: '/confirmation/:appointmentId',
      builder: (context, state) =>
          PlaceholderScreen(title: 'Booking Confirmation'),
    ),
    GoRoute(
      path: '/appointments',
      builder: (context, state) =>
          const PlaceholderScreen(title: 'My Appointments'),
    ),
  ],
);
