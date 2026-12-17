#include <math.h>
#include <stdio.h>
#include <stdlib.h>

#include "JTDrawingTuning.h"

static int assertions;

static void Assert(bool condition, const char *message) {
    assertions++;
    if (!condition) {
        fprintf(stderr, "FAIL: %s\n", message);
        exit(1);
    }
}

int main(void) {
    /* Relaxed one-finger writing: nearby fingertips arm the gesture. */
    Assert(!JTDrawingSpacingIsUsable(0.04f, JT_DRAWING_DEFAULT_ONE_FINGER_DISTANCE),
           "fingers at the same spot do not arm writing");
    Assert(JTDrawingSpacingIsUsable(0.07f, JT_DRAWING_DEFAULT_ONE_FINGER_DISTANCE),
           "slightly separated fingers arm one-finger writing");
    Assert(JTDrawingSpacingIsUsable(0.10f, JT_DRAWING_DEFAULT_ONE_FINGER_DISTANCE),
           "comfortable adjacent fingers arm one-finger writing");
    Assert(!JTDrawingSpacingIsUsable(0.85f, JT_DRAWING_DEFAULT_ONE_FINGER_DISTANCE),
           "implausibly wide contacts are still rejected");
    Assert(JT_DRAWING_DEFAULT_ONE_FINGER_DISTANCE < 0.33f / 3.0f,
           "default one-finger gap is several times narrower than upstream geometry");

    /* Two-finger writing is still easier than the original 0.33 threshold. */
    Assert(!JTDrawingSpacingIsUsable(0.12f, JT_DRAWING_DEFAULT_TWO_FINGER_DISTANCE),
           "ordinary close-finger scrolling does not arm two-finger writing by default");
    Assert(JTDrawingSpacingIsUsable(0.15f, JT_DRAWING_DEFAULT_TWO_FINGER_DISTANCE),
           "a moderate deliberate gap arms two-finger writing");
    Assert(JTDrawingSpacingIsUsable(0.33f, JT_DRAWING_DEFAULT_TWO_FINGER_DISTANCE),
           "the old wide pose remains available as a manual setting");
    Assert(JT_DRAWING_DEFAULT_TWO_FINGER_DISTANCE < 0.33f / 2.0f,
           "default two-finger writing gap is less than half the upstream distance");

    /* Lighter contacts count; the generic sensitivity slider still matters. */
    Assert(JTDrawingPressureIsUsable(0.50f, 8.0f),
           "a gentle finger counts at high sensitivity");
    Assert(!JTDrawingPressureIsUsable(0.30f, 8.0f),
           "a barely-there hover contact is still ignored");
    Assert(JTDrawingPressureIsUsable(0.60f, 10.0f),
           "high sensitivity remains usable");
    Assert(!JTDrawingPressureIsUsable(0.20f, 4.0f),
           "low sensitivity still requires a little contact pressure");

    /* Arming lasts long enough to lift one finger deliberately. */
    Assert(fabs(JTDrawingArmTimeout(0.25) - 0.60) < 0.0001,
           "fast taps get a longer one-finger-writing arming window");
    Assert(fabs(JTDrawingArmTimeout(0.75) - 0.75) < 0.0001,
           "a slower configured tap speed is never shortened");

    /* Motion check before accepting two-finger writing. */
    Assert(JTDrawingMotionConfirmsTwoFingerWrite(0.002f, 0.002f, 0.040f, 0.060f),
           "both fingers moving a little while staying together confirms writing");
    Assert(!JTDrawingMotionConfirmsTwoFingerWrite(0.001f, 0.040f, 0.040f, 0.040f),
           "one stationary finger is not a two-finger write");
    Assert(!JTDrawingMotionConfirmsTwoFingerWrite(0.040f, 0.040f, 0.040f, 0.260f),
           "fingers spreading apart are rejected");

    /* Up/Down strokes tolerate wrist drift without becoming angled variants. */
    Assert(JTDrawingVerticalStrokeDirection(0.004f, 0.100f) == 1,
           "a straight upward stroke is Up");
    Assert(JTDrawingVerticalStrokeDirection(0.035f, 0.100f) == 1,
           "upward writing with modest sideways drift still counts as Up");
    Assert(JTDrawingVerticalStrokeDirection(-0.035f, 0.100f) == 1,
           "upward writing drifting the other way also counts as Up");
    Assert(JTDrawingVerticalStrokeDirection(0.100f, 0.100f) == 0,
           "a deliberate 45-degree diagonal is not rewritten as Up");
    Assert(JTDrawingVerticalStrokeDirection(0.020f, -0.080f) == -1,
           "a mostly downward stroke with drift counts as Down");
    Assert(JTDrawingVerticalStrokeDirection(0.100f, -0.080f) == 0,
           "a diagonal downward stroke keeps its diagonal classification");
    Assert(JTDrawingVerticalStrokeDirection(0.0f, 0.020f) == 0,
           "a tiny jitter is not a vertical gesture");
    Assert(JT_DRAWING_MAX_WEAK_DIRECTION_SAMPLES >= 6,
           "early direction wobble gets several samples to recover before cancel");

    printf("drawing tuning tests passed (%d assertions)\n", assertions);
    return 0;
}
