// SPDX-License-Identifier: GPL-3.0-only
// Prism Glass Mac Fixes - Copyright (C) 2026 Lucas Ferrarese
package prismglass;

import com.mojang.blaze3d.platform.InputConstants;
import com.mojang.blaze3d.platform.Window;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.GuiGraphicsExtractor;
import net.minecraft.client.input.KeyEvent;

public final class Fixes {
    /** F24 exists on no Mac keyboard, so Fn takes its place in the game's list of keys. */
    public static final int FUNCTION_KEY = InputConstants.KEY_F24;
    private static final int KEYCODE_FROM_SCANCODE = 1 << 30;

    private static final Mac MAC = Mac.open();
    private static final float TEST_INSET = Float.parseFloat(System.getProperty("prismglass.inset", "0"));

    public static boolean wheelFlipped;
    private static boolean functionKey;
    private static float inset;
    private static long nextLook;

    private Fixes() {}

    public static boolean functionKeyDown() {
        return functionKey;
    }

    /** Runs once per frame on the main thread, which AppKit requires. */
    public static void frame(Minecraft minecraft) {
        if (MAC == null) {
            inset = TEST_INSET;
            return;
        }
        Window window = minecraft.getWindow();
        boolean down = window.isFocused() && MAC.functionKeyDown();
        if (down != functionKey) {
            functionKey = down;
            minecraft.keyboardHandler.keyPress(window.handle(), down ? InputConstants.PRESS : InputConstants.RELEASE,
                    new KeyEvent(FUNCTION_KEY, KEYCODE_FROM_SCANCODE | FUNCTION_KEY, 0, false));
        }
        long now = System.nanoTime();
        if (now >= nextLook) {
            nextLook = now + 500_000_000L;
            double[] notch = MAC.notch();
            // The notch only hides anything when the picture reaches the very top of the screen.
            boolean covered = notch[0] > 0 && window.getHeight() >= notch[1] - 1;
            inset = covered ? (float) Math.ceil(notch[0] * window.getGuiScaledHeight() / notch[1]) : 0;
        }
    }

    public static void push(GuiGraphicsExtractor graphics) {
        graphics.pose().pushMatrix();
        graphics.pose().translate(0, inset);
    }

    public static void pop(GuiGraphicsExtractor graphics) {
        graphics.pose().popMatrix();
    }
}
