package org.passdl3.fieldnotes;

import android.content.Context;
import android.content.res.Configuration;
import android.graphics.Insets;
import android.os.Build;
import android.view.KeyEvent;
import android.view.View;
import android.view.WindowInsets;
import android.view.WindowManager;
import android.view.inputmethod.InputMethodManager;
import org.libsdl.app.SDLActivity;
import org.libsdl.app.SDLSurface;

public final class FieldNotesActivity extends SDLActivity {
    private int orientation;

    @Override
    protected String[] getLibraries() {
        // libmain has a DT_NEEDED entry for the selected Pascal library.
        return new String[] { "SDL3", "SDL3_ttf", "main" };
    }

    @Override
    protected SDLSurface createSDLSurface(Context context) {
        orientation = getResources().getConfiguration().orientation;
        if (Build.VERSION.SDK_INT < 30) {
            getWindow().setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE);
            return super.createSDLSurface(context);
        }
        // Keep one coordinate system when the keyboard appears. SDL supplies
        // the converted rectangle to both layout and input on the next frame.
        getWindow().setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_ADJUST_NOTHING);
        return new SDLSurface(context) {
            @Override
            public WindowInsets onApplyWindowInsets(View view, WindowInsets insets) {
                // The list scrolls vertically. Android can keep its horizontal
                // Back gestures without reserving two blank side gutters.
                int types = WindowInsets.Type.systemBars()
                        | WindowInsets.Type.mandatorySystemGestures() | WindowInsets.Type.tappableElement()
                        | WindowInsets.Type.displayCutout() | WindowInsets.Type.ime();
                Insets area = insets.getInsets(types);
                onNativeInsetsChanged(area.left, area.right, area.top, area.bottom);
                return insets;
            }
        };
    }

    @Override
    public void onConfigurationChanged(Configuration config) {
        super.onConfigurationChanged(config);
        if (orientation != config.orientation && mTextEdit != null && mTextEdit.hasFocus()) {
            // SDL commits text as it arrives. A keyboard reusing the old
            // composing region after rotation can delete committed letters.
            InputMethodManager ime = getSystemService(InputMethodManager.class);
            if (ime != null) {
                ime.restartInput(mTextEdit);
            }
        }
        orientation = config.orientation;
    }

    @Override
    public void onBackPressed() {
        // Hardware keys already consumed by SDLSurface never enter here.
        // Forward gesture navigation to the very same Pascal action.
        onNativeKeyDown(KeyEvent.KEYCODE_BACK);
        onNativeKeyUp(KeyEvent.KEYCODE_BACK);
    }
}
