/* Delphi's locale initialization needs a JavaVM and Context. ELF constructors
   run too early, while the Java UI thread is still loading libmain. Invoke
   Delphi's hooks from the SDL main thread, after SDLActivity has set up JNI.
   Both functions below run on that thread, within the same nativeRunMain. */
#include <jni.h>
#include <SDL3/SDL.h>

typedef void (*DelphiHook)(void);
extern const DelphiHook psg_delphi_init, psg_delphi_exit;
static jobject context;
static JNIEnv *env;

bool psg_android_start(void **machine, void **owner)
{
    if (context) {
        return SDL_SetError("Delphi is already running");
    }
    env = SDL_GetAndroidJNIEnv();
    if (!env) {
        return false;
    }
    JavaVM *vm = NULL;
    if ((*env)->GetJavaVM(env, &vm) != JNI_OK) {
        return SDL_SetError("Cannot obtain the Android VM");
    }
    jobject activity = SDL_GetAndroidActivity();
    if (!activity) {
        return false;
    }
    context = (*env)->NewGlobalRef(env, activity);
    (*env)->DeleteLocalRef(env, activity);
    if (!context) {
        return SDL_SetError("Cannot retain the SDL activity");
    }

    *machine = vm;
    *owner = context;
    psg_delphi_init();
    return true;
}

void psg_android_stop(void)
{
    if (context) {
        psg_delphi_exit();
        (*env)->DeleteGlobalRef(env, context);
        context = NULL;
        env = NULL;
    }
}
