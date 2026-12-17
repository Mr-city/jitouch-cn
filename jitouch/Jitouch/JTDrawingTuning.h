#ifndef JTDrawingTuning_h
#define JTDrawingTuning_h

#include <math.h>
#include <stdbool.h>

/*
 * Personal tuning for the trackpad character recognizer.
 *
 * Upstream reused the very wide index-to-ring pinch distance (0.33 of the
 * trackpad width) as the minimum spacing for hand drawing. That made drawing
 * require splayed fingers. Drawing now has its own distance preference:
 *
 * - One-finger writing uses the remaining finger after a relaxed two-finger
 *   touch; 0.06 is about a comfortable adjacent-finger gap.
 * - Two-finger writing still needs a deliberately wider pose than ordinary
 *   scrolling, but defaults to 0.14 instead of 0.33.
 */
#define JT_DRAWING_DEFAULT_ONE_FINGER_DISTANCE 0.06f
#define JT_DRAWING_DEFAULT_TWO_FINGER_DISTANCE 0.14f
#define JT_DRAWING_MAX_FINGER_DISTANCE 0.80f

/* Give the hand time to put down two fingers, then lift one to start writing. */
#define JT_DRAWING_MIN_ONE_FINGER_ARM_SECONDS 0.60

/* Normal trackpad sensitivity is 4..10; dividing by 18 instead of 10 keeps
 * gentle-but-deliberate contacts from being rejected as too light. */
#define JT_DRAWING_PRESSURE_DIVISOR 18.0f

/* Both fingertips must move enough to be drawing, while staying together. */
#define JT_DRAWING_MIN_FINGER_MOVEMENT_SQR 0.0015f
#define JT_DRAWING_MAX_PAIR_DISTANCE_CHANGE_SQR 0.18f

/* Do not flash-cancel a stroke because its first few motion samples wobble. */
#define JT_DRAWING_MAX_WEAK_DIRECTION_SAMPLES 6

/* A mostly vertical stroke within 25 degrees of straight up/down is treated
 * as the plain Up/Down gesture instead of losing the wiggle to an angled
 * variant or a low-confidence rejection. */
#define JT_DRAWING_VERTICAL_STROKE_MAX_SLOPE 0.4663f
#define JT_DRAWING_VERTICAL_STROKE_MIN_DELTA 0.04f

static inline bool JTDrawingSpacingIsUsable(float horizontalDistance,
                                             float minimumDistance) {
    float distance = fabsf(horizontalDistance);
    return distance > minimumDistance && distance < JT_DRAWING_MAX_FINGER_DISTANCE;
}

static inline bool JTDrawingPressureIsUsable(float fingerSize,
                                              float sensitivity) {
    return fingerSize > sensitivity / JT_DRAWING_PRESSURE_DIVISOR;
}

static inline double JTDrawingArmTimeout(double tapClickSpeed) {
    return tapClickSpeed > JT_DRAWING_MIN_ONE_FINGER_ARM_SECONDS
        ? tapClickSpeed
        : JT_DRAWING_MIN_ONE_FINGER_ARM_SECONDS;
}

static inline bool JTDrawingMotionConfirmsTwoFingerWrite(
    float firstFingerTravelSqr,
    float secondFingerTravelSqr,
    float initialPairDistanceSqr,
    float currentPairDistanceSqr) {
    return firstFingerTravelSqr > JT_DRAWING_MIN_FINGER_MOVEMENT_SQR &&
           secondFingerTravelSqr > JT_DRAWING_MIN_FINGER_MOVEMENT_SQR &&
           fabsf(initialPairDistanceSqr - currentPairDistanceSqr) <
               JT_DRAWING_MAX_PAIR_DISTANCE_CHANGE_SQR;
}

/* Returns 1 for upward, -1 for downward, 0 when the stroke is not vertical. */
static inline int JTDrawingVerticalStrokeDirection(float dx, float dy) {
    if (dy >= JT_DRAWING_VERTICAL_STROKE_MIN_DELTA &&
        fabsf(dx) <= dy * JT_DRAWING_VERTICAL_STROKE_MAX_SLOPE) {
        return 1;
    }
    if (-dy >= JT_DRAWING_VERTICAL_STROKE_MIN_DELTA &&
        fabsf(dx) <= -dy * JT_DRAWING_VERTICAL_STROKE_MAX_SLOPE) {
        return -1;
    }
    return 0;
}

#endif /* JTDrawingTuning_h */
