// import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../screens/home_screen.dart';
import '../../screens/doctor_detail_screen.dart';
import '../../screens/booking_screen.dart';
import '../../screens/confirmation_screen.dart';
import '../../screens/appointments_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
    GoRoute(
      path: '/doctor/:doctorId',
      builder: (context, state) =>
          DoctorDetailScreen(doctorId: state.pathParameters['doctorId']!),
    ),
    GoRoute(
      path: '/booking/:doctorId',
      builder: (context, state) =>
          BookingScreen(doctorId: state.pathParameters['doctorId']!),
    ),
    GoRoute(
      path: '/confirmation/:appointmentId',
      builder: (context, state) => ConfirmationScreen(
        appointmentId: state.pathParameters['appointmentId']!,
      ),
    ),
    GoRoute(
      path: '/appointments',
      builder: (context, state) => const AppointmentsScreen(),
    ),
  ],
);
