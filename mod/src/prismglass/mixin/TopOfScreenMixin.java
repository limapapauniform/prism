// SPDX-License-Identifier: GPL-3.0-only
// Prism Glass Mac Fixes - Copyright (C) 2026 Lucas Ferrarese
package prismglass.mixin;

import net.minecraft.client.gui.GuiGraphicsExtractor;
import net.minecraft.client.gui.components.BossHealthOverlay;
import net.minecraft.client.gui.components.PlayerTabOverlay;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;
import prismglass.Fixes;

/** Boss names and the player list start below the notch. */
@Mixin({ BossHealthOverlay.class, PlayerTabOverlay.class })
abstract class TopOfScreenMixin {
    @Inject(method = "extractRenderState", at = @At("HEAD"))
    private void prismglass$down(GuiGraphicsExtractor graphics, CallbackInfo info) {
        Fixes.push(graphics);
    }

    @Inject(method = "extractRenderState", at = @At("RETURN"))
    private void prismglass$up(GuiGraphicsExtractor graphics, CallbackInfo info) {
        Fixes.pop(graphics);
    }
}
