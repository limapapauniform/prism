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

#include <QIcon>
#include <QLabel>
#include <QList>
#include <QPoint>
#include <QString>
#include <QWidget>

class QAbstractItemModel;
class QAction;
class QListView;
class QMainWindow;
class QMenu;

/// Native AppKit pieces used in place of the cross-platform widgets on macOS.
namespace MacChrome {

/// Shared metrics, in points. Every panel and list lines up on these.
constexpr int Gutter = 8;           // distance between a glass panel and the window edge
constexpr int Inset = 12;           // distance between a glass panel and its content
constexpr int ContentMargin = 20;   // leading edge of the main content
constexpr int InspectorWidth = 236;
constexpr int SidebarWidth = 212;

struct ToolbarItem {
    enum class Kind { Button, Menu, Account, Space, FlexibleSpace };
    Kind kind = Kind::Button;
    QAction* action = nullptr;
};

void installToolbar(QMainWindow* window, const QList<ToolbarItem>& items);

/// Shows @p menu as a native menu at a global position. The menu is deleted afterwards.
void popupMenu(QMenu* menu, const QPoint& globalPos);

/// Writes the SF Symbols icon theme (light and dark variants) below @p directory.
void writeSymbolThemes(const QString& directory);

}  // namespace MacChrome

/// Text that reacts to clicks. Unlike a button it has no inner padding, so it stays on the grid.
class MacTextLink : public QLabel {
    Q_OBJECT
   public:
    using QLabel::QLabel;

   signals:
    void clicked();

   protected:
    void mouseReleaseEvent(QMouseEvent* event) override;
};

/// A widget-sized hole in the Qt layout that is covered by a floating Liquid Glass panel.
class MacGlassHost : public QWidget {
    Q_OBJECT
   public:
    explicit MacGlassHost(QWidget* parent = nullptr);
    ~MacGlassHost() override;

   protected:
    bool event(QEvent* event) override;
    bool eventFilter(QObject* watched, QEvent* event) override;

    /// The view that goes inside the glass. Owned by the caller's Objective-C++ code.
    void setPanelContent(void* nsView);

   private:
    void attach();
    void sync();
    void watchAncestors();

    struct Private;
    Private* d;
};

/// Right-hand panel of the main window with the selected instance and its actions.
class MacInspector : public MacGlassHost {
    Q_OBJECT
   public:
    MacInspector(QAction* launch, QAction* kill, const QList<QAction*>& actions, QWidget* parent);
    ~MacInspector() override;

    void setInstance(const QString& name, const QIcon& icon, bool valid);

   signals:
    void iconClicked();
    void nameClicked();

   private:
    struct Private;
    Private* p;
};

/// Source list that mirrors a QListView: same model, same selection.
class MacSidebar : public MacGlassHost {
    Q_OBJECT
   public:
    explicit MacSidebar(QListView* list, QWidget* parent = nullptr);
    ~MacSidebar() override;

   private:
    void reload();
    void syncSelection();

    struct Private;
    Private* p;
};
