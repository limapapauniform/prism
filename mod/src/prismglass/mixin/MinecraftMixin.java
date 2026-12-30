// SPDX-License-Identifier: GPL-3.0-only
// Prism Glass Mac Fixes - Copyright (C) 2026 Lucas Ferrarese
package prismglass.mixin;

import net.minecraft.client.Minecraft;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;
import prismglass.Fixes;

@Mixin(Minecraft.class)
abstract class MinecraftMixin {
    @Inject(method = "runTick", at = @At("HEAD"))
    private void prismglass$frame(boolean advance, CallbackInfo info) {
        Fixes.frame((Minecraft) (Object) this);
    }
}
