// SPDX-License-Identifier: GPL-3.0-only
/*
 *  Prism Glass - unofficial macOS build based on Prism Launcher
 *  Copyright (C) 2026 Lucas Ferrarese
 *
 *  This program is free software: you can redistribute it and/or modify
 *  it under the terms of the GNU General Public License as published by
 *  the Free Software Foundation, version 3.
 */
#pragma once

#include <QByteArray>
#include <QHash>
#include <QImage>
#include <QString>
#include <functional>

/// Instance icons made from the textures of a Minecraft that is already installed.
/// Nothing from the game ships with the launcher: the reader hands over files of the user's own copy.
namespace OriginalIcons {

/// Returns the bytes of a texture below assets/minecraft/textures/, without ".png", or nothing.
using Reader = std::function<QByteArray(const QString&)>;

/// Texture files that are needed, so that the archive is read only once.
QStringList textures();

/// Icon key -> picture, for every icon whose textures were found.
QHash<QString, QImage> render(const Reader& read);

}  // namespace OriginalIcons
