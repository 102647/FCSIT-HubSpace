const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore, FieldValue, Timestamp, } = require("firebase-admin/firestore");

// Initialize Firebase Admin
initializeApp();

const db = getFirestore();

// ==========================================
// GENERATE BOOKING CALENDAR ID
// ==========================================

function getCalendarId(spaceId, timestamp) {
  const date = timestamp.toDate();

  const parts = new Intl.DateTimeFormat("en-US", {
    timeZone: "Asia/Kuching",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).formatToParts(date);

  const values = Object.fromEntries(
    parts.map((part) => [part.type, part.value])
  );

  return `${spaceId}_${values.year}${values.month}${values.day}`;
}

// ==========================================
// SECRETARIAT BOOKING MANAGEMENT
// ==========================================

exports.reviewBooking = onCall(async (request) => {

  // STEP 1: VERIFY AUTHENTICATION

  if (!request.auth) {
    throw new HttpsError(
      "unauthenticated",
      "Please log in before reviewing bookings."
    );
  }

  // STEP 2: VERIFY SECRETARIAT ROLE

  if (request.auth.token.secretariat !== true) {
    throw new HttpsError(
      "permission-denied",
      "Only authorized secretariat members can review bookings."
    );
  }

  // STEP 3: RETRIEVE REQUEST INFORMATION

  const { bookingId, action } = request.data || {};

  if (
    typeof bookingId !== "string" ||
    bookingId.trim().length === 0 ||
    bookingId.length > 200
  ) {
    throw new HttpsError(
      "invalid-argument",
      "A valid booking ID is required."
    );
  }

  if (action !== "approve" && action !== "reject") {
    throw new HttpsError(
      "invalid-argument",
      "Invalid booking action."
    );
  }

  const bookingRef = db
    .collection("bookings")
    .doc(bookingId);

  // ==========================================
  // STEP 4: PROCESS BOOKING
  // ==========================================

  return await db.runTransaction(async (transaction) => {

    const bookingSnapshot =
      await transaction.get(bookingRef);

    if (!bookingSnapshot.exists) {
      throw new HttpsError(
        "not-found",
        "Booking not found."
      );
    }

    const booking = bookingSnapshot.data();

    // Only pending bookings can be reviewed.
    if (booking.status !== "pending") {
      throw new HttpsError(
        "failed-precondition",
        "This booking has already been processed."
      );
    }

    if (
      typeof booking.spaceId !== "string" ||
      !booking.startTime ||
      typeof booking.startTime.toDate !== "function"
    ) {
      throw new HttpsError(
        "failed-precondition",
        "Invalid booking information."
      );
    }

    // Verify that the requested space is a room.
    const spaceRef = db
      .collection("spaces")
      .doc(booking.spaceId);

    const spaceSnapshot =
      await transaction.get(spaceRef);

    if (!spaceSnapshot.exists) {
      throw new HttpsError(
        "not-found",
        "Requested space not found."
      );
    }

    const space = spaceSnapshot.data();

    if (String(space.type || "").toLowerCase() !== "room") {
      throw new HttpsError(
        "failed-precondition",
        "Only room bookings require secretariat approval."
      );
    }

    // ==========================================
    // APPROVE BOOKING
    // ==========================================

    if (action === "approve") {

      if (space.status === "Maintenance") {
        throw new HttpsError(
          "failed-precondition",
          "This room is under maintenance."
        );
      }

      transaction.update(bookingRef, {
        status: "confirmed",
        reviewedBy: request.auth.uid,
        reviewedAt: FieldValue.serverTimestamp(),
      });

      return {
        success: true,
        message: "Booking approved successfully.",
      };
    }

    // ==========================================
    // REJECT BOOKING
    // ==========================================

    const calendarId = getCalendarId(
      booking.spaceId,
      booking.startTime
    );

    const calendarRef = db
      .collection("bookingCalendars")
      .doc(calendarId);

    const calendarSnapshot =
      await transaction.get(calendarRef);

    if (!calendarSnapshot.exists) {
      throw new HttpsError(
        "failed-precondition",
        "Reservation calendar not found."
      );
    }

    const reservations =
      calendarSnapshot.data().reservations;

    if (!Array.isArray(reservations)) {
      throw new HttpsError(
        "failed-precondition",
        "Invalid reservation calendar."
      );
    }

    const hasReservation = reservations.some(
      (reservation) => reservation.bookingId === bookingId
    );

    if (!hasReservation) {
      throw new HttpsError(
        "failed-precondition",
        "Booking reservation was not found in the calendar."
      );
    }

    // Remove the rejected reservation.
    const updatedReservations = reservations.filter(
      (reservation) => reservation.bookingId !== bookingId
    );

    transaction.update(calendarRef, {
      reservations: updatedReservations,
    });

    // Update booking status.
    transaction.update(bookingRef, {
      status: "rejected",
      reviewedBy: request.auth.uid,
      reviewedAt: FieldValue.serverTimestamp(),
    });

    return {
      success: true,
      message: "Booking rejected successfully.",
    };
  });
});

// ==========================================
// SECURE BOOKING CREATION
// ==========================================

exports.createBooking = onCall(async (request) => {

  // STEP 1: VERIFY USER AUTHENTICATION

  if (!request.auth) {
    throw new HttpsError(
      "unauthenticated",
      "Please log in before creating a booking."
    );
  }

  const userId = request.auth.uid;

  // STEP 2: RETRIEVE BOOKING INFORMATION

  const {
    spaceId,
    startTime,
    endTime,
  } = request.data || {};

  // STEP 3: VALIDATE SPACE ID

  if (
    typeof spaceId !== "string" ||
    spaceId.trim().length === 0 ||
    spaceId.includes("/") ||
    spaceId.length > 100
  ) {
    throw new HttpsError(
      "invalid-argument",
      "A valid space ID is required."
    );
  }

  // STEP 4: VALIDATE BOOKING TIME

  // Flutter must send ISO 8601 date strings
  // with UTC (Z) or an explicit time-zone offset.

  const isoWithZone =
    /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?(?:Z|[+-]\d{2}:\d{2})$/;

  if (
    typeof startTime !== "string" ||
    typeof endTime !== "string" ||
    !isoWithZone.test(startTime) ||
    !isoWithZone.test(endTime)
  ) {
    throw new HttpsError(
      "invalid-argument",
      "Valid booking dates with time zones are required."
    );
  }

  const startDate = new Date(startTime);
  const endDate = new Date(endTime);

  const startMillis = startDate.getTime();
  const endMillis = endDate.getTime();

  if (
    !Number.isFinite(startMillis) ||
    !Number.isFinite(endMillis)
  ) {
    throw new HttpsError(
      "invalid-argument",
      "Invalid booking date."
    );
  }

  if (startMillis <= Date.now()) {
    throw new HttpsError(
      "invalid-argument",
      "Booking must be for a future time."
    );
  }

  if (endMillis <= startMillis) {
    throw new HttpsError(
      "invalid-argument",
      "End time must be after start time."
    );
  }

  // STEP 5: GENERATE CALENDAR DATE

  function getLocalDateKey(date) {
    const parts = new Intl.DateTimeFormat("en-US", {
      timeZone: "Asia/Kuching",
      year: "numeric",
      month: "2-digit",
      day: "2-digit",
    }).formatToParts(date);

    const values = Object.fromEntries(
      parts.map(part => [part.type, part.value])
    );

    return (
      `${values.year}${values.month}${values.day}`
    );
  }

  const startDay = getLocalDateKey(startDate);
  const endDay = getLocalDateKey(endDate);

  // The current calendar stores one day per document.
  if (startDay !== endDay) {
    throw new HttpsError(
      "invalid-argument",
      "Bookings must start and end on the same day."
    );
  }

  // STEP 6: PREPARE FIRESTORE REFERENCES

  const db = getFirestore();

  const spaceRef = db
    .collection("spaces")
    .doc(spaceId);

  const calendarId = `${spaceId}_${startDay}`;

  const calendarRef = db
    .collection("bookingCalendars")
    .doc(calendarId);

  const bookingRef = db
    .collection("bookings")
    .doc();

  const userRef = db
    .collection("users")
    .doc(userId);

  // STEP 7: CREATE BOOKING TRANSACTION

  return await db.runTransaction(async (transaction) => {

    // Read all required documents first.
    const spaceSnapshot =
      await transaction.get(spaceRef);

    const calendarSnapshot =
      await transaction.get(calendarRef);

    const userSnapshot =
      await transaction.get(userRef);

    // CHECK SPACE EXISTS

    if (!spaceSnapshot.exists) {
      throw new HttpsError(
        "not-found",
        "Selected space does not exist."
      );
    }

    const space = spaceSnapshot.data();

    // CHECK SPACE TYPE

    const spaceType =
      String(space.type || "").toLowerCase();

    if (
      spaceType !== "table" &&
      spaceType !== "room"
    ) {
      throw new HttpsError(
        "failed-precondition",
        "Invalid space type."
      );
    }

    // CHECK MAINTENANCE STATUS

    const spaceStatus =
      String(space.status || "").toLowerCase();

    if (spaceStatus === "maintenance") {
      throw new HttpsError(
        "failed-precondition",
        "This space is under maintenance."
      );
    }

    // STEP 8: CHECK EXISTING RESERVATIONS

    const reservations = calendarSnapshot.exists
      ? calendarSnapshot.data().reservations || []
      : [];

    if (!Array.isArray(reservations)) {
      throw new HttpsError(
        "failed-precondition",
        "Reservation calendar is invalid."
      );
    }

    for (const reservation of reservations) {

      // Fail safely if an existing reservation
      // contains an unexpected time format.
      if (
        !reservation ||
        !reservation.startTime ||
        !reservation.endTime ||
        typeof reservation.startTime.toMillis !== "function" ||
        typeof reservation.endTime.toMillis !== "function"
      ) {
        throw new HttpsError(
          "failed-precondition",
          "An existing reservation has invalid time data."
        );
      }

      const existingStart =
        reservation.startTime.toMillis();

      const existingEnd =
        reservation.endTime.toMillis();

      const isOverlapping =
        startMillis < existingEnd &&
        endMillis > existingStart;

      if (isOverlapping) {
        throw new HttpsError(
          "already-exists",
          "This space is already booked during the selected time."
        );
      }
    }

    // STEP 9: DETERMINE BOOKING STATUS

    const requiresApproval =
      spaceType === "room";

    const bookingStatus =
      requiresApproval ? "pending" : "confirmed";

    // STEP 10: CREATE BOOKING DATA

    const studentId =
      userSnapshot.exists &&
      typeof userSnapshot.data().studentId === "string" &&
      userSnapshot.data().studentId.trim().length > 0
        ? userSnapshot.data().studentId
        : userId;

    const bookingData = {
      id: bookingRef.id,
      userId: userId,
      studentId: studentId,
      spaceId: spaceId,
      startTime: Timestamp.fromDate(startDate),
      endTime: Timestamp.fromDate(endDate),
      status: bookingStatus,
      requiresApproval: requiresApproval,
      createdAt: FieldValue.serverTimestamp(),
    };

    // STEP 11: CREATE CALENDAR RESERVATION

    const updatedReservations = [
      ...reservations,
      {
        bookingId: bookingRef.id,
        userId: userId,
        startTime: Timestamp.fromDate(startDate),
        endTime: Timestamp.fromDate(endDate),
      },
    ];

    // STEP 12: WRITE BOTH RECORDS

    // Save booking information.
    transaction.create(
      bookingRef,
      bookingData
    );

    // Update reservation calendar.
    transaction.set(
      calendarRef,
      {
        spaceId: spaceId,
        date: startDay,
        reservations: updatedReservations,
      },
      { merge: true }
    );

    // STEP 13: RETURN RESULT

    return {
      success: true,
      bookingId: bookingRef.id,
      status: bookingStatus,
      message: requiresApproval
        ? "Room booking submitted for approval."
        : "Table booking confirmed successfully.",
    };

  });
});

// ==========================================
// SECURE BOOKING CANCELLATION
// ==========================================

exports.cancelBooking = onCall(async (request) => {

  // STEP 1: Verify authentication
  if (!request.auth) {
    throw new HttpsError(
      "unauthenticated",
      "Please log in before cancelling a booking."
    );
  }

  const userId = request.auth.uid;

  // STEP 2: Validate booking ID
  const { bookingId } = request.data || {};

  if (
    typeof bookingId !== "string" ||
    bookingId.trim().length === 0 ||
    bookingId.includes("/") ||
    bookingId.length > 200
  ) {
    throw new HttpsError(
      "invalid-argument",
      "A valid booking ID is required."
    );
  }

  const bookingRef = db
    .collection("bookings")
    .doc(bookingId);

  // STEP 3: Start secure transaction
  return await db.runTransaction(async (transaction) => {

    const bookingSnapshot =
      await transaction.get(bookingRef);

    if (!bookingSnapshot.exists) {
      throw new HttpsError(
        "not-found",
        "Booking not found."
      );
    }

    const booking = bookingSnapshot.data();

    // STEP 4: Verify booking ownership
    if (booking.userId !== userId) {
      throw new HttpsError(
        "permission-denied",
        "You cannot cancel another user's booking."
      );
    }

    // STEP 5: Check booking status
    if (
      booking.status !== "pending" &&
      booking.status !== "confirmed"
    ) {
      throw new HttpsError(
        "failed-precondition",
        "This booking cannot be cancelled."
      );
    }

    // STEP 6: Prevent cancellation after start
    if (
      !booking.startTime ||
      typeof booking.startTime.toMillis !== "function" ||
      booking.startTime.toMillis() <= Date.now()
    ) {
      throw new HttpsError(
        "failed-precondition",
        "Only future bookings can be cancelled."
      );
    }

    // STEP 7: Find reservation calendar
    const calendarId = getCalendarId(
      booking.spaceId,
      booking.startTime
    );

    const calendarRef = db
      .collection("bookingCalendars")
      .doc(calendarId);

    const calendarSnapshot =
      await transaction.get(calendarRef);

    if (!calendarSnapshot.exists) {
      throw new HttpsError(
        "failed-precondition",
        "Reservation calendar not found."
      );
    }

    const reservations =
      calendarSnapshot.data().reservations;

    if (!Array.isArray(reservations)) {
      throw new HttpsError(
        "failed-precondition",
        "Invalid reservation calendar."
      );
    }

    // STEP 8: Remove cancelled reservation
    const updatedReservations = reservations.filter(
      (reservation) =>
        reservation.bookingId !== bookingId
    );

    if (updatedReservations.length === reservations.length) {
      throw new HttpsError(
        "failed-precondition",
        "Booking reservation not found in calendar."
      );
    }

    // STEP 9: Update booking
    transaction.update(bookingRef, {
      status: "cancelled",
      cancelledAt: FieldValue.serverTimestamp(),
      cancelledBy: userId
    });

    // STEP 10: Update calendar
    transaction.update(calendarRef, {
      reservations: updatedReservations
    });

    return {
      success: true,
      message: "Booking cancelled successfully."
    };
  });
});