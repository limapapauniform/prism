// SPDX-License-Identifier: GPL-3.0-only
/*
 *  Prism Launcher - Minecraft Launcher
 *  Copyright (C) 2024 TheKodeToad <TheKodeToad@proton.me>
 *
 *  This program is free software: you can redistribute it and/or modify
 *  it under the terms of the GNU General Public License as published by
 *  the Free Software Foundation, version 3.
 *
 *  This program is distributed in the hope that it will be useful,
 *  but WITHOUT ANY WARRANTY; without even the implied warranty of
 *  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 *  GNU General Public License for more details.
 *
 *  You should have received a copy of the GNU General Public License
 *  along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

#include "HintOverrideProxyStyle.h"

#ifdef Q_OS_MACOS
#include <QPainter>
#include <QScrollArea>
#include <QStyleOption>
#endif

HintOverrideProxyStyle::HintOverrideProxyStyle(QStyle* style) : QProxyStyle(style)
{
    setObjectName(baseStyle()->objectName());
}

int HintOverrideProxyStyle::styleHint(QStyle::StyleHint hint,
                                      const QStyleOption* option,
                                      const QWidget* widget,
                                      QStyleHintReturn* returnData) const
{
    // Prevent instances from being activated on single click
    if (hint == QStyle::SH_ItemView_ActivateItemOnSingleClick)
        return 0;

    // Make clicks on sliders directly set absolute position
    if (hint == QStyle::SH_Slider_AbsoluteSetButtons)
        return Qt::LeftButton | Qt::MiddleButton;
    if (hint == QStyle::SH_Slider_PageSetButtons)
        return Qt::RightButton;

    // Disable popups, they ignore QComboBox#maxVisibleItems
    if (hint == QStyle::SH_ComboBox_Popup)
        return 0;

    return QProxyStyle::styleHint(hint, option, widget, returnData);
}

#ifdef Q_OS_MACOS
void HintOverrideProxyStyle::drawPrimitive(PrimitiveElement element,
                                           const QStyleOption* option,
                                           QPainter* painter,
                                           const QWidget* widget) const
{
    if (element == PE_PanelLineEdit) {
        const auto* panel = qstyleoption_cast<const QStyleOptionFrame*>(option);
        if (panel && panel->lineWidth > 0) {
            QColor line = option->palette.color(QPalette::WindowText);
            line.setAlphaF(0.14F);
            painter->save();
            painter->setRenderHint(QPainter::Antialiasing);
            painter->setPen(line);
            painter->setBrush(option->palette.brush(QPalette::Base));
            painter->drawRoundedRect(QRectF(option->rect).adjusted(0.5, 0.5, -0.5, -0.5), 6, 6);
            painter->restore();
            return;
        }
    }
    if (element == PE_Frame) {
        // Scroll areas only group content, so they need no box. Lists get a hairline.
        if (qobject_cast<const QScrollArea*>(widget)) {
            return;
        }
        QColor line = option->palette.color(QPalette::WindowText);
        line.setAlphaF(0.12F);
        painter->save();
        painter->setPen(line);
        painter->setBrush(Qt::NoBrush);
        painter->drawRect(option->rect.adjusted(0, 0, -1, -1));
        painter->restore();
        return;
    }
    QProxyStyle::drawPrimitive(element, option, painter, widget);
}

QRect HintOverrideProxyStyle::subElementRect(SubElement element, const QStyleOption* option, const QWidget* widget) const
{
    const QRect rect = QProxyStyle::subElementRect(element, option, widget);
    if (element == SE_LineEditContents) {
        const auto* panel = qstyleoption_cast<const QStyleOptionFrame*>(option);
        if (panel && panel->lineWidth > 0) {
            return rect.adjusted(5, 0, -5, 0);
        }
    }
    return rect;
}
#endif
