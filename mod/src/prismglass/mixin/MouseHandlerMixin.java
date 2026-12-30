// SPDX-License-Identifier: GPL-3.0-only
// Prism Glass Mac Fixes - Copyright (C) 2026 Lucas Ferrarese
package prismglass.mixin;

import net.minecraft.client.Minecraft;
import net.minecraft.client.MouseHandler;
import org.spongepowered.asm.mixin.Final;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Shadow;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.ModifyVariable;
import prismglass.Fixes;

/** While playing, the wheel moves the hotbar the way it does on any other system. Menus keep the Mac's direction. */
@Mixin(MouseHandler.class)
abstract class MouseHandlerMixin {
    @Shadow
    @Final
    private Minecraft minecraft;

    @ModifyVariable(method = "onScroll", at = @At("HEAD"), ordinal = 1, argsOnly = true)
    private double prismglass$undoNaturalScrolling(double y) {
        return Fixes.wheelFlipped && minecraft.gui.screen() == null ? -y : y;
    }
}
