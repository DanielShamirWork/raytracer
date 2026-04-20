#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <X11/Xlib.h>
#include <X11/Xutil.h>

// Assuming the raytracer accepts these arguments now
extern void render(uint8_t* buffer, uint64_t width, uint64_t height);

#define WIDTH 1920
#define HEIGHT 1080
#define WIN_WIDTH 1920
#define WIN_HEIGHT 1080

int main() {
    int win_width = WIDTH;
    int win_height = HEIGHT;
    int current_win_width = WIN_WIDTH;
    int current_win_height = WIN_HEIGHT;
    
    size_t rgb_buffer_size = WIDTH * HEIGHT * 3;
    uint8_t* rgb_buffer = (uint8_t*)malloc(rgb_buffer_size);
    uint32_t* x_buffer = (uint32_t*)malloc(current_win_width * current_win_height * 4);

    if (!rgb_buffer || !x_buffer) {
        fprintf(stderr, "Failed to allocate memory\n");
        return 1;
    }

    Display* display = XOpenDisplay(NULL);
    if (!display) {
        fprintf(stderr, "Cannot open display\n");
        return 1;
    }

    int screen = DefaultScreen(display);
    Window window = XCreateSimpleWindow(display, RootWindow(display, screen),
                                      10, 10, current_win_width, current_win_height, 1,
                                      BlackPixel(display, screen),
                                      WhitePixel(display, screen));

    XSelectInput(display, window, ExposureMask | KeyPressMask | StructureNotifyMask);
    XMapWindow(display, window);

    Visual* visual = DefaultVisual(display, screen);
    XImage* image = XCreateImage(display, visual, DefaultDepth(display, screen),
                                 ZPixmap, 0, (char*)x_buffer, current_win_width, current_win_height, 32, 0);

    GC gc = DefaultGC(display, screen);
    XEvent event;

    printf("Rendering... Press any key in the window to exit.\n");

    while (1) {
        while (XPending(display) > 0) {
            XNextEvent(display, &event);
            if (event.type == KeyPress) {
                goto cleanup;
            } else if (event.type == ConfigureNotify) {
                win_width = event.xconfigure.width;
                win_height = event.xconfigure.height;
            }
        }

        // if the window size changed, recreate the XImage buffer
        if (win_width != current_win_width || win_height != current_win_height) {
            XDestroyImage(image); // This frees x_buffer internally automatically
            current_win_width = win_width;
            current_win_height = win_height;
            x_buffer = (uint32_t*)malloc(current_win_width * current_win_height * 4);
            image = XCreateImage(display, visual, DefaultDepth(display, screen),
                                 ZPixmap, 0, (char*)x_buffer, current_win_width, current_win_height, 32, 0);
        }

        render(rgb_buffer, WIDTH, HEIGHT);

        // nearest-neighbor scaling mapping logical frame to physical frame
        for (int y = 0; y < current_win_height; y++) {
            int src_y = y * HEIGHT / current_win_height;
            if (src_y >= HEIGHT) src_y = HEIGHT - 1;
            
            for (int x = 0; x < current_win_width; x++) {
                int src_x = x * WIDTH / current_win_width;
                if (src_x >= WIDTH) src_x = WIDTH - 1;
                
                int src_i = src_y * WIDTH + src_x;
                uint8_t r = rgb_buffer[src_i * 3];
                uint8_t g = rgb_buffer[src_i * 3 + 1];
                uint8_t b = rgb_buffer[src_i * 3 + 2];
                x_buffer[y * current_win_width + x] = (r << 16) | (g << 8) | b;
            }
        }

        XPutImage(display, window, gc, image, 0, 0, 0, 0, current_win_width, current_win_height);
        XSync(display, False);
    }

cleanup:
    // x_buffer is freed when the image is destroyed
    XDestroyImage(image);
    free(rgb_buffer);
    XCloseDisplay(display);
    
    return 0;
}
