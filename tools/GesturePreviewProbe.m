#import <Cocoa/Cocoa.h>
#import "GesturePreviewView.h"

static long nonTransparentPixels(GesturePreviewView *view) {
    [view display];
    NSRect bounds = [view bounds];
    NSBitmapImageRep *rep = [view bitmapImageRepForCachingDisplayInRect:bounds];
    [view cacheDisplayInRect:bounds toBitmapImageRep:rep];
    long count = 0;
    unsigned char *data = rep.bitmapData;
    NSInteger bpp = rep.bitsPerPixel / 8;
    NSInteger row = rep.bytesPerRow;
    NSInteger w = rep.pixelsWide, h = rep.pixelsHigh;
    for (NSInteger y = 0; y < h; y++) {
        for (NSInteger x = 0; x < w; x++) {
            unsigned char a = data[y * row + x * bpp + (bpp - 1)];
            if (a > 8) count++;
        }
    }
    return count;
}

int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        NSArray *trackpad = @[@"One-Fix Left-Tap", @"One-Fix Right-Tap", @"One-Fix One-Slide",
            @"One-Fix Two-Slide-Up", @"One-Fix Two-Slide-Down", @"One-Fix-Press Two-Slide-Up",
            @"One-Fix-Press Two-Slide-Down", @"Two-Fix Index-Double-Tap", @"Two-Fix Middle-Double-Tap",
            @"Two-Fix Ring-Double-Tap", @"Two-Fix One-Slide-Up", @"Two-Fix One-Slide-Down",
            @"Two-Fix One-Slide-Left", @"Two-Fix One-Slide-Right", @"Three-Finger Tap",
            @"Three-Finger Click", @"Three-Finger Pinch-In", @"Three-Finger Pinch-Out",
            @"Three-Swipe-Up", @"Three-Swipe-Down", @"Three-Swipe-Left", @"Three-Swipe-Right",
            @"Four-Finger Tap", @"Four-Finger Click", @"Four-Swipe-Up", @"Four-Swipe-Down",
            @"Four-Swipe-Left", @"Four-Swipe-Right", @"Pinky-To-Index", @"Index-To-Pinky",
            @"Left-Side Scroll", @"Right-Side Scroll", @"Left-Side Volume Scrub",
            @"Right-Side Volume Scrub"];
        NSArray *magic = @[@"Middle-Fix Index-Near-Tap", @"Middle-Fix Index-Far-Tap",
            @"Index-Fix Middle-Near-Tap", @"Index-Fix Middle-Far-Tap", @"Middle-Fix Index-Slide-Out",
            @"Middle-Fix Index-Slide-In", @"Index-Fix Middle-Slide-Out", @"Index-Fix Middle-Slide-In",
            @"Three-Swipe-Left", @"Three-Swipe-Right", @"Three-Swipe-Up", @"Three-Swipe-Down",
            @"Three-Finger Click", @"V-Shape", @"Middle Click", @"Two-Fix One-Slide-Up",
            @"Two-Fix One-Slide-Down", @"Two-Fix One-Slide-Left", @"Two-Fix One-Slide-Right", @"Thumb"];
        NSArray *drawing = @[@"A", @"B", @"C", @"D", @"E", @"F", @"G", @"H", @"J", @"K",
            @"L", @"M", @"N", @"O", @"P", @"Q", @"R", @"S", @"T", @"U", @"V", @"W", @"X", @"Y", @"Z",
            @"Up", @"Down", @"Left", @"Right", @"Left-Right", @"Right-Left", @"Up-Left", @"Up-Right",
            @"Left-Up", @"Right-Up", @"/ Up", @"/ Down", @"\\ Up", @"\\ Down"];
        int failures = 0, checked = 0;
        for (int device = 0; device <= 1; device++) {
            NSArray *gestures = device == 0 ? trackpad : magic;
            for (NSString *gesture in gestures) {
                @autoreleasepool {
                    GesturePreviewView *view = [[GesturePreviewView alloc] initWithDevice:device];
                    view.handed = (device == 0) ? 1 : 0;
                    [view create:gesture forDevice:device];
                    checked++;
                    if (![view hasGesture]) { printf("NO_ANIMATION device=%d gesture=%s\n", device, gesture.UTF8String); failures++; }
                    else {
                        [view startTimer];
                        [[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.45]];
                        long pixels = nonTransparentPixels(view);
                        for (int sample = 0; pixels == 0 && sample < 520; sample++) { pixels = nonTransparentPixels(view); }
                        if (pixels == 0) { printf("BLANK_FRAME device=%d gesture=%s\n", device, gesture.UTF8String); failures++; }
                        [view stopTimer];
                    }
                    [view release];
                }
            }
        }
        for (NSString *gesture in drawing) {
            @autoreleasepool {
                GesturePreviewView *view = [[GesturePreviewView alloc] initWithDevice:0];
                [view create:gesture forDevice:0];
                checked++;
                if (![view hasGesture]) { printf("NO_ANIMATION drawing gesture=%s\n", gesture.UTF8String); failures++; }
                else {
                    [view startTimer];
                    [[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.35]];
                    long pixels = nonTransparentPixels(view);
                    if (pixels == 0) { printf("BLANK_FRAME drawing gesture=%s\n", gesture.UTF8String); failures++; }
                    [view stopTimer];
                }
                [view release];
            }
        }
        printf("CHECKED=%d FAILURES=%d\n", checked, failures);
        return failures ? 1 : 0;
    }
}
