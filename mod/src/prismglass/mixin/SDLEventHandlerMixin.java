// SPDX-License-Identifier: GPL-3.0-only
// Prism Glass Mac Fixes - Copyright (C) 2026 Lucas Ferrarese
package prismglass.mixin;

import com.mojang.blaze3d.platform.SDLEventHandler;
import org.lwjgl.sdl.SDL_MouseWheelEvent;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;
import prismglass.Fixes;

/** Remembers whether macOS turned the wheel around ("natural scrolling"). */
@Mixin(SDLEventHandler.class)
abstract class SDLEventHandlerMixin {
    @Inject(method = "lambda$handleMouseWheelEvent$0", at = @At("HEAD"))
    private void prismglass$direction(long window, SDL_MouseWheelEvent event, CallbackInfo info) {
        Fixes.wheelFlipped = event.direction() == 1;
    }
}
