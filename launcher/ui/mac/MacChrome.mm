// SPDX-License-Identifier: GPL-3.0-only
/*
 *  Prism Glass - unofficial macOS build based on Prism Launcher
 *  Copyright (C) 2026 Lucas Ferrarese
 *
 *  This program is free software: you can redistribute it and/or modify
 *  it under the terms of the GNU General Public License as published by
 *  the Free Software Foundation, version 3.
 */
#include "MacChrome.h"

#include <AppKit/AppKit.h>

#include <QAbstractItemModel>
#include <QAction>
#include <QDir>
#include <QEvent>
#include <QFile>
#include <QHash>
#include <QImage>
#include <QItemSelectionModel>
#include <QListView>
#include <QMainWindow>
#include <QMenu>
#include <QMouseEvent>
#include <QPointer>
#include <QTextStream>
#include <QTimer>
#include <QVariant>

#include <functional>

// This file is compiled without ARC, like the rest of the launcher's Objective-C++ code.

namespace {

const QHash<QString, QString>& symbolTable()
{
    static const QHash<QString, QString> table{
        { "about", "info.circle" },
        { "accounts", "person.crop.circle" },
        { "appearance", "paintpalette" },
        { "bug", "ladybug" },
        { "cat", "cat" },
        { "centralmods", "shippingbox" },
        { "checkupdate", "arrow.triangle.2.circlepath" },
        { "copy", "plus.square.on.square" },
        { "coremods", "cpu" },
        { "custom-commands", "terminal" },
        { "datapacks", "cylinder.split.1x2" },
        { "delete", "trash" },
        { "discord", "bubble.left.and.bubble.right" },
        { "export", "square.and.arrow.up" },
        { "externaltools", "wrench.and.screwdriver" },
        { "help", "questionmark.circle" },
        { "instance-settings", "slider.horizontal.3" },
        { "java", "cup.and.saucer" },
        { "language", "globe" },
        { "launch", "play.fill" },
        { "launcher", "square.grid.2x2" },
        { "loadermods", "puzzlepiece.extension" },
        { "log", "doc.text" },
        { "matrix", "bubble.left" },
        { "minecraft", "cube" },
        { "new", "plus" },
        { "news", "newspaper" },
        { "noaccount", "person.crop.circle" },
        { "notes", "note.text" },
        { "proxy", "network" },
        { "reddit-alien", "bubble.right" },
        { "refresh", "arrow.clockwise" },
        { "rename", "pencil" },
        { "resourcepacks", "photo.on.rectangle" },
        { "screenshots", "photo" },
        { "server", "server.rack" },
        { "settings", "gearshape" },
        { "shaderpacks", "sun.max" },
        { "shortcut", "arrowshape.turn.up.right" },
        { "star", "star" },
        { "status-bad", "xmark.circle.fill" },
        { "status-good", "checkmark.circle.fill" },
        { "status-linked", "link" },
        { "status-locked", "lock.fill" },
        { "status-running", "play.circle.fill" },
        { "status-yellow", "exclamationmark.triangle.fill" },
        { "tag", "tag" },
        { "viewfolder", "folder" },
        { "worlds", "globe.americas" },
    };
    return table;
}

NSImage* symbolImage(const QString& iconName, CGFloat pointSize, NSFontWeight weight = NSFontWeightRegular)
{
    const QString symbol = symbolTable().value(iconName);
    if (symbol.isEmpty()) {
        return nil;
    }
    NSImage* image = [NSImage imageWithSystemSymbolName:symbol.toNSString() accessibilityDescription:nil];
    NSImageSymbolConfiguration* config = [NSImageSymbolConfiguration configurationWithPointSize:pointSize
                                                                                         weight:weight
                                                                                          scale:NSImageSymbolScaleMedium];
    return [image imageWithSymbolConfiguration:config];
}

/// Where macOS keeps its own full-colour artwork. It is read from the Mac at run time and never shipped.
const QHash<QString, QStringList>& systemArtTable()
{
    static const QString core = "/System/Library/CoreServices/CoreTypes.bundle/Contents/Resources/";
    static const QString apps = "/System/Applications/";
    static const QString tools = "/System/Applications/Utilities/";
    static const QHash<QString, QStringList> table{
        { "about", { core + "ToolbarInfo.icns" } },
        { "accounts", { core + "UserIcon.icns", core + "GroupIcon.icns" } },
        { "noaccount", { core + "UserIcon.icns", core + "GroupIcon.icns" } },
        { "appearance", { "/System/Library/ColorPickers", apps + "Photos.app" } },
        { "bug", { "/System/Library/CoreServices/Applications/Feedback Assistant.app" } },
        { "centralmods", { core + "ToolbarUtilitiesFolderIcon.icns", core + "GenericFolderIcon.icns" } },
        { "checkupdate", { apps + "App Store.app" } },
        { "copy", { core + "ClippingPicture.icns", core + "GenericDocumentIcon.icns" } },
        { "coremods", { core + "KEXT.icns" } },
        { "custom-commands", { tools + "Terminal.app" } },
        { "datapacks", { core + "GenericDocumentIcon.icns" } },
        { "delete", { core + "TrashIcon.icns" } },
        { "export", { "/System/Library/CoreServices/Applications/Archive Utility.app" } },
        { "externaltools", { apps + "Automator.app" } },
        { "help", { core + "HelpIcon.icns", apps + "Tips.app" } },
        { "instance-settings", { apps + "System Settings.app" } },
        { "java", { core + "ExecutableBinaryIcon.icns" } },
        { "language", { apps + "Dictionary.app" } },
        { "launcher", { apps + "Apps.app", apps + "Launchpad.app" } },
        { "loadermods", { core + "KEXT.icns" } },
        { "log", { tools + "Console.app" } },
        { "news", { "/System/Cryptexes/App/System/Applications/Safari.app", "/Applications/Safari.app" } },
        { "notes", { apps + "Notes.app" } },
        { "proxy", { core + "GenericNetworkIcon.icns" } },
        { "rename", { apps + "TextEdit.app" } },
        { "resourcepacks", { apps + "Photos.app" } },
        { "screenshots", { tools + "Screenshot.app" } },
        { "server", { core + "GenericFileServerIcon.icns" } },
        { "settings", { apps + "System Settings.app" } },
        { "shaderpacks", { apps + "Weather.app" } },
        { "shortcut", { apps + "Shortcuts.app" } },
        { "tag", { core + "GroupFolder.icns" } },
        { "viewfolder", { core + "GenericFolderIcon.icns" } },
        { "worlds", { apps + "Maps.app" } },
    };
    return table;
}

/// The macOS artwork for an icon name at the given size, or nil when this Mac has none.
NSImage* systemArt(const QString& iconName, CGFloat side)
{
    if (iconName == "appearance") {
        NSImage* wheel = [[[NSImage imageNamed:NSImageNameColorPanel] copy] autorelease];
        wheel.size = NSMakeSize(side, side);
        return wheel;
    }
    for (const QString& path : systemArtTable().value(iconName)) {
        NSString* file = path.toNSString();
        if (![NSFileManager.defaultManager fileExistsAtPath:file]) {
            continue;
        }
        NSImage* image = path.endsWith(".icns") ? [[[NSImage alloc] initWithContentsOfFile:file] autorelease]
                                                : [[[NSWorkspace.sharedWorkspace iconForFile:file] copy] autorelease];
        if (image) {
            image.size = NSMakeSize(side, side);
            return image;
        }
    }
    return nil;
}

NSImage* pixmapImage(const QIcon& icon, int side)
{
    const QPixmap pixmap = icon.pixmap(QSize(side, side), 2.0);
    if (pixmap.isNull()) {
        return nil;
    }
    QImage qimage = pixmap.toImage().convertToFormat(QImage::Format_ARGB32_Premultiplied);
    CGImageRef cgImage = qimage.toCGImage();
    if (!cgImage) {
        return nil;
    }
    const qreal ratio = qimage.devicePixelRatio();
    NSImage* image = [[[NSImage alloc] initWithCGImage:cgImage size:NSMakeSize(qimage.width() / ratio, qimage.height() / ratio)] autorelease];
    CGImageRelease(cgImage);
    return image;
}

/// Apple's own artwork first, then a plain glyph for things like "+", then the icon itself (logos, faces).
NSImage* imageFor(const QIcon& icon, CGFloat pointSize, int side)
{
    if (NSImage* art = systemArt(icon.name(), side)) {
        return art;
    }
    NSImage* symbol = symbolImage(icon.name(), pointSize);
    return symbol ? symbol : pixmapImage(icon, side);
}

/// Qt marks mnemonics with '&'; AppKit has no use for them.
NSString* plainTitle(QString text)
{
    text.replace("&&", QChar(1));
    text.remove('&');
    text.replace(QChar(1), '&');
    return text.toNSString();
}

NSString* plainToolTip(const QAction* action)
{
    QString text = action->toolTip();
    return plainTitle(text.isEmpty() ? action->text() : text);
}

/// Opens @p menu right under @p view, the way pull-down buttons do.
void popUnder(QMenu* menu, NSView* view)
{
    if (!menu || menu->isEmpty()) {
        return;
    }
    emit menu->aboutToShow();
    NSMenu* native = menu->toNSMenu();
    const CGFloat y = view.isFlipped ? NSMaxY(view.bounds) + 6 : NSMinY(view.bounds) - 6;
    [native popUpMenuPositioningItem:nil atLocation:NSMakePoint(NSMinX(view.bounds), y) inView:view];
}

}  // namespace

// ---------------------------------------------------------------- Target/action

@interface PGHandler : NSObject {
   @public
    std::function<void(id)> _block;
}
- (void)fire:(id)sender;
@end

@implementation PGHandler
- (void)fire:(id)sender
{
    if (_block) {
        // Copy: the callback may tear down the control that owns this handler.
        auto block = _block;
        block(sender);
    }
}
@end

static PGHandler* makeHandler(std::function<void(id)> block)
{
    PGHandler* handler = [[[PGHandler alloc] init] autorelease];
    handler->_block = std::move(block);
    return handler;
}

// ---------------------------------------------------------------- Row

/// One line of a glass panel: a symbol in a fixed column, a title, and an optional chevron.
@interface PGRow : NSControl {
   @public
    NSImageView* _icon;
    NSTextField* _label;
    NSImageView* _chevron;
    BOOL _hovered;
    BOOL _pressed;
    BOOL _selected;
    BOOL _sidebar;
    std::function<void()> _onClick;
}
- (void)setTitle:(NSString*)title image:(NSImage*)image;
- (void)setMenuIndicator:(BOOL)visible;
- (void)setSelected:(BOOL)selected;
@end

@implementation PGRow

- (instancetype)initWithSidebar:(BOOL)sidebar
{
    if ((self = [super initWithFrame:NSZeroRect])) {
        _sidebar = sidebar;
        self.translatesAutoresizingMaskIntoConstraints = NO;

        _icon = [[NSImageView alloc] initWithFrame:NSZeroRect];
        _icon.translatesAutoresizingMaskIntoConstraints = NO;
        _icon.imageScaling = NSImageScaleProportionallyDown;
        _icon.imageAlignment = NSImageAlignCenter;

        _label = [[NSTextField labelWithString:@""] retain];
        _label.translatesAutoresizingMaskIntoConstraints = NO;
        _label.font = [NSFont systemFontOfSize:13];
        _label.lineBreakMode = NSLineBreakByTruncatingTail;
        [_label setContentCompressionResistancePriority:NSLayoutPriorityDefaultLow
                                         forOrientation:NSLayoutConstraintOrientationHorizontal];

        NSImageSymbolConfiguration* config = [NSImageSymbolConfiguration configurationWithPointSize:10 weight:NSFontWeightSemibold];
        NSImage* chevron = [[NSImage imageWithSystemSymbolName:@"chevron.down" accessibilityDescription:nil]
            imageWithSymbolConfiguration:config];
        _chevron = [[NSImageView imageViewWithImage:chevron] retain];
        _chevron.translatesAutoresizingMaskIntoConstraints = NO;
        _chevron.contentTintColor = NSColor.tertiaryLabelColor;
        _chevron.hidden = YES;

        [self addSubview:_icon];
        [self addSubview:_label];
        [self addSubview:_chevron];

        [NSLayoutConstraint activateConstraints:@[
            [self.heightAnchor constraintEqualToConstant:30],
            [_icon.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:8],
            [_icon.widthAnchor constraintEqualToConstant:22],
            [_icon.heightAnchor constraintEqualToConstant:22],
            [_icon.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
            [_label.leadingAnchor constraintEqualToAnchor:_icon.trailingAnchor constant:8],
            [_label.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
            [_label.trailingAnchor constraintLessThanOrEqualToAnchor:_chevron.leadingAnchor constant:-4],
            [_chevron.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-10],
            [_chevron.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
            [_chevron.widthAnchor constraintEqualToConstant:12],
        ]];
        [self setAccessibilityElement:YES];
        [self setAccessibilityRole:sidebar ? NSAccessibilityRowRole : NSAccessibilityButtonRole];
        super.enabled = YES;
        [self refreshColors];
    }
    return self;
}

- (void)dealloc
{
    [_icon release];
    [_label release];
    [_chevron release];
    [super dealloc];
}

- (void)setTitle:(NSString*)title image:(NSImage*)image
{
    _label.stringValue = title;
    _icon.image = image;
    [self setAccessibilityLabel:title];
}

- (void)setMenuIndicator:(BOOL)visible
{
    _chevron.hidden = !visible;
}

- (void)setSelected:(BOOL)selected
{
    _selected = selected;
    [self refreshColors];
}

- (void)setEnabled:(BOOL)enabled
{
    [super setEnabled:enabled];
    [self refreshColors];
}

- (void)refreshColors
{
    _icon.alphaValue = self.enabled ? 1.0 : 0.4;  // coloured artwork ignores the tint
    if (!self.enabled) {
        _label.textColor = NSColor.tertiaryLabelColor;
        _icon.contentTintColor = NSColor.tertiaryLabelColor;
    } else if (_selected) {
        _label.textColor = NSColor.alternateSelectedControlTextColor;
        _icon.contentTintColor = NSColor.alternateSelectedControlTextColor;
    } else {
        _label.textColor = NSColor.labelColor;
        _icon.contentTintColor = _sidebar ? NSColor.controlAccentColor : NSColor.secondaryLabelColor;
    }
    self.needsDisplay = YES;
}

- (void)drawRect:(NSRect)dirtyRect
{
    NSColor* fill = nil;
    if (_selected) {
        fill = NSColor.controlAccentColor;
    } else if (self.enabled && _pressed) {
        fill = NSColor.tertiarySystemFillColor;
    } else if (self.enabled && _hovered && !_sidebar) {
        fill = NSColor.quaternarySystemFillColor;
    }
    if (fill) {
        [fill setFill];
        [[NSBezierPath bezierPathWithRoundedRect:self.bounds xRadius:8 yRadius:8] fill];
    }
}

- (void)updateTrackingAreas
{
    [super updateTrackingAreas];
    for (NSTrackingArea* area in [[self.trackingAreas copy] autorelease]) {
        [self removeTrackingArea:area];
    }
    NSTrackingArea* area = [[[NSTrackingArea alloc]
        initWithRect:NSZeroRect
             options:NSTrackingMouseEnteredAndExited | NSTrackingActiveInKeyWindow | NSTrackingInVisibleRect
               owner:self
            userInfo:nil] autorelease];
    [self addTrackingArea:area];
}

- (void)mouseEntered:(NSEvent*)event
{
    _hovered = YES;
    self.needsDisplay = YES;
}

- (void)mouseExited:(NSEvent*)event
{
    _hovered = NO;
    self.needsDisplay = YES;
}

- (void)mouseDown:(NSEvent*)event
{
    if (!self.enabled) {
        return;
    }
    _pressed = YES;
    self.needsDisplay = YES;
    // Menus and source lists react on press, plain buttons on release.
    if (_sidebar || !_chevron.hidden) {
        [self activate];
        _pressed = NO;
        self.needsDisplay = YES;
    }
}

- (void)mouseDragged:(NSEvent*)event
{
    if (!_pressed && !_hovered) {
        return;
    }
    const BOOL inside = NSPointInRect([self convertPoint:event.locationInWindow fromView:nil], self.bounds);
    if (inside != _pressed) {
        _pressed = inside;
        self.needsDisplay = YES;
    }
}

- (void)mouseUp:(NSEvent*)event
{
    const BOOL wasPressed = _pressed;
    _pressed = NO;
    self.needsDisplay = YES;
    if (wasPressed) {
        [self activate];
    }
}

- (void)activate
{
    if (!_onClick) {
        return;
    }
    auto callback = _onClick;
    [self retain];
    callback();
    [self autorelease];
}

- (BOOL)accessibilityPerformPress
{
    if (!self.enabled) {
        return NO;
    }
    [self activate];
    return YES;
}

- (BOOL)acceptsFirstMouse:(NSEvent*)event
{
    return NO;
}

- (NSView*)hitTest:(NSPoint)point
{
    return [super hitTest:point] ? self : nil;
}

@end

// ---------------------------------------------------------------- Glass host

@interface PGFlippedView : NSView
@end
@implementation PGFlippedView
- (BOOL)isFlipped
{
    return YES;
}
@end

void MacTextLink::mouseReleaseEvent(QMouseEvent* event)
{
    if (isEnabled() && event->button() == Qt::LeftButton && rect().contains(event->position().toPoint())) {
        emit clicked();
    }
    QLabel::mouseReleaseEvent(event);
}

struct MacGlassHost::Private {
    NSGlassEffectView* glass = nil;
    QList<QPointer<QWidget>> watched;
};

MacGlassHost::MacGlassHost(QWidget* parent) : QWidget(parent), d(new Private)
{
    d->glass = [[NSGlassEffectView alloc] initWithFrame:NSZeroRect];
    d->glass.cornerRadius = 18;
    d->glass.style = NSGlassEffectViewStyleRegular;
}

MacGlassHost::~MacGlassHost()
{
    [d->glass removeFromSuperview];
    [d->glass release];
    delete d;
}

void MacGlassHost::setPanelContent(void* nsView)
{
    d->glass.contentView = static_cast<NSView*>(nsView);
}

void MacGlassHost::watchAncestors()
{
    for (const auto& widget : std::as_const(d->watched)) {
        if (widget) {
            widget->removeEventFilter(this);
        }
    }
    d->watched.clear();
    // Geometry of any ancestor moves the panel inside the window.
    for (QWidget* widget = parentWidget(); widget; widget = widget->parentWidget()) {
        widget->installEventFilter(this);
        d->watched.append(widget);
        if (widget->isWindow()) {
            break;
        }
    }
}

void MacGlassHost::attach()
{
    QWidget* top = window();
    if (!top || top == this) {
        return;
    }
    auto* host = reinterpret_cast<NSView*>(top->winId());
    if (host && d->glass.superview != host) {
        [d->glass removeFromSuperview];
        [host addSubview:d->glass positioned:NSWindowAbove relativeTo:nil];
    }
}

void MacGlassHost::sync()
{
    NSView* host = d->glass.superview;
    if (!host) {
        return;
    }
    const QPoint origin = mapTo(window(), QPoint(0, 0));
    const CGFloat y = host.isFlipped ? origin.y() : NSHeight(host.bounds) - origin.y() - height();
    d->glass.frame = NSMakeRect(origin.x(), y, width(), height());
    d->glass.hidden = !isVisible();
}

bool MacGlassHost::event(QEvent* event)
{
    switch (event->type()) {
        case QEvent::ParentChange:
        case QEvent::Polish:
            watchAncestors();
            break;
        case QEvent::Show:
            watchAncestors();
            attach();
            sync();
            // The final layout pass comes after the first show event.
            QTimer::singleShot(0, this, [this] { sync(); });
            break;
        case QEvent::Hide:
        case QEvent::Move:
        case QEvent::Resize:
            sync();
            break;
        default:
            break;
    }
    return QWidget::event(event);
}

bool MacGlassHost::eventFilter(QObject* watched, QEvent* event)
{
    switch (event->type()) {
        case QEvent::Move:
        case QEvent::Resize:
        case QEvent::LayoutRequest:
        case QEvent::Hide:
            QTimer::singleShot(0, this, [this] { sync(); });
            break;
        case QEvent::Show:
        case QEvent::WinIdChange:
        case QEvent::ParentChange:
            QTimer::singleShot(0, this, [this] {
                if (isVisible()) {
                    attach();
                }
                sync();
            });
            break;
        default:
            break;
    }
    return QWidget::eventFilter(watched, event);
}

// ---------------------------------------------------------------- Inspector

struct MacInspector::Private {
    NSButton* icon = nil;
    NSButton* name = nil;
    NSButton* launch = nil;
    NSButton* launchMenu = nil;
    NSMutableArray* handlers = nil;

    void connectButton(NSButton* button, std::function<void(id)> block)
    {
        PGHandler* handler = makeHandler(std::move(block));
        [handlers addObject:handler];
        button.target = handler;
        button.action = @selector(fire:);
    }
};

static PGRow* rowForAction(QAction* action, QObject* context)
{
    PGRow* row = [[[PGRow alloc] initWithSidebar:NO] autorelease];
    QPointer<QAction> guard(action);
    row->_onClick = [guard, row] {
        if (!guard) {
            return;
        }
        if (guard->menu()) {
            popUnder(guard->menu(), row);
        } else {
            guard->trigger();
        }
    };
    auto update = [action, row] {
        [row setTitle:plainTitle(action->iconText().isEmpty() ? action->text() : action->iconText()) image:imageFor(action->icon(), 14, 20)];
        [row setMenuIndicator:action->menu() != nullptr];
        row.enabled = action->isEnabled();
        row.hidden = !action->isVisible();
        row.toolTip = plainToolTip(action);
    };
    update();
    QObject::connect(action, &QAction::changed, context, update);
    return row;
}

static NSBox* separatorLine()
{
    NSBox* line = [[[NSBox alloc] initWithFrame:NSZeroRect] autorelease];
    line.boxType = NSBoxSeparator;
    line.translatesAutoresizingMaskIntoConstraints = NO;
    return line;
}

MacInspector::MacInspector(QAction* launch, QAction* kill, const QList<QAction*>& actions, QWidget* parent)
    : MacGlassHost(parent), p(new Private)
{
    p->handlers = [[NSMutableArray alloc] init];

    p->icon = [[NSButton alloc] initWithFrame:NSZeroRect];
    p->icon.bordered = NO;
    p->icon.imagePosition = NSImageOnly;
    p->icon.imageScaling = NSImageScaleProportionallyUpOrDown;
    p->icon.title = @"";
    p->connectButton(p->icon, [this](id) { emit iconClicked(); });

    p->name = [[NSButton alloc] initWithFrame:NSZeroRect];
    p->name.bordered = NO;
    p->name.imagePosition = NSNoImage;
    p->name.font = [NSFont systemFontOfSize:15 weight:NSFontWeightSemibold];
    p->name.alignment = NSTextAlignmentCenter;
    p->name.lineBreakMode = NSLineBreakByTruncatingTail;
    p->connectButton(p->name, [this](id) { emit nameClicked(); });

    p->launch = [[NSButton alloc] initWithFrame:NSZeroRect];
    p->launch.bezelStyle = NSBezelStyleGlass;
    p->launch.controlSize = NSControlSizeLarge;
    p->launch.bezelColor = NSColor.controlAccentColor;
    p->launch.imagePosition = NSImageLeading;
    p->launch.imageHugsTitle = YES;
    p->connectButton(p->launch, [launch](id) { launch->trigger(); });

    p->launchMenu = [[NSButton alloc] initWithFrame:NSZeroRect];
    p->launchMenu.bezelStyle = NSBezelStyleGlass;
    p->launchMenu.borderShape = NSControlBorderShapeCircle;
    p->launchMenu.controlSize = NSControlSizeLarge;
    p->launchMenu.imagePosition = NSImageOnly;
    p->launchMenu.image = [NSImage imageWithSystemSymbolName:@"chevron.down" accessibilityDescription:@"Launch options"];
    p->connectButton(p->launchMenu, [launch](id sender) { popUnder(launch->menu(), static_cast<NSView*>(sender)); });

    auto updateLaunch = [this, launch] {
        NSMutableParagraphStyle* centered = [[[NSMutableParagraphStyle alloc] init] autorelease];
        centered.alignment = NSTextAlignmentCenter;
        NSColor* textColor = launch->isEnabled() ? NSColor.whiteColor : NSColor.disabledControlTextColor;
        p->launch.attributedTitle = [[[NSAttributedString alloc]
            initWithString:plainTitle(launch->text())
                attributes:@{
                    NSFontAttributeName : [NSFont systemFontOfSize:13 weight:NSFontWeightSemibold],
                    NSForegroundColorAttributeName : textColor,
                    NSParagraphStyleAttributeName : centered,
                }] autorelease];
        p->launch.contentTintColor = textColor;
        // The accent-coloured glass keeps template images dark, so the glyph carries its own colour.
        NSImage* play = [symbolImage("launch", 12, NSFontWeightSemibold)
            imageWithSymbolConfiguration:[NSImageSymbolConfiguration configurationWithPaletteColors:@[ textColor ]]];
        // The bezel glues picture and title together, so the breathing room is part of the picture.
        const NSSize glyph = play.size;
        p->launch.image = [NSImage imageWithSize:NSMakeSize(glyph.width + 6, glyph.height)
                                         flipped:NO
                                  drawingHandler:^BOOL(NSRect) {
                                    [play drawInRect:NSMakeRect(0, 0, glyph.width, glyph.height)];
                                    return YES;
                                  }];
        [p->launch.image setTemplate:NO];
        p->launch.enabled = launch->isEnabled();
        p->launch.toolTip = plainToolTip(launch);
        p->launchMenu.enabled = launch->isEnabled();
    };
    updateLaunch();
    connect(launch, &QAction::changed, this, updateLaunch);

    NSStackView* rows = [[[NSStackView alloc] initWithFrame:NSZeroRect] autorelease];
    rows.orientation = NSUserInterfaceLayoutOrientationVertical;
    rows.alignment = NSLayoutAttributeLeading;
    rows.spacing = 2;
    rows.detachesHiddenViews = YES;
    rows.translatesAutoresizingMaskIntoConstraints = NO;

    auto addRow = [this, rows](QAction* action) {
        PGRow* row = rowForAction(action, this);
        [rows addArrangedSubview:row];
        [row.widthAnchor constraintEqualToAnchor:rows.widthAnchor].active = YES;
        return row;
    };
    addRow(kill);
    NSBox* line = separatorLine();
    [rows addArrangedSubview:line];
    [line.leadingAnchor constraintEqualToAnchor:rows.leadingAnchor constant:8].active = YES;
    [line.trailingAnchor constraintEqualToAnchor:rows.trailingAnchor constant:-8].active = YES;
    [rows setCustomSpacing:8 afterView:rows.arrangedSubviews.firstObject];
    [rows setCustomSpacing:8 afterView:line];
    for (QAction* action : actions) {
        addRow(action);
    }

    NSView* content = [[[PGFlippedView alloc] initWithFrame:NSMakeRect(0, 0, MacChrome::InspectorWidth, 400)] autorelease];
    for (NSView* view in @[ p->icon, p->name, p->launch, p->launchMenu, rows ]) {
        view.translatesAutoresizingMaskIntoConstraints = NO;
        [content addSubview:view];
    }
    [p->name setContentCompressionResistancePriority:NSLayoutPriorityDefaultLow
                                      forOrientation:NSLayoutConstraintOrientationHorizontal];
    [p->launch setContentHuggingPriority:1 forOrientation:NSLayoutConstraintOrientationHorizontal];

    const CGFloat inset = MacChrome::Inset;
    [NSLayoutConstraint activateConstraints:@[
        [p->icon.topAnchor constraintEqualToAnchor:content.topAnchor constant:20],
        [p->icon.centerXAnchor constraintEqualToAnchor:content.centerXAnchor],
        [p->icon.widthAnchor constraintEqualToConstant:72],
        [p->icon.heightAnchor constraintEqualToConstant:72],
        [p->name.topAnchor constraintEqualToAnchor:p->icon.bottomAnchor constant:10],
        [p->name.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:inset],
        [p->name.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-inset],
        [p->launch.topAnchor constraintEqualToAnchor:p->name.bottomAnchor constant:16],
        [p->launch.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:inset],
        [p->launchMenu.leadingAnchor constraintEqualToAnchor:p->launch.trailingAnchor constant:8],
        [p->launchMenu.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-inset],
        [p->launchMenu.centerYAnchor constraintEqualToAnchor:p->launch.centerYAnchor],
        [p->launchMenu.widthAnchor constraintEqualToAnchor:p->launchMenu.heightAnchor],
        [p->launchMenu.heightAnchor constraintEqualToAnchor:p->launch.heightAnchor],
        [rows.topAnchor constraintEqualToAnchor:p->launch.bottomAnchor constant:12],
        [rows.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:inset],
        [rows.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-inset],
    ]];
    setPanelContent(content);
}

MacInspector::~MacInspector()
{
    for (NSButton* button : { p->icon, p->name, p->launch, p->launchMenu }) {
        button.target = nil;
        [button release];
    }
    [p->handlers release];
    delete p;
}

void MacInspector::setInstance(const QString& name, const QIcon& icon, bool valid)
{
    p->icon.image = pixmapImage(icon, 72);
    p->icon.enabled = valid;
    p->name.enabled = valid;
    NSMutableParagraphStyle* style = [[[NSMutableParagraphStyle alloc] init] autorelease];
    style.alignment = NSTextAlignmentCenter;
    style.lineBreakMode = NSLineBreakByTruncatingTail;
    p->name.attributedTitle = [[[NSAttributedString alloc]
        initWithString:name.toNSString()
            attributes:@{
                NSFontAttributeName : [NSFont systemFontOfSize:15 weight:NSFontWeightSemibold],
                NSForegroundColorAttributeName : valid ? NSColor.labelColor : NSColor.secondaryLabelColor,
                NSParagraphStyleAttributeName : style,
            }] autorelease];
    p->name.toolTip = name.toNSString();
}

// ---------------------------------------------------------------- Sidebar

struct MacSidebar::Private {
    QPointer<QListView> list;
    NSStackView* stack = nil;
};

MacSidebar::MacSidebar(QListView* list, QWidget* parent) : MacGlassHost(parent), p(new Private)
{
    setFixedWidth(MacChrome::SidebarWidth);
    setSizePolicy(QSizePolicy::Fixed, QSizePolicy::Expanding);
    p->list = list;

    p->stack = [[NSStackView alloc] initWithFrame:NSZeroRect];
    p->stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    p->stack.alignment = NSLayoutAttributeLeading;
    p->stack.spacing = 2;
    p->stack.translatesAutoresizingMaskIntoConstraints = NO;

    PGFlippedView* document = [[[PGFlippedView alloc] initWithFrame:NSZeroRect] autorelease];
    document.translatesAutoresizingMaskIntoConstraints = NO;
    [document addSubview:p->stack];

    NSScrollView* scroll = [[[NSScrollView alloc] initWithFrame:NSZeroRect] autorelease];
    scroll.drawsBackground = NO;
    scroll.hasVerticalScroller = YES;
    scroll.scrollerStyle = NSScrollerStyleOverlay;
    scroll.autohidesScrollers = YES;
    scroll.automaticallyAdjustsContentInsets = NO;
    scroll.documentView = document;

    const CGFloat inset = 10;
    [NSLayoutConstraint activateConstraints:@[
        [document.leadingAnchor constraintEqualToAnchor:scroll.contentView.leadingAnchor],
        [document.trailingAnchor constraintEqualToAnchor:scroll.contentView.trailingAnchor],
        [document.topAnchor constraintEqualToAnchor:scroll.contentView.topAnchor],
        [p->stack.topAnchor constraintEqualToAnchor:document.topAnchor constant:inset],
        [p->stack.bottomAnchor constraintEqualToAnchor:document.bottomAnchor constant:-inset],
        [p->stack.leadingAnchor constraintEqualToAnchor:document.leadingAnchor constant:inset],
        [p->stack.trailingAnchor constraintEqualToAnchor:document.trailingAnchor constant:-inset],
    ]];
    setPanelContent(scroll);

    connect(list->model(), &QAbstractItemModel::modelReset, this, &MacSidebar::reload);
    connect(list->model(), &QAbstractItemModel::layoutChanged, this, &MacSidebar::reload);
    connect(list->model(), &QAbstractItemModel::rowsInserted, this, &MacSidebar::reload);
    connect(list->model(), &QAbstractItemModel::rowsRemoved, this, &MacSidebar::reload);
    connect(list->selectionModel(), &QItemSelectionModel::currentRowChanged, this, &MacSidebar::syncSelection);
    reload();
}

MacSidebar::~MacSidebar()
{
    [p->stack release];
    delete p;
}

void MacSidebar::reload()
{
    for (NSView* view in [[p->stack.arrangedSubviews copy] autorelease]) {
        [p->stack removeArrangedSubview:view];
        [view removeFromSuperview];
    }
    if (!p->list) {
        return;
    }
    const QAbstractItemModel* model = p->list->model();
    for (int i = 0; i < model->rowCount(); i++) {
        const QModelIndex index = model->index(i, 0);
        PGRow* row = [[[PGRow alloc] initWithSidebar:YES] autorelease];
        [row setTitle:plainTitle(index.data(Qt::DisplayRole).toString())
                image:imageFor(index.data(Qt::DecorationRole).value<QIcon>(), 14, 18)];
        QPointer<QListView> list = p->list;
        row->_onClick = [list, i] {
            if (list) {
                list->setCurrentIndex(list->model()->index(i, 0));
            }
        };
        [p->stack addArrangedSubview:row];
        [row.widthAnchor constraintEqualToAnchor:p->stack.widthAnchor].active = YES;
    }
    syncSelection();
}

void MacSidebar::syncSelection()
{
    if (!p->list) {
        return;
    }
    const int current = p->list->currentIndex().row();
    int i = 0;
    for (NSView* view in p->stack.arrangedSubviews) {
        PGRow* row = static_cast<PGRow*>(view);
        [row setSelected:i == current];
        if (i == current) {
            [row scrollRectToVisible:row.bounds];
        }
        i++;
    }
}

// ---------------------------------------------------------------- Toolbar

@interface PGToolbar : NSObject <NSToolbarDelegate> {
   @public
    NSMutableDictionary<NSToolbarItemIdentifier, NSToolbarItem*>* _items;
    NSMutableArray<NSToolbarItemIdentifier>* _order;
    NSMutableArray* _handlers;
}
@end

@implementation PGToolbar
- (instancetype)init
{
    if ((self = [super init])) {
        _items = [[NSMutableDictionary alloc] init];
        _order = [[NSMutableArray alloc] init];
        _handlers = [[NSMutableArray alloc] init];
    }
    return self;
}
- (void)dealloc
{
    [_items release];
    [_order release];
    [_handlers release];
    [super dealloc];
}
- (NSToolbarItem*)toolbar:(NSToolbar*)toolbar
        itemForItemIdentifier:(NSToolbarItemIdentifier)identifier
    willBeInsertedIntoToolbar:(BOOL)flag
{
    return _items[identifier];
}
- (NSArray<NSToolbarItemIdentifier>*)toolbarDefaultItemIdentifiers:(NSToolbar*)toolbar
{
    return _order;
}
- (NSArray<NSToolbarItemIdentifier>*)toolbarAllowedItemIdentifiers:(NSToolbar*)toolbar
{
    return _order;
}
@end

namespace MacChrome {

void installToolbar(QMainWindow* window, const QList<ToolbarItem>& items)
{
    PGToolbar* delegate = [[PGToolbar alloc] init];
    int serial = 0;
    for (const ToolbarItem& item : items) {
        if (item.kind == ToolbarItem::Kind::FlexibleSpace) {
            [delegate->_order addObject:NSToolbarFlexibleSpaceItemIdentifier];
            continue;
        }
        if (item.kind == ToolbarItem::Kind::Space) {
            [delegate->_order addObject:NSToolbarSpaceItemIdentifier];
            continue;
        }

        QAction* action = item.action;
        NSString* identifier = [NSString stringWithFormat:@"item.%d", serial++];
        NSToolbarItem* native = [[[NSToolbarItem alloc] initWithItemIdentifier:identifier] autorelease];

        if (item.kind == ToolbarItem::Kind::Button) {
            native.bordered = YES;
            PGHandler* handler = makeHandler([action](id) { action->trigger(); });
            [delegate->_handlers addObject:handler];
            native.target = handler;
            native.action = @selector(fire:);
            native.autovalidates = NO;
        } else {
            // A real button view gives the menu something to hang from.
            NSButton* button = [[[NSButton alloc] initWithFrame:NSZeroRect] autorelease];
            button.bezelStyle = NSBezelStyleToolbar;
            const bool account = item.kind == ToolbarItem::Kind::Account;
            button.imagePosition = account ? NSImageLeading : NSImageOnly;
            button.title = @"";
            PGHandler* handler = makeHandler([action](id sender) { popUnder(action->menu(), static_cast<NSView*>(sender)); });
            [delegate->_handlers addObject:handler];
            button.target = handler;
            button.action = @selector(fire:);
            [button sendActionOn:NSEventMaskLeftMouseDown];
            native.view = button;
        }

        const auto kind = item.kind;
        auto update = [action, native, kind] {
            NSImage* image = imageFor(action->icon(), 15, 22);
            native.label = plainTitle(action->text());
            native.toolTip = plainToolTip(action);
            native.hidden = !action->isVisible();
            if (kind == ToolbarItem::Kind::Button) {
                native.image = image;
                native.enabled = action->isEnabled();
            } else {
                NSButton* button = static_cast<NSButton*>(native.view);
                button.image = image;
                button.enabled = action->isEnabled();
                [button setAccessibilityLabel:plainTitle(action->text())];
                if (kind == ToolbarItem::Kind::Account) {
                    button.title = plainTitle(action->text());
                    [button sizeToFit];
                }
            }
        };
        update();
        QObject::connect(action, &QAction::changed, window, update);

        delegate->_items[identifier] = native;
        [delegate->_order addObject:identifier];
    }

    NSToolbar* toolbar = [[[NSToolbar alloc] initWithIdentifier:@"PrismGlassMain"] autorelease];
    toolbar.delegate = delegate;
    toolbar.displayMode = NSToolbarDisplayModeIconOnly;
    toolbar.allowsUserCustomization = NO;
    toolbar.autosavesConfiguration = NO;

    NSWindow* native = [reinterpret_cast<NSView*>(window->winId()) window];
    native.toolbar = toolbar;
    native.toolbarStyle = NSWindowToolbarStyleUnified;
    native.titlebarSeparatorStyle = NSTitlebarSeparatorStyleNone;

    QObject::connect(window, &QObject::destroyed, window, [delegate] { [delegate release]; });
}

void popupMenu(QMenu* menu, const QPoint& globalPos)
{
    NSEvent* press = [[NSApp.currentEvent retain] autorelease];
    emit menu->aboutToShow();
    NSMenu* native = menu->toNSMenu();
    const CGFloat screenHeight = NSMaxY(NSScreen.screens.firstObject.frame);
    [native popUpMenuPositioningItem:nil atLocation:NSMakePoint(globalPos.x(), screenHeight - globalPos.y()) inView:nil];

    // Menu tracking swallows the mouse-up. Without it Qt believes the button is still held
    // and ignores the clicks that follow, so hand it the release it is waiting for.
    NSEventType release = NSEventTypeApplicationDefined;
    if (press.type == NSEventTypeRightMouseDown) {
        release = NSEventTypeRightMouseUp;
    } else if (press.type == NSEventTypeLeftMouseDown) {
        release = NSEventTypeLeftMouseUp;  // Control-click
    }
    if (release != NSEventTypeApplicationDefined) {
        NSEvent* event = [NSEvent mouseEventWithType:release
                                            location:press.locationInWindow
                                       modifierFlags:press.modifierFlags
                                           timestamp:NSProcessInfo.processInfo.systemUptime
                                        windowNumber:press.windowNumber
                                             context:nil
                                         eventNumber:press.eventNumber
                                          clickCount:1
                                            pressure:0];
        [NSApp postEvent:event atStart:YES];
    }

    // The chosen action is delivered through the event loop, so let it run first.
    QTimer::singleShot(1000, menu, &QObject::deleteLater);
}

void writeSymbolThemes(const QString& directory)
{
    constexpr int side = 96;
    struct Variant {
        const char* id;
        const char* fallback;
        CGFloat white;
        CGFloat alpha;
    };
    // The plain one is only the sample shown in the Appearance settings.
    for (const Variant& variant : { Variant{ "sfsymbols", "flat", 0.5, 1.0 }, Variant{ "sfsymbols-light", "flat", 0.0, 0.75 }, Variant{ "sfsymbols-dark", "flat_white", 1.0, 0.85 } }) {
        const QString root = directory + "/" + variant.id;
        QDir().mkpath(root + "/symbols");

        QFile index(root + "/index.theme");
        if (!index.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
            continue;
        }
        QTextStream(&index) << "[Icon Theme]\nName=macOS\nInherits=" << variant.fallback
                            << "\nDirectories=symbols\n\n[symbols]\nSize=96\nType=Scalable\nMinSize=8\nMaxSize=256\n";
        index.close();

        for (auto it = symbolTable().cbegin(); it != symbolTable().cend(); ++it) {
            NSImage* art = systemArt(it.key(), side);
            NSImage* symbol = art ? art : symbolImage(it.key(), 64);
            if (!symbol) {
                continue;
            }
            NSColor* color = [NSColor colorWithWhite:variant.white alpha:variant.alpha];
            if (it.key() == "status-bad") {
                color = NSColor.systemRedColor;
            } else if (it.key() == "status-good" || it.key() == "status-running") {
                color = NSColor.systemGreenColor;
            } else if (it.key() == "status-yellow") {
                color = NSColor.systemYellowColor;
            }

            NSBitmapImageRep* bitmap = [[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:nullptr
                                                                                pixelsWide:side
                                                                                pixelsHigh:side
                                                                             bitsPerSample:8
                                                                           samplesPerPixel:4
                                                                                  hasAlpha:YES
                                                                                  isPlanar:NO
                                                                            colorSpaceName:NSDeviceRGBColorSpace
                                                                               bytesPerRow:0
                                                                              bitsPerPixel:0] autorelease];
            NSGraphicsContext* context = [NSGraphicsContext graphicsContextWithBitmapImageRep:bitmap];
            [NSGraphicsContext saveGraphicsState];
            NSGraphicsContext.currentContext = context;
            // Same optical size for every symbol, always centred in the square.
            const NSSize size = symbol.size;
            const CGFloat scale = MIN(1.0, (side - 4) / MAX(size.width, size.height));
            const NSRect target =
                NSMakeRect((side - size.width * scale) / 2, (side - size.height * scale) / 2, size.width * scale, size.height * scale);
            [symbol drawInRect:target];
            if (!art) {
                [color set];
                NSRectFillUsingOperation(NSMakeRect(0, 0, side, side), NSCompositingOperationSourceIn);
            }
            [NSGraphicsContext restoreGraphicsState];

            NSData* png = [bitmap representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
            [png writeToFile:(root + "/symbols/" + it.key() + ".png").toNSString() atomically:YES];
        }
    }
}

}  // namespace MacChrome
