// SPDX-License-Identifier: GPL-3.0-only
/*
 *  Prism Glass - unofficial macOS build based on Prism Launcher
 *  Copyright (C) 2026 Lucas Ferrarese
 *
 *  This program is free software: you can redistribute it and/or modify
 *  it under the terms of the GNU General Public License as published by
 *  the Free Software Foundation, version 3.
 */
#include "OriginalIcons.h"

#include <QColor>
#include <QMap>
#include <QPainter>
#include <QStringList>
#include <QTransform>
#include <QVector3D>
#include <cmath>

namespace {

constexpr int Side = 256;

/// kind:arguments
///   item   texture[+layer tinted]      flat 16x16 picture
///   block  top,left,right              cube seen as in the inventory
///   face   texture,x,y,w,h[;same@dx,dy] parts of a creature's texture, in pixels
const QMap<QString, QString>& recipes()
{
    static const QMap<QString, QString> table{
        { "adventure", "item:item/filled_map" },
        { "arcade", "item:item/firework_rocket" },
        { "axe", "item:item/diamond_axe" },
        { "bedwars", "bed:block/red_bed" },
        { "bee", "face:entity/bee/bee,10,10,7,7@0,0" },
        { "book", "item:item/enchanted_book" },
        { "brick", "block:block/bricks,block/bricks,block/bricks" },
        { "buildbattle", "block:block/crafting_table_top,block/crafting_table_front,block/crafting_table_side" },
        { "cake", "item:item/cake" },
        { "castle", "block:block/stone_bricks,block/stone_bricks,block/stone_bricks" },
        { "cat", "face:entity/cat/cat_red,5,5,5,4@0,1;entity/cat/cat_red,2,26,3,2@1,3;entity/cat/cat_red,2,12,1,1@1,0;entity/cat/cat_red,8,12,1,1@3,0" },
        { "chest", "chest:entity/chest/normal" },
        { "chicken", "face:entity/chicken/chicken_temperate,3,3,4,6@0,0;entity/chicken/chicken_temperate,16,2,4,2@0,2;entity/chicken/chicken_temperate,16,6,2,2@1,4" },
        { "christmas", "chest:entity/chest/christmas" },
        { "compass", "item:item/compass_16" },
        { "controller", "chest:entity/chest/ender" },
        { "creative", "item:item/painting" },
        { "creeper", "face:entity/creeper/creeper,8,8,8,8@0,0" },
        { "desert", "block:block/sand,block/sand,block/sand" },
        { "diamond", "block:block/diamond_block,block/diamond_block,block/diamond_block" },
        { "dirt", "block:block/dirt,block/dirt,block/dirt" },
        { "dog", "face:entity/wolf/wolf,4,4,6,6@0,2;entity/wolf/wolf,4,14,3,3@1,5;entity/wolf/wolf,17,15,2,2@0,0;entity/wolf/wolf,17,15,2,2@4,0" },
        { "duels", "item:item/diamond_sword" },
        { "emerald", "item:item/emerald" },
        { "enderman", "face:entity/enderman/enderman,8,8,8,8@0,0;entity/enderman/enderman_eyes,8,8,8,8@0,0" },
        { "enderpearl", "item:item/ender_pearl" },
        { "farm", "item:item/wheat" },
        { "fire", "item:block/fire_0" },
        { "fish", "item:item/tropical_fish" },
        { "fox", "face:entity/fox/fox,7,11,8,6@0,2;entity/fox/fox,9,21,4,2@2,6;entity/fox/fox,9,2,2,2@0,0;entity/fox/fox,16,2,2,2@6,0" },
        { "gear", "block:block/blast_furnace_top,block/blast_furnace_front_on,block/blast_furnace_side" },
        { "ghost", "face:entity/ghast/ghast,32,32,32,32@0,0" },
        { "gold", "block:block/gold_block,block/gold_block,block/gold_block" },
        { "grass", "grass:block/grass_block_top,block/grass_block_side,block/grass_block_side_overlay" },
        { "halloween", "block:block/pumpkin_top,block/jack_o_lantern,block/pumpkin_side" },
        { "hardcore", "face:entity/skeleton/wither_skeleton,8,8,8,8@0,0" },
        { "heart", "item:gui/sprites/hud/heart/container+gui/sprites/hud/heart/full" },
        { "herobrine", "herobrine:entity/player/wide/steve" },
        { "horse", "item:item/saddle" },
        { "house", "item:item/oak_door" },
        { "iron", "block:block/iron_block,block/iron_block,block/iron_block" },
        { "key", "item:item/trial_key" },
        { "lightning", "item:item/trident" },
        { "magic", "block:block/enchanting_table_top,block/enchanting_table_side,block/enchanting_table_side" },
        { "magitech", "block:block/obsidian,block/obsidian,block/obsidian" },
        { "meat", "item:item/cooked_beef" },
        { "mountains", "block:block/andesite,block/andesite,block/andesite" },
        { "murdermystery", "item:item/iron_sword" },
        { "mushroom", "item:block/red_mushroom" },
        { "music", "item:item/music_disc_cat" },
        { "netherstar", "item:item/nether_star" },
        { "night", "item:item/clock_00" },
        { "ocean", "item:item/heart_of_the_sea" },
        { "parkour", "item:item/golden_boots" },
        { "pickaxe", "item:item/diamond_pickaxe" },
        { "planks", "block:block/oak_planks,block/oak_planks,block/oak_planks" },
        { "potion", "item:item/potion_overlay*F82423+item/potion" },
        { "pvp", "item:item/netherite_sword" },
        { "shield", "item:item/diamond_chestplate" },
        { "skeleton", "face:entity/skeleton/skeleton,8,8,8,8@0,0" },
        { "skyblock", "item:block/oak_sapling" },
        { "skywars", "item:item/bow" },
        { "snow", "block:block/snow,block/snow,block/snow" },
        { "space", "item:item/elytra" },
        { "speedrun", "item:item/ender_eye" },
        { "spider", "face:entity/spider/spider,40,12,8,8@0,0;entity/spider/spider_eyes,40,12,8,8@0,0" },
        { "squarecreeper", "block:block/slime_block,block/slime_block,block/slime_block" },
        { "star", "item:item/totem_of_undying" },
        { "steve", "face:entity/player/wide/steve,8,8,8,8@0,0;entity/player/wide/steve,40,8,8,8@0,0" },
        { "stone", "block:block/stone,block/stone,block/stone" },
        { "survival", "item:item/campfire" },
        { "tech", "item:item/redstone" },
        { "tnt", "block:block/tnt_top,block/tnt_side,block/tnt_side" },
        { "train", "item:item/minecart" },
        { "trophy", "item:item/golden_helmet" },
        { "village", "item:item/bell" },
    };
    return table;
}

QStringList bedParts(const QString& bed)
{
    return { bed + "_head_up", bed + "_foot_up", bed + "_head_east", bed + "_foot_east", bed + "_foot_south" };
}

/// Every texture path that a recipe mentions.
QStringList paths(const QString& recipe)
{
    const QString kind = recipe.section(':', 0, 0);
    const QString rest = recipe.section(':', 1);
    if (kind == "bed") {
        return bedParts(rest);
    }
    QStringList out;
    if (kind == "face") {
        for (const auto& part : rest.split(';')) {
            out += part.section(',', 0, 0);
        }
    } else {
        for (const auto& part : rest.split(kind == "item" ? '+' : ',')) {
            out += part.section('*', 0, 0);
        }
    }
    return out;
}

QImage tinted(QImage image, const QColor& color)
{
    image = image.convertToFormat(QImage::Format_ARGB32);
    for (int y = 0; y < image.height(); ++y) {
        auto* line = reinterpret_cast<QRgb*>(image.scanLine(y));
        for (int x = 0; x < image.width(); ++x) {
            const QRgb p = line[x];
            line[x] = qRgba(qRed(p) * color.red() / 255, qGreen(p) * color.green() / 255, qBlue(p) * color.blue() / 255, qAlpha(p));
        }
    }
    return image;
}

QImage canvas()
{
    QImage image(Side, Side, QImage::Format_ARGB32_Premultiplied);
    image.fill(Qt::transparent);
    return image;
}

/// Scales whole pixels only, so that every one keeps the same size.
QImage flat(const QImage& source, int margin)
{
    QImage out = canvas();
    const int room = Side - 2 * margin;
    const int scale = qMax(1, room / qMax(source.width(), source.height()));
    const QSize size = source.size() * scale;
    QPainter painter(&out);
    painter.drawImage(QRect(QPoint((Side - size.width()) / 2, (Side - size.height()) / 2), size), source);
    return out;
}

/// Draws boxes the way the inventory shows them. Units are sixteenths of a block.
class Inventory {
   public:
    Inventory(float scale, QPointF origin) : m_image(canvas()), m_scale(scale), m_origin(origin) {}

    /// @p corner is where the picture's top left goes; @p right and @p down are its edges.
    void face(const QImage& picture, QVector3D corner, QVector3D right, QVector3D down, float light)
    {
        const QImage lit = tinted(picture, QColor::fromRgbF(light, light, light));
        const QPointF a = project(corner);
        const QPointF b = project(corner + right) - a;
        const QPointF c = project(corner + down) - a;
        const double w = lit.width();
        const double h = lit.height();
        QPainter painter(&m_image);
        painter.setRenderHint(QPainter::Antialiasing);
        painter.setTransform(QTransform(b.x() / w, b.y() / w, c.x() / h, c.y() / h, a.x(), a.y()));
        painter.drawImage(QPointF(0, 0), lit);
    }

    /// Box from the origin with the given size. The pictures face up, to the left and to the right.
    void box(QVector3D at, QVector3D size, const QImage& top, const QImage& left, const QImage& right)
    {
        const float x = size.x(), y = size.y(), z = size.z();
        face(top, at + QVector3D(0, y, 0), { x, 0, 0 }, { 0, 0, z }, 1.0F);
        face(left, at + QVector3D(0, y, z), { x, 0, 0 }, { 0, -y, 0 }, 0.8F);
        face(right, at + QVector3D(x, y, z), { 0, 0, -z }, { 0, -y, 0 }, 0.6F);
    }

    QImage image() const { return m_image; }

   private:
    QPointF project(QVector3D p) const
    {
        return m_origin + QPointF((p.x() - p.z()) * 0.8660254, (p.x() + p.z()) * 0.5 - p.y()) * m_scale;
    }

    QImage m_image;
    float m_scale;
    QPointF m_origin;
};

}  // namespace

QStringList OriginalIcons::textures()
{
    QStringList out;
    for (const auto& recipe : recipes()) {
        out += paths(recipe);
    }
    out.removeDuplicates();
    return out;
}

QHash<QString, QImage> OriginalIcons::render(const Reader& read)
{
    QHash<QString, QImage> loaded;
    auto texture = [&](const QString& path) {
        auto it = loaded.constFind(path);
        if (it != loaded.constEnd()) {
            return *it;
        }
        QImage image = QImage::fromData(read(path)).convertToFormat(QImage::Format_ARGB32);
        // animated textures are strips of square frames
        if (path.startsWith("block/") && !image.isNull() && image.height() > image.width()) {
            image = image.copy(0, 0, image.width(), image.width());
        }
        loaded.insert(path, image);
        return image;
    };

    const QColor grass(124, 189, 107);  // the colour of a plains biome, as in the inventory
    QHash<QString, QImage> icons;
    for (auto it = recipes().constBegin(); it != recipes().constEnd(); ++it) {
        bool complete = true;
        for (const auto& path : paths(*it)) {
            complete = complete && !texture(path).isNull();
        }
        if (!complete) {
            continue;
        }
        const QString kind = it->section(':', 0, 0);
        const QString rest = it->section(':', 1);
        const QStringList names = rest.split(',');

        if (kind == "item") {
            QImage image;
            for (const auto& layer : rest.split('+')) {
                QImage picture = texture(layer.section('*', 0, 0));
                if (layer.contains('*')) {
                    picture = tinted(picture, QColor("#" + layer.section('*', 1)));
                }
                if (image.isNull()) {
                    image = picture;
                } else {
                    QPainter(&image).drawImage(0, 0, picture);
                }
            }
            icons.insert(it.key(), flat(image, 0));
        } else if (kind == "block" || kind == "grass") {
            QImage top = texture(names[0]);
            QImage left = texture(names[1]);
            QImage right = texture(names[2]);
            if (kind == "grass") {
                top = tinted(top, grass);
                left = texture(names[1]);
                QPainter(&left).drawImage(0, 0, tinted(texture(names[2]), grass));
                right = left;
            }
            Inventory view(7.6F, QPointF(Side / 2.0, Side / 2.0));
            view.box({ 0, 0, 0 }, { 16, 16, 16 }, top, left, right);
            icons.insert(it.key(), view.image());
        } else if (kind == "chest") {
            const QImage t = texture(rest);
            auto part = [&t](int x, int y, int w, int h) { return t.copy(x, y, w, h); };
            // chest textures are stored upside down
            auto turned = [&part](int x, int y, int w, int h) { return part(x, y, w, h).flipped(Qt::Vertical); };
            Inventory view(8.4F, QPointF(Side / 2.0, Side / 2.0 - 8));
            view.box({ 1, 0, 1 }, { 14, 10, 14 }, part(28, 19, 14, 14), turned(42, 33, 14, 10), turned(28, 33, 14, 10));
            view.box({ 1, 9, 1 }, { 14, 5, 14 }, turned(28, 0, 14, 14), turned(42, 14, 14, 5), turned(28, 14, 14, 5));
            view.box({ 7, 7, 15 }, { 2, 4, 1 }, part(1, 0, 2, 1), turned(4, 1, 2, 4), turned(3, 1, 1, 4));
            icons.insert(it.key(), view.image());
        } else if (kind == "bed") {
            const QStringList parts = bedParts(rest);
            Inventory view(5.6F, QPointF(Side / 2.0 + 34, Side / 2.0 - 48));
            const QImage headTop = texture(parts[0]);
            const QImage footTop = texture(parts[1]);
            // the pillow end is at the back; only the side to the right and the foot end can be seen
            view.face(texture(parts[2]), { 16, 16, 16 }, { 0, 0, -16 }, { 0, -16, 0 }, 0.6F);
            view.face(texture(parts[3]), { 16, 16, 32 }, { 0, 0, -16 }, { 0, -16, 0 }, 0.6F);
            view.face(texture(parts[4]), { 0, 16, 32 }, { 16, 0, 0 }, { 0, -16, 0 }, 0.8F);
            view.face(headTop, { 0, 9, 0 }, { 16, 0, 0 }, { 0, 0, 16 }, 1.0F);
            view.face(footTop, { 0, 9, 16 }, { 16, 0, 0 }, { 0, 0, 16 }, 1.0F);
            icons.insert(it.key(), view.image());
        } else if (kind == "herobrine") {
            QImage face = texture(rest).copy(8, 8, 8, 8);
            for (int x : { 1, 2, 5, 6 }) {
                face.setPixelColor(x, 4, Qt::white);
            }
            icons.insert(it.key(), flat(face, 24));
        } else if (kind == "face") {
            struct Part {
                QImage image;
                QPoint at;
            };
            QList<Part> parts;
            QRect bounds;
            for (const auto& text : rest.split(';')) {
                const QStringList from = text.section('@', 0, 0).split(',');
                const QStringList to = text.section('@', 1).split(',');
                const QRect area(from[1].toInt(), from[2].toInt(), from[3].toInt(), from[4].toInt());
                const Part part{ texture(from[0]).copy(area), QPoint(to[0].toInt(), to[1].toInt()) };
                bounds |= QRect(part.at, area.size());
                parts.append(part);
            }
            QImage image(bounds.size(), QImage::Format_ARGB32_Premultiplied);
            image.fill(Qt::transparent);
            QPainter painter(&image);
            for (const auto& part : parts) {
                painter.drawImage(part.at, part.image);
            }
            painter.end();
            icons.insert(it.key(), flat(image, 24));
        }
    }
    return icons;
}
