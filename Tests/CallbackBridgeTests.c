/* Run the real bridge with controlled producer threads and fake application
   callbacks. SDL_MAIN_NOIMPL prevents a second main() in this test build. */
#define SDL_MAIN_USE_CALLBACKS 1
#include <SDL3/SDL_main.h>
#undef main
#include "psg_app.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define CHECK(expr) do { if (!(expr)) { \
    fprintf(stderr, "Line %d failed: %s\n", __LINE__, #expr); exit(1); } } while (0)

static int received, frames, closed;
static SDL_ThreadID main_thread;
static bool in_frame;
static int application;

SDL_AppResult PSG_Init(void **state, int argc, char **argv)
{
    (void)argv;
    *state = &application;
    return argc ? SDL_APP_CONTINUE : SDL_APP_FAILURE;
}

SDL_AppResult PSG_Event(void *state, const SDL_Event *event)
{
    CHECK(SDL_GetCurrentThreadID() == main_thread && state == &application && !in_frame);
    switch (received++) {
    case 0:
        CHECK(event->type == SDL_EVENT_TEXT_INPUT && !strcmp(event->text.text, "input"));
        break;
    case 1:
        CHECK(event->type == SDL_EVENT_TEXT_EDITING && !strcmp(event->edit.text, "draft"));
        CHECK(event->edit.start == 2);
        break;
    case 2:
        CHECK(event->type == SDL_EVENT_DROP_FILE && !strcmp(event->drop.data, "lake.png"));
        CHECK(!strcmp(event->drop.source, "Files"));
        break;
    case 3:
        CHECK(event->type == SDL_EVENT_TEXT_EDITING_CANDIDATES && event->edit_candidates.num_candidates == 2);
        CHECK(!strcmp(event->edit_candidates.candidates[0], "one") && !strcmp(event->edit_candidates.candidates[1], "two"));
        break;
    case 4:
        CHECK(event->type == SDL_EVENT_CLIPBOARD_UPDATE && event->clipboard.num_mime_types == 2);
        CHECK(!strcmp(event->clipboard.mime_types[1], "two"));
        break;
    case 5: CHECK(event->type == SDL_EVENT_LOW_MEMORY); break;
    case 6: CHECK(event->type == SDL_EVENT_WILL_ENTER_BACKGROUND); break;
    case 7: CHECK(event->type == SDL_EVENT_TERMINATING); break;
    default: CHECK(0);
    }
    return SDL_APP_CONTINUE;
}

SDL_AppResult PSG_Frame(void *state)
{
    CHECK(received == 6 && frames++ == 0);
    in_frame = true;
    SDL_Event e = { .type = SDL_EVENT_WILL_ENTER_BACKGROUND };
    CHECK(SDL_AppEvent(state, &e) == SDL_APP_CONTINUE);
    CHECK(received == 6);
    in_frame = false;
    return SDL_APP_CONTINUE;
}

void PSG_Quit(void *state, SDL_AppResult result)
{
    CHECK(state == &application && SDL_GetCurrentThreadID() == main_thread);
    CHECK(result == (closed == 0 ? SDL_APP_FAILURE : SDL_APP_SUCCESS));
    ++closed;
    SDL_Event e = { .type = SDL_EVENT_QUIT };
    CHECK(SDL_AppEvent(state, &e) == SDL_APP_SUCCESS);
}

static int SDLCALL send_events(void *state)
{
    char buffer[32] = "input";
    char other[32] = "Files";
    const char *names[] = {buffer, other, NULL};
    SDL_Event e = { .type = SDL_EVENT_TEXT_INPUT };
    e.text.text = buffer;
    CHECK(SDL_AppEvent(state, &e) == SDL_APP_CONTINUE);
    strcpy(buffer, "draft");
    e = (SDL_Event){ .type = SDL_EVENT_TEXT_EDITING };
    e.edit.text = buffer;
    e.edit.start = 2;
    CHECK(SDL_AppEvent(state, &e) == SDL_APP_CONTINUE);
    strcpy(buffer, "lake.png");
    e = (SDL_Event){ .type = SDL_EVENT_DROP_FILE };
    e.drop.data = buffer;
    e.drop.source = other;
    CHECK(SDL_AppEvent(state, &e) == SDL_APP_CONTINUE);
    strcpy(buffer, "one");
    strcpy(other, "two");
    e = (SDL_Event){ .type = SDL_EVENT_TEXT_EDITING_CANDIDATES };
    e.edit_candidates.num_candidates = 2;
    e.edit_candidates.candidates = names;
    CHECK(SDL_AppEvent(state, &e) == SDL_APP_CONTINUE);
    e = (SDL_Event){ .type = SDL_EVENT_CLIPBOARD_UPDATE };
    e.clipboard.num_mime_types = 2;
    e.clipboard.mime_types = names;
    CHECK(SDL_AppEvent(state, &e) == SDL_APP_CONTINUE);
    memset(buffer, 0, sizeof(buffer));
    memset(other, 0, sizeof(other));
    names[0] = names[1] = NULL;
    return 0;
}

static int SDLCALL terminate_app(void *state)
{
    SDL_Event e = { .type = SDL_EVENT_TERMINATING };
    CHECK(SDL_AppEvent(state, &e) == SDL_APP_CONTINUE);
    return 0;
}

static void worker(SDL_ThreadFunction fn, void *state)
{
    SDL_Thread *thread = SDL_CreateThread(fn, "test producer", state);
    CHECK(thread);
    int status;
    SDL_WaitThread(thread, &status);
    CHECK(status == 0);
}

int main(void)
{
    void *state = NULL;
    CHECK(SDL_Init(SDL_INIT_EVENTS));
    main_thread = SDL_GetCurrentThreadID();
    CHECK(SDL_AppInit(&state, 0, NULL) == SDL_APP_FAILURE);
    SDL_AppQuit(state, SDL_APP_FAILURE);
    CHECK(closed == 1 && !received);
    CHECK(SDL_AppInit(&state, 1, NULL) == SDL_APP_CONTINUE);
    worker(send_events, state);
    CHECK(!received);
    SDL_Event e = { .type = SDL_EVENT_LOW_MEMORY };
    CHECK(SDL_AppEvent(state, &e) == SDL_APP_CONTINUE && received == 6);
    CHECK(SDL_AppIterate(state) == SDL_APP_CONTINUE && received == 7);
    worker(terminate_app, state);
    SDL_AppQuit(state, SDL_APP_SUCCESS);
    CHECK(SDL_AppEvent(state, &e) == SDL_APP_SUCCESS);
    CHECK(received == 8 && closed == 2 && frames == 1);
    SDL_Quit();
    puts("PASS: transient payloads, ordering, thread ownership, reentry, partial init and late callbacks");
    return 0;
}
