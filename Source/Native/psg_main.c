/* Compile this file exactly once in the native executable (Android: libmain).
   SDL_MAIN_USE_CALLBACKS supplies the platform entry point and the lifecycle
   event watch. SDL calls SDL_Quit after SDL_AppQuit returns. */
#define SDL_MAIN_USE_CALLBACKS 1
#include <SDL3/SDL_main.h>
#include "psg_app.h"

#include <stdlib.h>
#include <string.h>

/* SDL can invoke AppEvent from a producer thread, even during AppQuit.
   Never call Pascal on a producer. Only the short list operations use the
   lock. No allocator, event pump or user code runs while it is held. */
typedef struct Pending {
    struct Pending *next;
    SDL_Event event;
    size_t size;
    const char *strings[];
} Pending;

#define MAX_QUEUE_BYTES (8u * 1024u * 1024u)
static SDL_SpinLock lock;
static Pending *first, *last;
static size_t queued;
static void *application;
static SDL_ThreadID owner;
static bool accepting;
static bool dispatching; /* Only accessed on the owner thread. */

static Pending *copy_event(const SDL_Event *event)
{
    const char *inline_strings[2] = {NULL, NULL};
    const char *const *src = inline_strings;
    int count = 0;
    switch (event->type) {
    case SDL_EVENT_TEXT_INPUT:
        inline_strings[0] = event->text.text;
        count = 1;
        break;
    case SDL_EVENT_TEXT_EDITING:
        inline_strings[0] = event->edit.text;
        count = 1;
        break;
    case SDL_EVENT_TEXT_EDITING_CANDIDATES:
        src = event->edit_candidates.candidates;
        count = event->edit_candidates.num_candidates;
        break;
    case SDL_EVENT_CLIPBOARD_UPDATE:
        src = event->clipboard.mime_types;
        count = event->clipboard.num_mime_types;
        break;
    case SDL_EVENT_DROP_BEGIN:
    case SDL_EVENT_DROP_POSITION:
    case SDL_EVENT_DROP_FILE:
    case SDL_EVENT_DROP_TEXT:
    case SDL_EVENT_DROP_COMPLETE:
        inline_strings[0] = event->drop.source;
        inline_strings[1] = event->drop.data;
        count = 2;
        break;
    default:
        /* An opaque pointer has no copy or lifetime contract. */
        if (event->type >= SDL_EVENT_USER && (event->user.data1 || event->user.data2)) {
            return NULL;
        }
    }

    if (count < 0 || count > 4096 || (count && !src)) {
        return NULL;
    }
    size_t size = sizeof(Pending) + (count + 1) * sizeof(const char *);
    for (int i = 0; i < count; ++i) {
        if (src[i]) {
            const size_t len = strlen(src[i]);
            if (len >= MAX_QUEUE_BYTES - size) {
                return NULL;
            }
            size += len + 1;
        }
    }
    Pending *node = calloc(1, size);
    if (!node) {
        return NULL;
    }
    node->event = *event;
    node->size = size;
    char *dest = (char *)(node->strings + count + 1);
    for (int i = 0; i < count; ++i) {
        if (src[i]) {
            const size_t len = strlen(src[i]) + 1;
            node->strings[i] = memcpy(dest, src[i], len);
            dest += len;
        }
    }
    switch (event->type) {
    case SDL_EVENT_TEXT_INPUT: node->event.text.text = node->strings[0]; break;
    case SDL_EVENT_TEXT_EDITING: node->event.edit.text = node->strings[0]; break;
    case SDL_EVENT_TEXT_EDITING_CANDIDATES:
        node->event.edit_candidates.candidates = count ? node->strings : NULL;
        break;
    case SDL_EVENT_CLIPBOARD_UPDATE:
        node->event.clipboard.mime_types = count ? node->strings : NULL;
        break;
    default:
        if (count == 2) {
            node->event.drop.source = node->strings[0];
            node->event.drop.data = node->strings[1];
        }
    }
    return node;
}

static SDL_AppResult drain(void *state, SDL_AppResult result)
{
    /* Detach a batch so that a busy producer cannot starve the next frame. */
    SDL_LockSpinlock(&lock);
    Pending *node = first;
    first = last = NULL;
    queued = 0;
    SDL_UnlockSpinlock(&lock);

    dispatching = true;
    while (node) {
        Pending *next = node->next;
        if (result == SDL_APP_CONTINUE) {
            result = PSG_Event(state, &node->event);
        }
        free(node);
        node = next;
    }
    dispatching = false;
    return result;
}

SDL_AppResult SDLCALL SDL_AppInit(void **state, int argc, char **argv)
{
    *state = NULL;
    SDL_AppResult result = PSG_Init(state, argc, argv);
    const SDL_ThreadID thread = SDL_GetCurrentThreadID();
    SDL_LockSpinlock(&lock);
    owner = thread;
    application = *state;
    accepting = result == SDL_APP_CONTINUE;
    SDL_UnlockSpinlock(&lock);
    return result;
}

SDL_AppResult SDLCALL SDL_AppEvent(void *state, SDL_Event *event)
{
    const SDL_ThreadID thread = SDL_GetCurrentThreadID();
    SDL_LockSpinlock(&lock);
    if (!accepting || state != application) {
        SDL_UnlockSpinlock(&lock);
        return SDL_APP_SUCCESS;
    }
    const bool ready = thread == owner && !dispatching;
    const bool direct = ready && !first;
    SDL_UnlockSpinlock(&lock);

    if (direct) {
        dispatching = true;
        SDL_AppResult result = PSG_Event(state, event);
        dispatching = false;
        return result;
    }

    Pending *node = copy_event(event);
    SDL_LockSpinlock(&lock);
    if (!accepting || state != application) {
        SDL_UnlockSpinlock(&lock);
        free(node);
        return SDL_APP_SUCCESS;
    }
    if (!node || node->size > MAX_QUEUE_BYTES - queued) {
        SDL_UnlockSpinlock(&lock);
        free(node);
        SDL_SetError("Cannot retain deferred SDL event (type %u)", (unsigned)event->type);
        return SDL_APP_FAILURE;
    }
    if (last) {
        last->next = node;
    } else {
        first = node;
    }
    last = node;
    queued += node->size;
    SDL_UnlockSpinlock(&lock);
    return ready ? drain(state, SDL_APP_CONTINUE) : SDL_APP_CONTINUE;
}

SDL_AppResult SDLCALL SDL_AppIterate(void *state)
{
    SDL_AppResult result = drain(state, SDL_APP_CONTINUE);
    if (result != SDL_APP_CONTINUE) {
        return result;
    }
    dispatching = true;
    result = PSG_Frame(state);
    dispatching = false;
    return drain(state, result);
}

void SDLCALL SDL_AppQuit(void *state, SDL_AppResult result)
{
    SDL_LockSpinlock(&lock);
    accepting = false;
    application = NULL;
    SDL_UnlockSpinlock(&lock);
    /* A worker can report termination without another frame. Deliver its
       final lifecycle event before destroying the UI, unless startup failed. */
    drain(state, result == SDL_APP_FAILURE ? result : SDL_APP_CONTINUE);
    PSG_Quit(state, result);
}
