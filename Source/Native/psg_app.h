#ifndef PSG_APP_H
#define PSG_APP_H
#include <SDL3/SDL.h>

/* C ABI exported by the application library. All four calls are made on
   the SDL main thread. The event and argv storage are valid for the call. */
extern SDL_AppResult PSG_Init(void **state, int argc, char **argv);
extern SDL_AppResult PSG_Event(void *state, const SDL_Event *event);
extern SDL_AppResult PSG_Frame(void *state);
extern void PSG_Quit(void *state, SDL_AppResult result);
#endif
