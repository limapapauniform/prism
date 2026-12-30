// SPDX-License-Identifier: GPL-3.0-only
// Prism Glass Mac Fixes - Copyright (C) 2026 Lucas Ferrarese
package prismglass;

import java.lang.foreign.Arena;
import java.lang.foreign.FunctionDescriptor;
import java.lang.foreign.Linker;
import java.lang.foreign.MemoryLayout;
import java.lang.foreign.MemorySegment;
import java.lang.foreign.SegmentAllocator;
import java.lang.foreign.SymbolLookup;
import java.lang.foreign.ValueLayout;
import java.lang.invoke.MethodHandle;

/** The two questions this mod asks macOS. Nothing on the system is changed. */
public final class Mac {
    /** Virtual key code of Fn/Globe. */
    private static final short KEY_FUNCTION = 63;
    private static final int HID_SYSTEM_STATE = 1;

    private static final MemoryLayout FOUR_DOUBLES = MemoryLayout.structLayout(ValueLayout.JAVA_DOUBLE.withName("a"),
            ValueLayout.JAVA_DOUBLE.withName("b"), ValueLayout.JAVA_DOUBLE.withName("c"), ValueLayout.JAVA_DOUBLE.withName("d"));

    private final MethodHandle keyState;
    private final MethodHandle sendPointer;
    private final MethodHandle sendInsets;
    private final MemorySegment screenClass;
    private final MemorySegment mainScreen;
    private final MemorySegment safeAreaInsets;
    private final MemorySegment frame;

    private Mac() throws Throwable {
        Linker linker = Linker.nativeLinker();
        Arena arena = Arena.global();
        SymbolLookup graphics = SymbolLookup.libraryLookup("/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics", arena);
        SymbolLookup.libraryLookup("/System/Library/Frameworks/AppKit.framework/AppKit", arena);
        SymbolLookup objc = SymbolLookup.libraryLookup("/usr/lib/libobjc.A.dylib", arena);

        keyState = linker.downcallHandle(graphics.find("CGEventSourceKeyState").orElseThrow(),
                FunctionDescriptor.of(ValueLayout.JAVA_BOOLEAN, ValueLayout.JAVA_INT, ValueLayout.JAVA_SHORT));
        FunctionDescriptor byName = FunctionDescriptor.of(ValueLayout.ADDRESS, ValueLayout.ADDRESS);
        MethodHandle getClass = linker.downcallHandle(objc.find("objc_getClass").orElseThrow(), byName);
        MethodHandle selector = linker.downcallHandle(objc.find("sel_registerName").orElseThrow(), byName);
        MemorySegment send = objc.find("objc_msgSend").orElseThrow();
        sendPointer = linker.downcallHandle(send, FunctionDescriptor.of(ValueLayout.ADDRESS, ValueLayout.ADDRESS, ValueLayout.ADDRESS));
        sendInsets = linker.downcallHandle(send, FunctionDescriptor.of(FOUR_DOUBLES, ValueLayout.ADDRESS, ValueLayout.ADDRESS));

        screenClass = (MemorySegment) getClass.invokeExact(arena.allocateFrom("NSScreen"));
        mainScreen = (MemorySegment) selector.invokeExact(arena.allocateFrom("mainScreen"));
        safeAreaInsets = (MemorySegment) selector.invokeExact(arena.allocateFrom("safeAreaInsets"));
        frame = (MemorySegment) selector.invokeExact(arena.allocateFrom("frame"));
    }

    /** Null everywhere but on Apple silicon Macs. */
    public static Mac open() {
        if (!System.getProperty("os.name", "").startsWith("Mac") || !System.getProperty("os.arch", "").equals("aarch64")) {
            return null;
        }
        try {
            return new Mac();
        } catch (Throwable problem) {
            System.err.println("[Prism Glass] macOS calls unavailable: " + problem);
            return null;
        }
    }

    public boolean functionKeyDown() {
        try {
            return (boolean) keyState.invokeExact(HID_SYSTEM_STATE, KEY_FUNCTION);
        } catch (Throwable problem) {
            return false;
        }
    }

    /** Height of the notch and height of the whole screen the window is on, in points. */
    public double[] notch() {
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment screen = (MemorySegment) sendPointer.invokeExact(screenClass, mainScreen);
            if (screen.address() == 0) {
                return new double[] { 0, 0 };
            }
            MemorySegment insets = (MemorySegment) sendInsets.invokeExact((SegmentAllocator) arena, screen, safeAreaInsets);
            MemorySegment bounds = (MemorySegment) sendInsets.invokeExact((SegmentAllocator) arena, screen, frame);
            return new double[] { insets.getAtIndex(ValueLayout.JAVA_DOUBLE, 0), bounds.getAtIndex(ValueLayout.JAVA_DOUBLE, 3) };
        } catch (Throwable problem) {
            return new double[] { 0, 0 };
        }
    }

    /** Self test: prints what macOS answers. */
    public static void main(String[] args) {
        Mac mac = open();
        System.out.println(mac == null ? "sem macOS" : "notch " + java.util.Arrays.toString(mac.notch()) + " fn " + mac.functionKeyDown());
    }
}
