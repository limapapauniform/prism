// SPDX-License-Identifier: GPL-3.0-only
// Prism Glass Mac Fixes - Copyright (C) 2026 Lucas Ferrarese
package prismglass.mixin;

import com.mojang.blaze3d.platform.InputConstants;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;
import prismglass.Fixes;

/** The game also asks the keyboard directly, for example right after a menu closes. */
@Mixin(InputConstants.class)
abstract class InputConstantsMixin {
    @Inject(method = "isKeyDown", at = @At("HEAD"), cancellable = true)
    private static void prismglass$functionKey(int key, CallbackInfoReturnable<Boolean> info) {
        if (key == Fixes.FUNCTION_KEY && Fixes.functionKeyDown()) {
            info.setReturnValue(true);
        }
    }
}
