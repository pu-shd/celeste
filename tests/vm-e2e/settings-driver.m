// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Celeste contributors
//
// End-to-end check of the Settings window in the real Celeste app, run only in
// the disposable build VM by tests/vm-e2e/settings-e2e.zsh, which loads this
// library into a test copy of the app with DYLD_INSERT_LIBRARIES. Nothing
// here ships in Celeste.
//
// It works from inside the app: it opens menus with
// -[NSMenu performActionForItemAtIndex:], chooses popup items through their
// menu items, clicks the alert's button with -[NSButton performClick:], and
// delivers a click to the Settings window for the toggle (see Click). Nothing
// goes through the window server and no screen is captured, so it needs no
// Accessibility or Screen Recording permission.
//
// Phase 1 (first launch):
//   - the Setup menu no longer shows General; its window is Telescope >
//     Telescope Settings and SAMP Settings, SwiftUI windows with no tabs,
//     so its Language, Server and empty General pages are gone;
//   - Telescope > Telescope Connection is a SwiftUI window whose interface is
//     chosen with a segmented control, and whose Connect automatically on
//     startup, like Settings > General's, is unavailable while no telescope
//     has connected;
//   - Settings has the Network pane, the language menu and the network
//     controls, and a mirror chosen there is kept after the restart;
//   - File > Print opens the macOS print panel as a sheet with a Celeste section
//     and a preview Celeste draws, and Cancel closes it; the chart written to a
//     PDF has the chart on it; Print Preview, Page Setup and Printer setup are
//     hidden;
//   - Edit > Advanced search opens a floating Find panel, not a modal window;
//     a planet chosen from its filtered list is found and the panel stays
//     open; Object Info opens Object Details, with Center on Object and View
//     Neighbor and no Close button, and is unavailable with no number typed;
//     a catalog number that does not exist is said in the panel, with no
//     alert; the panel closes;
//   - Object Details has its buttons in a bar along the bottom, and View
//     Neighbor opens Neighbor Information without a Close button;
//   - Edit > Find has Command-F and puts the cursor in the chart window's
//     search field; Advanced search has Shift-Command-F;
//   - View > Customize > Toolbar opens the native sheet, which offers the
//     Toolbar Editor's items with Celeste's macOS default bar as the default set;
//     removing a toolbar item changes the main bar;
//   - View > Customize > Extra Tools opens the Extra Tools sheet, which offers
//     the editor's items; an item added to the left bar is there when the sheet
//     opens again;
//   - turning "Adjust the window size to the screen DPI" on or off and
//     choosing Restart in the confirmation quits Celeste.
// Phase 2 (the copy Celeste started again): reports its process and the saved
//   choice; checks that the main bar is a native window toolbar whose buttons
//   run their actions and show their state, without the item removed in phase 1,
//   and that the left bar kept the item added in phase 1; checks that Command-W with Settings in front closes Settings and
//   leaves the charts, and with a chart in front closes that chart; then
//   leaves. The harness checks the rest.
//
// Results are "name<TAB>ok|fail<TAB>detail" lines in $CELESTE_E2E_DIR/phaseN.tsv.

#import <AppKit/AppKit.h>
#import <objc/runtime.h>
#include <unistd.h>

// The menu bar icon's object (ChartStatus.swift).
@protocol CelesteChartStatus
- (BOOL)isShown;
- (BOOL)isPanelShown;
- (NSString *)detailTitle;
- (NSArray<NSString *> *)detailLines;
- (void)togglePanel:(id)sender;
@end

static id<CelesteChartStatus> ChartStatusObject(void) {
    Class status = NSClassFromString(@"CDCChartStatus");
    return status ? (id<CelesteChartStatus>)[status valueForKey:@"shared"] : nil;
}

// The Settings window's own pane selector (CDCSettingsWindow.selectPane:).
@protocol CelesteSettingsPanes
- (void)selectPane:(NSInteger)index;
@end

static NSString *WorkDir;
static NSString *Phase;
static NSMutableString *Results;
static NSTimeInterval Started;

static void Log(NSString *format, ...) {
    va_list args;
    va_start(args, format);
    NSString *line = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);
    NSString *path = [WorkDir stringByAppendingPathComponent:@"driver.log"];
    NSFileHandle *log = [NSFileHandle fileHandleForWritingAtPath:path];
    if (!log) {
        [[NSFileManager defaultManager] createFileAtPath:path contents:nil attributes:nil];
        log = [NSFileHandle fileHandleForWritingAtPath:path];
    }
    [log seekToEndOfFile];
    NSString *stamped = [NSString stringWithFormat:@"%6.1f %@ %@\n",
        [NSDate timeIntervalSinceReferenceDate] - Started, Phase, line];
    [log writeData:[stamped dataUsingEncoding:NSUTF8StringEncoding]];
    [log closeFile];
}

static void Record(NSString *name, BOOL ok, NSString *detail) {
    [Results appendFormat:@"%@\t%@\t%@\n", name, ok ? @"ok" : @"fail",
        [detail stringByReplacingOccurrencesOfString:@"\n" withString:@" "]];
    Log(@"%@ %@ %@", ok ? @"PASS" : @"FAIL", name, detail);
}

/// A check that couldn't run for a reason outside the app, counted apart.
static void Skip(NSString *name, NSString *detail) {
    [Results appendFormat:@"%@\tskip\t%@\n", name,
        [detail stringByReplacingOccurrencesOfString:@"\n" withString:@" "]];
    Log(@"SKIP %@ %@", name, detail);
}

static void Finish(void) {
    NSString *path = [WorkDir stringByAppendingPathComponent:
        [NSString stringWithFormat:@"%@.tsv", Phase]];
    [Results writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:nil];
}

static void After(NSTimeInterval seconds, void (^block)(void)) {
    // Common modes, so steps still run while a modal dialog is open.
    NSTimer *timer = [NSTimer timerWithTimeInterval:seconds repeats:NO block:^(NSTimer *t) {
        (void)t;
        block();
    }];
    [[NSRunLoop mainRunLoop] addTimer:timer forMode:NSRunLoopCommonModes];
}

static NSString *Plain(NSString *title) {
    // An accelerator ampersand goes; "Date, Time, & Calendar" keeps its own.
    NSString *text = [title stringByReplacingOccurrencesOfString:@"&(?=\\S)" withString:@""
        options:NSRegularExpressionSearch range:NSMakeRange(0, title.length)];
    text = [text stringByReplacingOccurrencesOfString:@"…" withString:@""];
    text = [text stringByReplacingOccurrencesOfString:@"..." withString:@""];
    return [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
}

/// Performs the item titled title in menu or, failing that, in one of its
/// submenus.
static BOOL OpenMenuItemIn(NSMenu *menu, NSString *path, NSString *title) {
    [menu update];
    for (NSInteger i = 0; i < menu.numberOfItems; i++) {
        NSMenuItem *item = [menu itemAtIndex:i];
        if ([Plain(item.title) isEqualToString:title]) {
            Log(@"open menu %@ > %@", path, Plain(item.title));
            [menu performActionForItemAtIndex:i];
            return YES;
        }
    }
    for (NSMenuItem *item in menu.itemArray) {
        if (item.submenu &&
            OpenMenuItemIn(item.submenu,
                [NSString stringWithFormat:@"%@ > %@", path, Plain(item.title)], title))
            return YES;
    }
    return NO;
}

/// The menu item titled Title in the top-level menu titled Menu (any, if nil),
/// or in one of its submenus.
static BOOL OpenMenuItem(NSString *menuTitle, NSString *title) {
    for (NSMenuItem *top in NSApp.mainMenu.itemArray) {
        NSMenu *menu = top.submenu;
        if (!menu) continue;
        if (menuTitle && ![Plain(top.title) isEqualToString:menuTitle] &&
            ![Plain(menu.title) isEqualToString:menuTitle])
            continue;
        if (OpenMenuItemIn(menu, Plain(top.title), title)) return YES;
    }
    return NO;
}

/// View's item whose plain title, in lower case, begins with prefix.
static NSMenuItem *ViewItem(NSString *prefix) {
    for (NSMenuItem *top in NSApp.mainMenu.itemArray) {
        if (![Plain(top.title) isEqualToString:@"View"]) continue;
        [top.submenu update];
        for (NSMenuItem *item in top.submenu.itemArray)
            if (!item.isHidden && [[Plain(item.title) lowercaseString] hasPrefix:prefix])
                return item;
    }
    return nil;
}

static void Views(NSView *view, NSMutableArray *found, Class kind) {
    if ([view isKindOfClass:kind]) [found addObject:view];
    for (NSView *child in view.subviews) Views(child, found, kind);
}

static NSArray *ViewsOf(NSWindow *window, Class kind) {
    NSMutableArray *found = [NSMutableArray array];
    if (window.contentView) Views(window.contentView.superview ?: window.contentView, found, kind);
    return found;
}

/// Writes the view tree under view to driver.log, for diagnosis.
static void DumpViews(NSView *view, int depth) {
    if (depth > 30) return;
    NSString *text = @"";
    if ([view isKindOfClass:[NSPopUpButton class]])
        text = [[(NSPopUpButton *)view itemTitles] componentsJoinedByString:@"|"];
    else if ([view isKindOfClass:[NSButton class]]) text = [(NSButton *)view title];
    else if ([view isKindOfClass:[NSTextField class]]) text = [(NSTextField *)view stringValue];
    Log(@"%*s%@ \"%@\"", depth * 2, "", NSStringFromClass(view.class), text);
    for (NSView *child in view.subviews) DumpViews(child, depth + 1);
}

// SwiftUI on macOS draws Picker, Toggle and TextField with AppKit controls
// (NSPopUpButton, NSButton checkboxes, NSTextField). Its accessibility tree
// is built only for an assistive app, so the driver finds the controls by
// their content instead of their accessibility identifiers.

/// The popup button whose menu has an item titled item.
static NSPopUpButton *Popup(NSWindow *window, NSString *item) {
    for (NSPopUpButton *popup in ViewsOf(window, [NSPopUpButton class]))
        if ([popup indexOfItemWithTitle:item] >= 0) return popup;
    return nil;
}

static NSArray *Checkboxes(NSWindow *window) {
    NSMutableArray *found = [NSMutableArray array];
    for (NSButton *button in ViewsOf(window, [NSButton class]))
        // SwiftUI's Toggle checkbox; plain buttons are NSButton itself.
        if ([NSStringFromClass(button.class) containsString:@"FocusRingNSButton"])
            [found addObject:button];
    return found;
}

static NSTextField *Field(NSWindow *window, NSString *value) {
    for (NSTextField *field in ViewsOf(window, [NSTextField class]))
        if (field.isEditable && [field.stringValue isEqualToString:value]) return field;
    return nil;
}

/// Clicks view as the mouse would, in-process only: the events go to the
/// window's own -sendEvent: and Celeste's event queue, never to the window
/// server. SwiftUI's Toggle checkbox has no target or action, and neither
/// -performClick: nor -accessibilityPerformPress reaches its binding; a click
/// dispatched through the window does.
static void Click(NSWindow *window, NSView *view) {
    NSPoint centre = [view convertPoint:NSMakePoint(NSMidX(view.bounds), NSMidY(view.bounds))
                                 toView:nil];
    NSEvent * (^mouse)(NSEventType) = ^(NSEventType type) {
        return [NSEvent mouseEventWithType:type location:centre modifierFlags:0
                                 timestamp:NSProcessInfo.processInfo.systemUptime
                              windowNumber:window.windowNumber context:nil eventNumber:0
                                clickCount:1 pressure:type == NSEventTypeLeftMouseDown ? 1 : 0];
    };
    // The button tracks the press until the up event, so queue that first.
    [NSApp postEvent:mouse(NSEventTypeLeftMouseUp) atStart:NO];
    [window sendEvent:mouse(NSEventTypeLeftMouseDown)];
}

/// Chooses item in popup as a click on that menu item would; SwiftUI puts
/// its action on each menu item, not on the popup button.
static void Choose(NSPopUpButton *popup, NSInteger index) {
    [popup selectItemAtIndex:index];
    [popup.menu performActionForItemAtIndex:index];
}

static NSWindow *SettingsWindow(void) {
    for (NSWindow *window in NSApp.windows)
        if ([NSStringFromClass(window.class) containsString:@"SettingsWindow"]) return window;
    return nil;
}

static NSButton *Button(NSWindow *window, NSString *title) {
    for (NSButton *button in ViewsOf(window, [NSButton class]))
        if ([Plain(button.title) isEqualToString:title]) return button;
    return nil;
}

/// Clicks a button the way the mouse does: a mouse down and a mouse up queued on
/// the app, so they pass through its event loop. performClick: would skip the
/// path that kept the Customize Toolbar sheet's Done button from responding.
static void MouseClick(NSButton *button) {
    NSWindow *window = button.window;
    NSPoint point = [button convertPoint:NSMakePoint(NSMidX(button.bounds), NSMidY(button.bounds))
                                  toView:nil];
    for (NSNumber *type in @[ @(NSEventTypeLeftMouseDown), @(NSEventTypeLeftMouseUp) ])
        [NSApp postEvent:[NSEvent mouseEventWithType:(NSEventType)type.integerValue
                                            location:point
                                       modifierFlags:0
                                           timestamp:NSProcessInfo.processInfo.systemUptime
                                        windowNumber:window.windowNumber
                                             context:nil
                                         eventNumber:0
                                          clickCount:1
                                            pressure:1]
                 atStart:NO];
}

/// The confirmation's window: a sheet on Settings, or else any alert window.
static NSWindow *Confirmation(NSWindow *settings) {
    if (settings.attachedSheet) return settings.attachedSheet;
    for (NSWindow *window in NSApp.windows)
        if (window.isVisible && window != settings && Button(window, @"Restart")) return window;
    return nil;
}

static NSString *WindowList(void) {
    NSMutableArray *names = [NSMutableArray array];
    for (NSWindow *window in NSApp.windows)
        if (window.isVisible)
            [names addObject:[NSString stringWithFormat:@"%@ \"%@\"",
                NSStringFromClass(window.class), window.title]];
    return [names componentsJoinedByString:@", "];
}

static void WhenReady(int tries, void (^next)(void)) {
    // Celeste is ready once its menus exist and a chart window shows.
    BOOL menus = NSApp.mainMenu.numberOfItems > 3;
    BOOL window = NO;
    for (NSWindow *w in NSApp.windows)
        if (w.isVisible && !w.sheet && ![w isKindOfClass:[NSPanel class]]) window = YES;
    if ((menus && window) || tries <= 0) {
        Log(@"ready=%d windows: %@", menus && window, WindowList());
        After(3, next);
    } else {
        After(1, ^{ WhenReady(tries - 1, next); });
    }
}

/// Setup > General, shown or hidden, or nil.
static NSMenuItem *SetupGeneralItem(void) {
    for (NSMenuItem *top in NSApp.mainMenu.itemArray)
        if ([Plain(top.title) isEqualToString:@"Setup"])
            for (NSMenuItem *item in top.submenu.itemArray)
                if ([Plain(item.title) isEqualToString:@"General"]) return item;
    return nil;
}

static void SaveWindowImage(NSWindow *window, NSString *name);

/// The visible button titled title in window, or nil; hidden ones do not count.
static NSButton *ShownButton(NSWindow *window, NSString *title) {
    for (NSButton *button in ViewsOf(window, [NSButton class]))
        if ([Plain(button.title) isEqualToString:title] && !button.isHiddenOrHasHiddenAncestor)
            return button;
    return nil;
}

/// The names of the OK, Apply, Cancel and Close buttons window shows.
static NSString *DialogButtons(NSWindow *window) {
    NSMutableArray *shown = [NSMutableArray array];
    for (NSString *title in @[ @"OK", @"Apply", @"Cancel", @"Close" ])
        if (ShownButton(window, title)) [shown addObject:title];
    return [shown componentsJoinedByString:@", "];
}

/// The first front window titled title that is not a chart.
static NSWindow *ModalTitled(NSString *title) {
    for (NSWindow *window in NSApp.windows)
        if (window.isVisible && [Plain(window.title) isEqualToString:title]) return window;
    return nil;
}

/// The chart window's content as PNG bytes, drawn in-process.
static NSData *ChartImage(void) {
    for (NSWindow *window in NSApp.windows)
        if (window.isVisible && window.toolbar && [window.toolbar.identifier hasPrefix:@"CelesteMainBar"]) {
            NSView *view = window.contentView;
            NSBitmapImageRep *rep = [view bitmapImageRepForCachingDisplayInRect:view.bounds];
            [view cacheDisplayInRect:view.bounds toBitmapImageRep:rep];
            return [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
        }
    return nil;
}

/// The sidebar of a Setup window laid out as one (Display), or nil.
static NSTableView *Sidebar(NSWindow *window) {
    return ViewsOf(window, [NSTableView class]).firstObject;
}

/// Shows section index of window's sidebar, as a click on it does: SwiftUI
/// reads the choice from the table's selection notice.
static void ShowSection(NSWindow *window, NSInteger index) {
    NSTableView *sidebar = Sidebar(window);
    if (!sidebar || index >= sidebar.numberOfRows) return;
    [sidebar selectRowIndexes:[NSIndexSet indexSetWithIndex:index] byExtendingSelection:NO];
    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSTableViewSelectionDidChangeNotification
                      object:sidebar];
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.3]];
    [window.contentView layoutSubtreeIfNeeded];
    [window displayIfNeeded];
}

/// The checkbox titled title on any tab or sidebar section of window;
/// shows the tab or section that holds it.
static NSButton *CheckboxOnTabs(NSWindow *window, NSString *title) {
    NSButton *found = ShownButton(window, title);
    for (NSTabView *tabs in ViewsOf(window, [NSTabView class])) {
        for (NSTabViewItem *item in tabs.tabViewItems) {
            if (found) return found;
            [tabs selectTabViewItem:item];
            [window displayIfNeeded];
            found = ShownButton(window, title);
        }
    }
    NSInteger sections = Sidebar(window).numberOfRows;
    for (NSInteger index = 0; !found && index < sections; index++) {
        ShowSection(window, index);
        found = ShownButton(window, title);
    }
    return found;
}

/// A key press delivered in-process as AppKit delivers it.
static void PressKey(NSString *characters, unsigned short keyCode, NSEventModifierFlags flags) {
    NSWindow *key = NSApp.keyWindow ?: NSApp.modalWindow;
    NSEvent *event = [NSEvent keyEventWithType:NSEventTypeKeyDown location:NSZeroPoint
        modifierFlags:flags timestamp:[[NSProcessInfo processInfo] systemUptime]
        windowNumber:key.windowNumber context:nil characters:characters
        charactersIgnoringModifiers:characters isARepeat:NO keyCode:keyCode];
    Log(@"key %u with \"%@\" in front", keyCode, key.title);
    [NSApp sendEvent:event];
}

/// Queues a key press, as typing does, for the key or modal window.
static void PostKey(NSString *characters, unsigned short keyCode, NSEventModifierFlags flags) {
    NSWindow *key = NSApp.keyWindow ?: NSApp.modalWindow;
    NSEvent *event = [NSEvent keyEventWithType:NSEventTypeKeyDown location:NSZeroPoint
        modifierFlags:flags timestamp:[[NSProcessInfo processInfo] systemUptime]
        windowNumber:key.windowNumber context:nil characters:characters
        charactersIgnoringModifiers:characters isARepeat:NO keyCode:keyCode];
    Log(@"queued key %u with \"%@\" in front", keyCode, key.title);
    [NSApp postEvent:event atStart:NO];
}

/// The segmented control in window whose segments are labelled labels.
static NSSegmentedControl *Segments(NSWindow *window, NSArray<NSString *> *labels) {
    for (NSSegmentedControl *control in ViewsOf(window, [NSSegmentedControl class])) {
        NSMutableArray *found = [NSMutableArray array];
        for (NSInteger i = 0; i < control.segmentCount; i++)
            [found addObject:[control labelForSegment:i] ?: @""];
        if ([found isEqualToArray:labels]) return control;
    }
    return nil;
}

/// Chooses segment in control as a click does: SwiftUI reads the choice in
/// the control's action.
static void ChooseSegment(NSSegmentedControl *control, NSInteger segment) {
    control.selectedSegment = segment;
    [NSApp sendAction:control.action to:control.target from:control];
}

/// Setup > General is hidden on macOS. Its telescope page is a SwiftUI
/// window over the hidden Lazarus page, with no tabs: Telescope > Telescope
/// Settings; its SAMP page is in Settings > Sharing (CheckDataSettings).
/// Choosing Manual mount shows the knob settings, the page's own rule; it is
/// turned back. The window is kept as a picture, and Escape closes it.
static void CheckTelescopeSettings(void (^next)(void)) {
    After(3, ^{
        NSWindow *window = ModalTitled(@"Telescope Settings");
        BOOL hosted = NO;
        for (NSView *view in window ? ViewsOf(window, [NSView class]) : @[])
            if ([NSStringFromClass(view.class) containsString:@"NSHostingView"]) hosted = YES;
        NSInteger tabs = window ? ViewsOf(window, [NSTabView class]).count : -1;
        NSSegmentedControl *select =
            window ? Segments(window, @[ @"ASCOM, Alpaca, INDI", @"Manual mount" ]) : nil;
        Record(@"setup.telescope.native", hosted && tabs == 0 && select,
            window ? [NSString stringWithFormat:@"hosting %@, %ld tab views, interface %@",
                         hosted ? @"yes" : @"no", (long)tabs, select ? @"shown" : @"missing"]
                   : WindowList());
        if (window) SaveWindowImage(window, @"telescope.png");
        NSInteger was = select.selectedSegment;
        if (select) ChooseSegment(select, 1);
        After(1.5, ^{
            [window.contentView layoutSubtreeIfNeeded];
            NSButton *knob = window ? ShownButton(window, @"Reverse RA knob") : nil;
            if (window) SaveWindowImage(window, @"telescope-manual.png");
            NSSegmentedControl *again =
                Segments(window, @[ @"ASCOM, Alpaca, INDI", @"Manual mount" ]);
            if (again && was != 1) ChooseSegment(again, was < 0 ? 0 : was);
            Record(@"setup.telescope.manual", knob != nil,
                knob ? @"knob settings shown" : @"no knob settings");
            After(1.5, ^{
                if (window) PostKey(@"\x1b", 53, 0);
                After(1.5, ^{
                    Record(@"setup.telescope.escape_closes",
                        window && !ModalTitled(@"Telescope Settings"), WindowList());
                    if (window.isVisible) [window performClose:nil];
                });
            });
        });
    });
    After(0.5, ^{
        NSMenuItem *general = SetupGeneralItem();
        Record(@"setup.general.menu_hidden", general == nil || general.hidden,
            general ? (general.hidden ? @"hidden" : @"shown") : @"absent");
        if (!OpenMenuItem(nil, @"Telescope Settings"))
            Record(@"setup.telescope.native", NO, @"no menu item");
        // SAMP Settings opens Settings > Sharing: CheckDataSettings.
        After(2, next);
    });
}

/// Telescope > Telescope Connection is a SwiftUI window over the hidden
/// Lazarus form. Its interface is chosen with a segmented control; Alpaca
/// shows Discover. A telescope that never connected cannot connect at
/// startup, so the option is there but unavailable. Escape closes the window
/// while no mount is connected.
static void CheckTelescopeConnection(void (^next)(void)) {
    NSArray *interfaces = @[ @"ASCOM Alpaca", @"INDI" ];
    if (!OpenMenuItem(nil, @"Telescope Connection"))
        Record(@"setup.telescope_connection.native", NO, @"no menu item");
    After(3, ^{
        NSWindow *window = ModalTitled(@"Telescope Connection");
        BOOL hosted = NO;
        for (NSView *view in window ? ViewsOf(window, [NSView class]) : @[])
            if ([NSStringFromClass(view.class) containsString:@"NSHostingView"]) hosted = YES;
        NSSegmentedControl *select = window ? Segments(window, interfaces) : nil;
        NSButton *connect = window ? ShownButton(window, @"Connect") : nil;
        Record(@"setup.telescope_connection.native", hosted && select && connect,
            window ? [NSString stringWithFormat:@"hosting %@, interface %@, connect %@",
                         hosted ? @"yes" : @"no", select ? @"shown" : @"missing",
                         connect ? @"shown" : @"missing"]
                   : WindowList());
        NSButton *autoconnect =
            window ? ShownButton(window, @"Connect automatically on startup") : nil;
        Record(@"setup.telescope_connection.autoconnect_unavailable",
            autoconnect && !autoconnect.enabled && autoconnect.state == NSControlStateValueOff,
            autoconnect ? [NSString stringWithFormat:@"enabled %d, state %ld",
                              autoconnect.enabled, (long)autoconnect.state]
                        : @"no option");
        if (window) SaveWindowImage(window, @"telescope-connection.png");
        NSInteger was = select.selectedSegment;
        if (select) ChooseSegment(select, 0);
        After(1.5, ^{
            [window.contentView layoutSubtreeIfNeeded];
            NSButton *discover = window ? ShownButton(window, @"Discover") : nil;
            if (window) SaveWindowImage(window, @"telescope-connection-alpaca.png");
            Record(@"setup.telescope_connection.alpaca", discover != nil,
                discover ? @"Discover shown" : @"no Discover");
            NSSegmentedControl *again = window ? Segments(window, interfaces) : nil;
            if (again && was >= 0 && was != 0) ChooseSegment(again, was);
            // Command-W and the close button close this window; Escape is
            // not kept as a close key for new windows.
            After(1.5, ^{
                // Back on the shorter page, the layout fills the window at its
                // own height rather than sitting centred at the old one.
                NSView *hosting = nil;
                for (NSView *view in window ? ViewsOf(window, [NSView class]) : @[])
                    if ([NSStringFromClass([view class]) containsString:@"NSHostingView"]) {
                        hosting = view;
                        break;
                    }
                CGFloat fitting = hosting ? hosting.fittingSize.height : 0;
                BOOL fills = hosting && hosting.superview &&
                    fabs(hosting.frame.size.height - hosting.superview.bounds.size.height) <= 1 &&
                    fabs(hosting.frame.size.height - fitting) <= 1;
                Record(@"setup.telescope_connection.fits", fills,
                    [NSString stringWithFormat:@"view %.0f, holder %.0f, fitting %.0f",
                        hosting.frame.size.height, hosting.superview.bounds.size.height, fitting]);
                if (window) SaveWindowImage(window, @"telescope-connection-indi.png");
                if (window.isVisible) [window performClose:nil];
                After(1, next);
            });
        });
    });
}

/// Setup > Observatory is a SwiftUI form in two tabs over the hidden Lazarus
/// page. Turning the latitude to the other hemisphere redraws the chart while
/// the window is open; it is turned back, and Escape closes the window.
static void CheckObservatory(void (^next)(void)) {
    After(3, ^{
        NSWindow *window = ModalTitled(@"Observatory");
        BOOL hosted = NO;
        for (NSView *view in window ? ViewsOf(window, [NSView class]) : @[])
            if ([NSStringFromClass(view.class) containsString:@"NSHostingView"]) hosted = YES;
        NSMutableArray *tabs = [NSMutableArray array];
        for (NSTabView *tabView in window ? ViewsOf(window, [NSTabView class]) : @[])
            for (NSTabViewItem *item in tabView.tabViewItems)
                if (item.label.length) [tabs addObject:Plain(item.label)];
        NSSegmentedControl *hemisphere = window ? Segments(window, @[ @"N", @"S" ]) : nil;
        Record(@"setup.observatory.native", hosted && tabs.count == 2 && hemisphere,
            [NSString stringWithFormat:@"hosting %@, tabs %@, N/S %@", hosted ? @"yes" : @"no",
                [tabs componentsJoinedByString:@"/"], hemisphere ? @"shown" : @"missing"]);
        NSInteger was = hemisphere.selectedSegment;
        NSData *before = ChartImage();
        if (hemisphere) ChooseSegment(hemisphere, 1 - was);
        After(2.5, ^{
            NSData *after = ChartImage();
            Record(@"setup.observatory.live_apply",
                hemisphere && hemisphere.selectedSegment == 1 - was && before && after &&
                    ![before isEqualToData:after],
                [NSString stringWithFormat:@"segment %ld -> %ld, chart %@", (long)was,
                    (long)hemisphere.selectedSegment,
                    [before isEqualToData:after] ? @"unchanged" : @"redrawn"]);
            if (hemisphere) ChooseSegment(Segments(window, @[ @"N", @"S" ]), was);
            After(2.5, ^{
                // Kept with the run's results to review the layout, once the
                // map has been drawn.
                if (window) SaveWindowImage(window, @"observatory.png");
                NSTabView *pages = window ? ViewsOf(window, [NSTabView class]).firstObject : nil;
                if (pages.numberOfTabViewItems > 1) {
                    [pages selectTabViewItemAtIndex:1];
                    [window.contentView layoutSubtreeIfNeeded];
                    [window displayIfNeeded];
                    SaveWindowImage(window, @"observatory-horizon.png");
                }
                if (window) PostKey(@"\x1b", 53, 0);
                After(1.5, ^{
                    Record(@"setup.observatory.escape_closes",
                        window && !ModalTitled(@"Observatory"), WindowList());
                    if (window.isVisible) [window performClose:nil];
                });
            });
        });
    });
    if (!OpenMenuItem(@"Chart", @"Observatory"))
        Record(@"setup.observatory.native", NO, @"no menu item");
    After(1, next);
}

/// Setup > Chart, coordinates is Chart Features on macOS: a SwiftUI window in
/// six tabs over the hidden Lazarus page. Show the compass rose, on the Grid spacing tab,
/// redraws the chart while the window is open; it is turned back, each tab is
/// kept as a picture to review the layout, and Escape closes the window.
static void CheckChartFeatures(void (^next)(void)) {
    After(3, ^{
        NSWindow *window = ModalTitled(@"Chart Features");
        BOOL hosted = NO;
        for (NSView *view in window ? ViewsOf(window, [NSView class]) : @[])
            if ([NSStringFromClass(view.class) containsString:@"NSHostingView"]) hosted = YES;
        NSTabView *pages = window ? ViewsOf(window, [NSTabView class]).firstObject : nil;
        NSMutableArray *tabs = [NSMutableArray array];
        for (NSTabViewItem *item in pages.tabViewItems)
            if (item.label.length) [tabs addObject:Plain(item.label)];
        Record(@"setup.chart.native",
            hosted && tabs.count == 6 && [tabs.firstObject isEqual:@"Coordinates"],
            window ? [NSString stringWithFormat:@"hosting %@, tabs %@", hosted ? @"yes" : @"no",
                         [tabs componentsJoinedByString:@"/"]]
                   : WindowList());
        NSButton *rose = window ? CheckboxOnTabs(window, @"Show the compass rose") : nil;
        NSControlStateValue was = rose.state;
        NSData *before = ChartImage();
        [rose performClick:nil];
        After(2.5, ^{
            NSData *after = ChartImage();
            NSButton *now = window ? CheckboxOnTabs(window, @"Show the compass rose") : nil;
            Record(@"setup.chart.live_apply",
                rose && now.state != was && before && after && ![before isEqualToData:after],
                [NSString stringWithFormat:@"compass rose %@, chart %@",
                    rose ? (now.state == was ? @"unchanged" : @"toggled") : @"missing",
                    [before isEqualToData:after] ? @"unchanged" : @"redrawn"]);
            [now performClick:nil];
            After(2.5, ^{
                for (NSInteger i = 0; i < pages.numberOfTabViewItems; i++) {
                    [pages selectTabViewItemAtIndex:i];
                    [window.contentView layoutSubtreeIfNeeded];
                    [window displayIfNeeded];
                    SaveWindowImage(window, [NSString stringWithFormat:@"chart-%ld.png", (long)i + 1]);
                }
                if (window) PostKey(@"\x1b", 53, 0);
                After(1.5, ^{
                    Record(@"setup.chart.escape_closes",
                        window && !ModalTitled(@"Chart Features"), WindowList());
                    if (window.isVisible) [window performClose:nil];
                });
            });
        });
    });
    if (!OpenMenuItem(@"Chart", @"Chart Features"))
        Record(@"setup.chart.native", NO, @"no menu item");
    After(1, next);
}

/// Keeps the chart window as a picture with the run's results.
static void SaveChartImage(NSString *name) {
    for (NSWindow *window in NSApp.windows)
        if (window.isVisible && window.toolbar &&
            [window.toolbar.identifier hasPrefix:@"CelesteMainBar"]) {
            SaveWindowImage(window, name);
            return;
        }
}

/// The pop-up whose items are titles, in order, in window.
static NSPopUpButton *PopupWithItems(NSWindow *window, NSArray<NSString *> *titles) {
    for (NSPopUpButton *popup in ViewsOf(window, [NSPopUpButton class]))
        if ([popup.itemTitles isEqualToArray:titles]) return popup;
    return nil;
}

/// Chooses item in popup as a click does. A SwiftUI pop-up reads the
/// choice from the menu item's own action, not the button's.
static void ChooseItem(NSPopUpButton *popup, NSString *item) {
    NSInteger index = [popup indexOfItemWithTitle:item];
    if (index < 0) return;
    [popup selectItemAtIndex:index];
    NSMenuItem *chosen = [popup itemAtIndex:index];
    if (chosen.action)
        [popup.menu performActionForItemAtIndex:index];
    else
        [NSApp sendAction:popup.action to:popup.target from:popup];
}

/// Chart > Catalog is a SwiftUI window in three tabs over the hidden Lazarus
/// page; Other software and Obsolete stars are left out. Turning the star
/// catalog Gaia - Hipparcos off redraws the chart while the window is open;
/// it is turned back on, each tab is kept as a picture, and Escape closes it.
static void CheckCatalog(void (^next)(void)) {
    After(3, ^{
        NSWindow *window = ModalTitled(@"Catalog");
        BOOL hosted = NO;
        for (NSView *view in window ? ViewsOf(window, [NSView class]) : @[])
            if ([NSStringFromClass(view.class) containsString:@"NSHostingView"]) hosted = YES;
        NSTabView *pages = window ? ViewsOf(window, [NSTabView class]).firstObject : nil;
        NSMutableArray *tabs = [NSMutableArray array];
        for (NSTabViewItem *item in pages.tabViewItems)
            if (item.label.length) [tabs addObject:Plain(item.label)];
        NSSegmentedControl *kinds = nil;
        for (NSSegmentedControl *control in window ? ViewsOf(window, [NSSegmentedControl class]) : @[])
            if (control.segmentCount == 5) kinds = control;
        Record(@"setup.catalog.native",
            hosted && [tabs isEqualToArray:@[ @"Catalog", @"VO Catalog", @"User defined objects" ]] &&
                kinds,
            window ? [NSString stringWithFormat:@"hosting %@, tabs %@, kinds %@",
                         hosted ? @"yes" : @"no", [tabs componentsJoinedByString:@"/"],
                         kinds ? @"shown" : @"missing"]
                   : WindowList());
        if (window) SaveWindowImage(window, @"catalog-stars.png");
        // The first on/off pop-up of the Stars list is Gaia - Hipparcos.
        NSPopUpButton *gaia = window ? PopupWithItems(window, @[ @"Enabled", @"Disabled" ]) : nil;
        NSString *was = gaia.titleOfSelectedItem;
        NSData *before = ChartImage();
        SaveChartImage(@"catalog-chart-before.png");
        if (gaia) ChooseItem(gaia, [was isEqualToString:@"Enabled"] ? @"Disabled" : @"Enabled");
        After(5, ^{
            {
                NSData *after = ChartImage();
                SaveChartImage(@"catalog-chart-after.png");
                NSPopUpButton *now = PopupWithItems(window, @[ @"Enabled", @"Disabled" ]);
                Record(@"setup.catalog.live_apply",
                    gaia && ![now.titleOfSelectedItem isEqualToString:was] && before && after &&
                        ![before isEqualToData:after],
                    [NSString stringWithFormat:@"Gaia - Hipparcos %@ -> %@, chart %@",
                        was ?: @"missing", now.titleOfSelectedItem ?: @"missing",
                        [before isEqualToData:after] ? @"unchanged" : @"redrawn"]);
                if (now && was) ChooseItem(now, was);
                After(2.5, ^{
                    for (NSInteger i = 1; i < pages.numberOfTabViewItems; i++) {
                        [pages selectTabViewItemAtIndex:i];
                        [window.contentView layoutSubtreeIfNeeded];
                        [window displayIfNeeded];
                        SaveWindowImage(window,
                            [NSString stringWithFormat:@"catalog-%ld.png", (long)i + 1]);
                    }
                    if (window) PostKey(@"\x1b", 53, 0);
                    After(1.5, ^{
                        Record(@"setup.catalog.escape_closes",
                            window && !ModalTitled(@"Catalog"), WindowList());
                        if (window.isVisible) [window performClose:nil];
                    });
                });
            }
        });
    });
    if (!OpenMenuItem(@"Chart", @"Catalog"))
        Record(@"setup.catalog.native", NO, @"no menu item");
    After(1, next);
}

/// The control in window whose identifier is identifier, as Setup's AppKit
/// buttons carry, after the window lays out what it shows.
static NSView *Identified(NSWindow *window, NSString *identifier) {
    [window.contentView layoutSubtreeIfNeeded];
    [window displayIfNeeded];
    for (NSView *view in ViewsOf(window, [NSView class]))
        if ([view.identifier isEqualToString:identifier]) return view;
    return nil;
}

/// Shows tab index of window's tab view and keeps it as a picture.
static void SaveTab(NSWindow *window, NSTabView *pages, NSInteger index, NSString *name) {
    if (index >= pages.numberOfTabViewItems) return;
    [pages selectTabViewItemAtIndex:index];
    [window.contentView layoutSubtreeIfNeeded];
    [window displayIfNeeded];
    SaveWindowImage(window, name);
}

/// Chart > Solar System is a SwiftUI window in five tabs over the hidden
/// Lazarus page. Turning off Show Planet on the Chart redraws the chart
/// while the window is open (Jupiter and Mars are in view); it is turned
/// back. The Asteroid tab's segmented control turns the page's own tabs:
/// Prepare Monthly Data shows Compute. Each tab is kept as a picture, and
/// Escape closes the window.
static void CheckSolarSystem(void (^next)(void)) {
    After(3, ^{
        NSWindow *window = ModalTitled(@"Solar System");
        BOOL hosted = NO;
        for (NSView *view in window ? ViewsOf(window, [NSView class]) : @[])
            if ([NSStringFromClass(view.class) containsString:@"NSHostingView"]) hosted = YES;
        NSTabView *pages = window ? ViewsOf(window, [NSTabView class]).firstObject : nil;
        NSMutableArray *tabs = [NSMutableArray array];
        for (NSTabViewItem *item in pages.tabViewItems)
            if (item.label.length) [tabs addObject:Plain(item.label)];
        Record(@"setup.solsys.native",
            hosted && [tabs isEqualToArray:@[ @"Solar System", @"Planet", @"Comet", @"Asteroid",
                @"SPICE ephemeris" ]],
            window ? [NSString stringWithFormat:@"hosting %@, tabs %@", hosted ? @"yes" : @"no",
                         [tabs componentsJoinedByString:@"/"]]
                   : WindowList());
        if (window) SaveTab(window, pages, 0, @"solsys-1.png");
        if (pages.numberOfTabViewItems > 1) [pages selectTabViewItemAtIndex:1];
        NSButton *planets = window ? (NSButton *)Identified(window, @"setup.PlanetBox") : nil;
        NSControlStateValue was = planets.state;
        NSData *before = ChartImage();
        [planets performClick:nil];
        After(2.5, ^{
            NSData *after = ChartImage();
            NSButton *now = (NSButton *)Identified(window, @"setup.PlanetBox");
            Record(@"setup.solsys.live_apply",
                planets && now.state != was && before && after && ![before isEqualToData:after],
                [NSString stringWithFormat:@"Show Planet %@, chart %@",
                    planets ? (now.state == was ? @"unchanged" : @"toggled") : @"missing",
                    [before isEqualToData:after] ? @"unchanged" : @"redrawn"]);
            [now performClick:nil];
            After(2.5, ^{
                SaveTab(window, pages, 1, @"solsys-2.png");
                SaveTab(window, pages, 2, @"solsys-3.png");
                SaveTab(window, pages, 3, @"solsys-4.png");
                NSSegmentedControl *kinds = nil;
                for (NSSegmentedControl *control in ViewsOf(window, [NSSegmentedControl class]))
                    if (control.segmentCount == 4) kinds = control;
                if (kinds) ChooseSegment(kinds, 2);
                After(1.5, ^{
                    NSView *compute = Identified(window, @"setup.AstCompute");
                    Record(@"setup.solsys.subtabs", kinds && compute,
                        [NSString stringWithFormat:@"asteroid tabs %@, Compute %@",
                            kinds ? @"shown" : @"missing", compute ? @"shown" : @"missing"]);
                    if (window) SaveWindowImage(window, @"solsys-4-prepare.png");
                    for (NSSegmentedControl *control in ViewsOf(window, [NSSegmentedControl class]))
                        if (control.segmentCount == 4) ChooseSegment(control, 0);
                    SaveTab(window, pages, 4, @"solsys-5.png");
                    [pages selectTabViewItemAtIndex:0];
                    if (window) PostKey(@"\x1b", 53, 0);
                    After(1.5, ^{
                        Record(@"setup.solsys.escape_closes",
                            window && !ModalTitled(@"Solar System"), WindowList());
                        if (window.isVisible) [window performClose:nil];
                    });
                });
            });
        });
    });
    if (!OpenMenuItem(@"Chart", @"Solar System"))
        Record(@"setup.solsys.native", NO, @"no menu item");
    After(1, next);
}

/// Chart > Pictures is a SwiftUI window in four tabs over the hidden Lazarus
/// page. The archive tab lists
/// the page's ten folder rows, and its "Adjust the visualisation scale"
/// button turns the page, and so the window, to Background. Each tab is kept
/// as a picture, and Escape closes the window.
static void CheckPictures(void (^next)(void)) {
    After(3, ^{
        NSWindow *window = ModalTitled(@"Pictures");
        BOOL hosted = NO;
        for (NSView *view in window ? ViewsOf(window, [NSView class]) : @[])
            if ([NSStringFromClass(view.class) containsString:@"NSHostingView"]) hosted = YES;
        NSTabView *pages = window ? ViewsOf(window, [NSTabView class]).firstObject : nil;
        NSMutableArray *tabs = [NSMutableArray array];
        for (NSTabViewItem *item in pages.tabViewItems)
            if (item.label.length) [tabs addObject:Plain(item.label)];
        Record(@"setup.pictures.native",
            hosted && [tabs isEqualToArray:@[ @"DSO Catalog pictures", @"Background",
                @"DSS RealSky", @"Image archive" ]],
            window ? [NSString stringWithFormat:@"hosting %@, tabs %@", hosted ? @"yes" : @"no",
                         [tabs componentsJoinedByString:@"/"]]
                   : WindowList());
        if (window) SaveTab(window, pages, 0, @"pictures-1.png");
        if (window) SaveTab(window, pages, 1, @"pictures-2.png");
        if (window) SaveTab(window, pages, 2, @"pictures-3.png");
        if (window) SaveTab(window, pages, 3, @"pictures-4.png");
        NSInteger rows = 0;
        for (NSInteger row = 1; row <= 12; row++)
            if (window && Identified(window, [NSString stringWithFormat:@"setup.StringGrid1.%ld",
                (long)row])) rows++;
        NSButton *adjust = window ? (NSButton *)Identified(window, @"setup.Button1") : nil;
        [adjust performClick:nil];
        After(1.5, ^{
            NSInteger shown = pages.selectedTabViewItem
                ? [pages indexOfTabViewItem:pages.selectedTabViewItem] : -1;
            Record(@"setup.pictures.archive",
                rows == 10 && adjust && shown == 1,
                [NSString stringWithFormat:@"%ld archive rows, adjust %@, then tab %ld",
                    (long)rows, adjust ? @"pressed" : @"missing", (long)shown + 1]);
            [pages selectTabViewItemAtIndex:0];
            if (window) PostKey(@"\x1b", 53, 0);
            After(1.5, ^{
                Record(@"setup.pictures.escape_closes",
                    window && !ModalTitled(@"Pictures"), WindowList());
                if (window.isVisible) [window performClose:nil];
            });
        });
    });
    if (!OpenMenuItem(@"Chart", @"Pictures"))
        Record(@"setup.pictures.native", NO, @"no menu item");
    After(1, next);
}

/// The lines of a URL list's text view, without blank ones.
/// A list of Settings > Data as its table shows it (SetupListEditor).
static NSTableView *ListTable(NSWindow *window, NSString *list) {
    NSView *view = Identified(window, [@"setup.list." stringByAppendingString:list]);
    return [view isKindOfClass:[NSTableView class]] ? (NSTableView *)view : nil;
}

/// The entries of a list, in the table's order; nil without the table.
static NSArray *ListLines(NSWindow *window, NSString *list) {
    NSTableView *table = ListTable(window, list);
    if (!table) return nil;
    NSMutableArray *lines = [NSMutableArray array];
    for (NSInteger row = 0; row < table.numberOfRows; row++) {
        NSTableCellView *cell = [table viewAtColumn:0 row:row makeIfNecessary:YES];
        if (cell.textField.stringValue.length) [lines addObject:cell.textField.stringValue];
    }
    return lines;
}

/// Chooses one of the page's presets from a list's pull-down menu.
static BOOL ChoosePreset(NSWindow *window, NSString *list, NSString *preset) {
    NSPopUpButton *menu = (NSPopUpButton *)Identified(
        window, [NSString stringWithFormat:@"setup.list.%@.presets", list]);
    if (![menu isKindOfClass:[NSPopUpButton class]]) return NO;
    for (NSMenuItem *item in menu.itemArray)
        if ([item.representedObject isEqual:preset]) {
            [menu selectItem:item];
            [NSApp sendAction:menu.action to:menu.target from:menu];
            return YES;
        }
    return NO;
}

/// Presses a list's + (0) or − (1) as VoiceOver does, through the
/// segment's accessibility element. Setting selectedSegment first does not
/// work: a momentary control reads it back as -1, so + would remove.
static BOOL ListEdit(NSWindow *window, NSString *list, NSInteger segment) {
    NSSegmentedControl *edit = (NSSegmentedControl *)Identified(
        window, [NSString stringWithFormat:@"setup.list.%@.edit", list]);
    if (![edit isKindOfClass:[NSSegmentedControl class]]) return NO;
    NSMutableArray *segments = [NSMutableArray array];
    for (id child in edit.accessibilityChildren ?: @[]) {
        if ([[child accessibilityRole] isEqual:NSAccessibilityButtonRole])
            [segments addObject:child];
        else
            for (id inner in [child accessibilityChildren] ?: @[])
                if ([[inner accessibilityRole] isEqual:NSAccessibilityButtonRole])
                    [segments addObject:inner];
    }
    if (segment >= (NSInteger)segments.count) return NO;
    // The press returns NO even when it works: the rows show the result.
    [segments[segment] accessibilityPerformPress];
    return YES;
}

/// The lists of Settings > Data are tables: + adds an entry, edited in
/// place; a preset asks first before removing an entry the user added, and
/// Cancel keeps it; − removes the selected entry, leaving the list as it
/// was.
static void CheckListEditing(NSWindow *settings, void (^next)(void)) {
    NSString *list = @"CometUrlList";
    NSString *mine = @"https://example.invalid/comets.txt";
    NSUInteger before = ListLines(settings, list).count;
    BOOL plus = ListEdit(settings, list, 0);
    After(0.5, ^{
        NSTextView *editor = [settings.firstResponder isKindOfClass:[NSTextView class]]
            ? (NSTextView *)settings.firstResponder : nil;
        NSString *responder = NSStringFromClass([settings.firstResponder class]);
        NSInteger rows = ListTable(settings, list).numberOfRows;
        [editor insertText:mine replacementRange:NSMakeRange(NSNotFound, 0)];
        [settings makeFirstResponder:nil];
        After(1, ^{
            NSArray *added = ListLines(settings, list);
            BOOL chosen = ChoosePreset(settings, list, @"comdefault");
            After(1, ^{
                NSWindow *sheet = settings.attachedSheet;
                NSString *asked = @"";
                for (NSTextField *field in sheet ? ViewsOf(sheet, [NSTextField class]) : @[])
                    if ([field.stringValue hasPrefix:@"Replace the list"]) asked = field.stringValue;
                if (sheet) SaveWindowImage(sheet, @"data-replace.png");
                [Button(sheet, @"Cancel") performClick:nil];
                After(1, ^{
                    NSArray *kept = ListLines(settings, list);
                    NSUInteger row = [kept indexOfObject:mine];
                    if (row != NSNotFound)
                        [ListTable(settings, list) selectRowIndexes:[NSIndexSet indexSetWithIndex:row]
                                               byExtendingSelection:NO];
                    BOOL minus = ListEdit(settings, list, 1);
                    After(1, ^{
                        NSArray *after = ListLines(settings, list);
                        Record(@"settings.data.list_editing",
                            plus && editor && [added containsObject:mine] &&
                                added.count == before + 1 && chosen && asked.length &&
                                !settings.attachedSheet && [kept containsObject:mine] && minus &&
                                after.count == before && ![after containsObject:mine],
                            [NSString stringWithFormat:@"plus %@, rows %ld, responder %@, "
                                                       @"before %lu, added %lu, "
                                                       @"asked \"%@\", kept %lu, after %lu",
                                plus ? @"yes" : @"no", (long)rows, responder, (unsigned long)before,
                                (unsigned long)added.count, asked,
                                (unsigned long)kept.count, (unsigned long)after.count]);
                        next();
                    });
                });
            });
        });
    });
}

static NSMenuItem *MenuItemTitled(NSMenu *menu, NSString *title);

/// Chart > Update is hidden: its settings are in Settings > Data, three tabs
/// over a hidden Chart > Update page, and its proxy in Settings > Network.
/// The page's buttons still fill in its URL lists: First 5000 + NEO + TNO
/// gives four asteroid URLs, which phase 2 finds kept. The proxy's server
/// fields, with its password, show only with a proxy on. Settings > Sharing
/// holds SAMP: Keep tables is turned on, for phase 2, and Telescope > SAMP
/// Settings opens Settings at Sharing.
static void CheckDataSettings(void (^next)(void)) {
    NSMenuItem *update = nil;
    for (NSMenuItem *top in NSApp.mainMenu.itemArray)
        if ([Plain(top.title) isEqualToString:@"Chart"])
            update = MenuItemTitled(top.submenu, @"Update");
    Record(@"settings.data.menu_hidden", update == nil || update.hidden,
        update ? (update.hidden ? @"hidden" : @"shown") : @"absent");
    if (!OpenMenuItem(nil, @"Settings")) {
        Record(@"settings.data.native", NO, @"no Settings menu item");
        next();
        return;
    }
    After(2, ^{
        NSWindow *settings = SettingsWindow();
        [(id<CelesteSettingsPanes>)settings selectPane:2];
        After(1, ^{
            // The pane's own tabs, not the tab view that holds the panes.
            NSTabView *pages = nil;
            for (NSTabView *tabs in settings ? ViewsOf(settings, [NSTabView class]) : @[])
                if (tabs.numberOfTabViewItems == 3) pages = tabs;
            NSMutableArray *tabs = [NSMutableArray array];
            for (NSTabViewItem *item in pages.tabViewItems)
                if (item.label.length) [tabs addObject:Plain(item.label)];
            BOOL confirm = Identified(settings, @"setup.CheckBox1") != nil;
            Record(@"settings.data.native",
                [settings.title isEqualToString:@"Data"] && confirm &&
                    [tabs isEqualToArray:@[ @"Orbital elements", @"Artificial satellites",
                        @"Online DSS" ]],
                [NSString stringWithFormat:@"title %@, tabs %@, confirm %@", settings.title,
                    [tabs componentsJoinedByString:@"/"], confirm ? @"shown" : @"missing"]);
            if (settings) SaveTab(settings, pages, 1, @"data-2.png");
            if (settings) SaveTab(settings, pages, 2, @"data-3.png");
            [pages selectTabViewItemAtIndex:0];
            [settings.contentView layoutSubtreeIfNeeded];
            CheckListEditing(settings, ^{
            ChoosePreset(settings, @"AsteroidUrlList", @"astcdcneo");
            After(1.5, ^{
                NSArray *neo = ListLines(settings, @"AsteroidUrlList");
                BOOL comets = ListLines(settings, @"CometUrlList").count > 0;
                if (settings) SaveWindowImage(settings, @"data-1.png");
                Record(@"settings.data.lists", comets && neo.count == 4,
                    [NSString stringWithFormat:@"comets %@, asteroid URLs %ld",
                        comets ? @"listed" : @"missing", (long)neo.count]);
                [(id<CelesteSettingsPanes>)settings selectPane:3];
                After(1, ^{
                    [settings.contentView layoutSubtreeIfNeeded];
                    NSInteger hidden = ViewsOf(settings, [NSSecureTextField class]).count;
                    NSButton *proxy = (NSButton *)Identified(settings, @"setup.httpproxy");
                    [proxy performClick:nil];
                    After(1.5, ^{
                        [settings.contentView layoutSubtreeIfNeeded];
                        NSInteger shown = ViewsOf(settings, [NSSecureTextField class]).count;
                        if (settings) SaveWindowImage(settings, @"network-proxy.png");
                        [proxy performClick:nil];
                        After(1.5, ^{
                            [settings.contentView layoutSubtreeIfNeeded];
                            NSInteger again = ViewsOf(settings, [NSSecureTextField class]).count;
                            Record(@"settings.network.proxy",
                                proxy && hidden == 0 && shown == 1 && again == 0,
                                [NSString stringWithFormat:@"password fields %ld, %ld with a "
                                                           @"proxy, then %ld",
                                    (long)hidden, (long)shown, (long)again]);
                            if (settings) SaveWindowImage(settings, @"network.png");
                            [(id<CelesteSettingsPanes>)settings selectPane:4];
                            After(1, ^{
                            [settings.contentView layoutSubtreeIfNeeded];
                            // The server's switch, then SAMP's nine: VO tables'
                            // Keep them for later use is last.
                            NSArray *boxes = Checkboxes(settings);
                            NSButton *keep = boxes.count == 10 ? boxes.lastObject : nil;
                            if (keep && keep.state == NSControlStateValueOff) Click(settings, keep);
                            After(1, ^{
                                Record(@"settings.sharing.samp",
                                    keep && keep.enabled && keep.state == NSControlStateValueOn,
                                    keep ? [NSString stringWithFormat:@"keep tables %ld",
                                               (long)keep.state]
                                         : @"no SAMP options");
                                if (settings) SaveWindowImage(settings, @"sharing.png");
                                [settings performClose:nil];
                                After(1, ^{
                                    BOOL opened = OpenMenuItem(nil, @"SAMP Settings");
                                    After(1.5, ^{
                                        NSWindow *shown = SettingsWindow();
                                        Record(@"setup.samp.settings_sharing",
                                            opened && shown.isVisible &&
                                                [shown.title isEqualToString:@"Sharing"],
                                            [NSString stringWithFormat:@"item %d, window %@",
                                                opened, shown.isVisible ? shown.title : @"closed"]);
                                        [shown performClose:nil];
                                        After(1, next);
                                    });
                                });
                            });
                            });
                        });
                    });
                });
            });
        });
    });
            });
}

/// Settings > Advanced holds the DSS picture archive, from Pictures, and
/// how animations are recorded, from Date, Time, & Calendar: two switches,
/// the movie's size menu, and the fields with the recording's settings.
static void CheckAdvancedPane(void (^next)(void)) {
    if (!OpenMenuItem(nil, @"Settings")) {
        Record(@"settings.advanced.recording", NO, @"no Settings menu item");
        next();
        return;
    }
    After(2, ^{
        NSWindow *settings = SettingsWindow();
        [(id<CelesteSettingsPanes>)settings selectPane:6];
        After(1, ^{
            [settings.contentView layoutSubtreeIfNeeded];
            NSPopUpButton *size = Popup(settings, @"Chart Size");
            NSUInteger boxes = Checkboxes(settings).count;
            NSTextField *fps = (NSTextField *)Identified(settings, @"settings.advanced.animFps");
            BOOL chooser = Identified(settings, @"settings.advanced.choose.ffmpeg") != nil;
            if (settings) SaveWindowImage(settings, @"advanced.png");
            if (!(size && boxes == 2)) DumpViews(settings.contentView, 0);
            Record(@"settings.advanced.recording",
                [settings.title isEqualToString:@"Advanced"] && size.numberOfItems == 6 &&
                    boxes == 2,
                [NSString stringWithFormat:@"title %@, sizes %ld, switches %lu, fps %@, "
                    @"ffmpeg chooser %d", settings.title, (long)size.numberOfItems,
                    (unsigned long)boxes, fps ? fps.stringValue : @"not found", chooser]);
            [settings performClose:nil];
            After(1, next);
        });
    });
}

/// Setup windows have no OK, Apply or Cancel on macOS: Setup > Display
/// redraws the chart as soon as Show coordinates grid changes, and its close
/// button closes it. Escape closes Setup > Date / time and the tool box
/// script window, which has no Close button. Each window runs a
/// modal loop inside its menu command, so the checks are queued first.
static void CheckSetupWindows(void (^next)(void)) {
    __block NSData *before = nil;
    __block NSInteger stateBefore = -1;
    After(3, ^{
        NSWindow *display = ModalTitled(@"Display");
        NSString *buttons = display ? DialogButtons(display) : @"no window";
        Record(@"setup.display.no_buttons", display && buttons.length == 0,
            display ? (buttons.length ? buttons : @"none") : WindowList());
        // Laid out with SwiftUI: a sidebar of the page's ten tabs, each kept
        // as a picture to review the layout.
        BOOL hosted = NO;
        for (NSView *view in display ? ViewsOf(display, [NSView class]) : @[])
            if ([NSStringFromClass(view.class) containsString:@"NSHostingView"]) hosted = YES;
        NSInteger sections = display ? Sidebar(display).numberOfRows : 0;
        Record(@"setup.display.native", hosted && sections == 10,
            [NSString stringWithFormat:@"hosting %@, sidebar %ld sections",
                hosted ? @"yes" : @"no", (long)sections]);
        // A section wider than the window pushes the sidebar off its left
        // edge; every section has to fit beside the sidebar where it starts.
        NSMutableArray<NSString *> *overflows = [NSMutableArray array];
        for (NSInteger index = 0; index < sections; index++) {
            ShowSection(display, index);
            SaveWindowImage(display, [NSString stringWithFormat:@"display-%ld.png", (long)index + 1]);
            NSView *bar = Sidebar(display).enclosingScrollView ?: Sidebar(display);
            NSRect frame = [bar convertRect:bar.bounds toView:nil];
            if (frame.origin.x < 0)
                [overflows addObject:[NSString stringWithFormat:@"%ld at x %.0f",
                    (long)index + 1, frame.origin.x]];
        }
        Record(@"setup.display.fits", sections == 10 && overflows.count == 0,
            overflows.count ? [@"sidebar pushed left in section "
                stringByAppendingString:[overflows componentsJoinedByString:@", "]]
                : @"every section fits beside the sidebar");
        NSButton *grid = display ? CheckboxOnTabs(display, @"Show coordinates grid") : nil;
        if (!grid) {
            Record(@"setup.display.live_apply", NO, @"no Show coordinates grid checkbox");
            [display performClose:nil];
            return;
        }
        before = ChartImage();
        stateBefore = grid.state;
        Click(display, grid);
        After(2.5, ^{
            NSData *after = ChartImage();
            Record(@"setup.display.live_apply",
                grid.state != stateBefore && before && after && ![before isEqualToData:after],
                [NSString stringWithFormat:@"state %ld -> %ld, chart %@", (long)stateBefore,
                    (long)grid.state, [before isEqualToData:after] ? @"unchanged" : @"redrawn"]);
            Click(display, grid);
            After(2.5, ^{
                NSData *restored = ChartImage();
                Record(@"setup.display.live_restore",
                    grid.state == stateBefore && restored && ![restored isEqualToData:after],
                    [NSString stringWithFormat:@"state %ld", (long)grid.state]);
                [display performClose:nil];
            });
        });
    });
    After(0.5, ^{
        if (!OpenMenuItem(@"Chart", @"Display")) Record(@"setup.display.no_buttons", NO, @"no menu item");
        After(1, ^{
            Record(@"setup.display.closes", !ModalTitled(@"Display") && !NSApp.modalWindow, WindowList());
            After(3, ^{
                NSWindow *time = ModalTitled(@"Date, Time, & Calendar");
                NSString *buttons = time ? DialogButtons(time) : @"no window";
                Record(@"setup.time.no_buttons", time && buttons.length == 0,
                    time ? (buttons.length ? buttons : @"none") : WindowList());
                // Laid out with SwiftUI: a hosting view holds four tabs, the
                // last for the calendar, and the Lazarus page's own fields are
                // hidden behind it.
                NSView *hosting = nil;
                for (NSView *view in time ? ViewsOf(time, [NSView class]) : @[])
                    if (!hosting && [NSStringFromClass(view.class) containsString:@"NSHostingView"])
                        hosting = view;
                BOOL hosted = hosting != nil;
                NSMutableArray *tabs = [NSMutableArray array];
                for (NSTabView *tabView in time ? ViewsOf(time, [NSTabView class]) : @[])
                    for (NSTabViewItem *item in tabView.tabViewItems)
                        if (item.label.length) [tabs addObject:Plain(item.label)];
                NSButton *midnight = time ? ShownButton(time, @"0h") : nil;
                Record(@"setup.time.native",
                    hosted && tabs.count == 4 && [tabs.lastObject isEqualToString:@"Calendar"] &&
                        midnight,
                    [NSString stringWithFormat:@"hosting %@, tabs %@, 0h %@", hosted ? @"yes" : @"no",
                        [tabs componentsJoinedByString:@"/"], midnight ? @"shown" : @"missing"]);
                // Kept with the run's results to review the layout.
                if (time) SaveWindowImage(time, @"datetime.png");
                // 0h is disabled while the chart follows the system clock.
                NSButton *system = time ? ShownButton(time, @"Use system time (UT)") : nil;
                BOOL following = system.state == NSControlStateValueOn;
                // performClick:, as the app is not active in the VM: a mouse
                // click on a window that is not key may only bring it forward.
                if (following) [system performClick:nil];
                After(2, ^{
                    NSData *before = ChartImage();
                    // Found again: SwiftUI may have made a new button
                    // when the page enabled it.
                    NSButton *zero = ShownButton(time, @"0h");
                    BOOL pressed = zero.enabled && zero.window == time;
                    if (pressed) [zero performClick:nil];
                    After(2.5, ^{
                        NSData *after = ChartImage();
                        Record(@"setup.time.native_apply", pressed && before && after &&
                                ![before isEqualToData:after],
                            [NSString stringWithFormat:@"following %d, pressed %d, chart %@",
                                following, pressed,
                                [before isEqualToData:after] ? @"unchanged" : @"redrawn"]);
                        if (following) [ShownButton(time, @"Use system time (UT)") performClick:nil];
                        After(2, ^{
                            // Queued, as a typed key is, so the window's own
                            // key handling sees it.
                            // The Simulation tab too, for its rows of check boxes.
                            NSTabView *pages = time ? ViewsOf(time, [NSTabView class]).firstObject : nil;
                            if (pages.numberOfTabViewItems > 1) {
                                [pages selectTabViewItemAtIndex:1];
                                [time.contentView layoutSubtreeIfNeeded];
                                [time displayIfNeeded];
                                SaveWindowImage(time, @"datetime-simulation.png");
                            }
                            // The calendar's graph height, moved from Setup >
                            // Calendar, shows the chart's 100.
                            NSTextField *height = nil;
                            if (pages.numberOfTabViewItems > 3) {
                                [pages selectTabViewItemAtIndex:3];
                                [time.contentView layoutSubtreeIfNeeded];
                                [time displayIfNeeded];
                                height = Field(time, @"100");
                                SaveWindowImage(time, @"datetime-calendar.png");
                            }
                            Record(@"setup.time.calendar", height != nil,
                                height ? @"graph height 100" : @"no graph height field");
                            [pages selectTabViewItemAtIndex:0];
                            if (time) PostKey(@"\x1b", 53, 0);
                            After(1.5, ^{
                                // Recorded before the fallback close, which only keeps the run going.
                                Record(@"setup.time.escape_closes", time && !ModalTitled(@"Date, Time, & Calendar"),
                                    WindowList());
                                // Only this window: the next check may have opened its own.
                                if (time.isVisible) [time performClose:nil];
                            });
                        });
                    });
                });
            });
            if (!OpenMenuItem(@"Chart", @"Date, Time, & Calendar")) Record(@"setup.time.no_buttons", NO, @"no menu item");
            After(1, ^{
                After(3, ^{
                    NSWindow *box = ModalTitled(@"Manage tool box script");
                    NSString *buttons = box ? DialogButtons(box) : @"no window";
                    Record(@"toolbox.no_close", box && buttons.length == 0,
                        box ? (buttons.length ? buttons : @"none") : WindowList());
                    if (box) PressKey(@"\x1b", 53, 0);
                    After(1.5, ^{
                        Record(@"toolbox.escape_closes",
                            box && !ModalTitled(@"Manage tool box script"), WindowList());
                        if (box.isVisible) [box performClose:nil];
                    });
                });
                if (!OpenMenuItem(@"View", @"Manage tool box script"))
                    Record(@"toolbox.no_close", NO, @"no menu item");
                After(1, ^{
                    CheckObservatory(^{
                        CheckChartFeatures(^{
                            CheckCatalog(^{
                                CheckSolarSystem(^{ CheckPictures(^{ CheckDataSettings(^{ CheckAdvancedPane(next); }); }); });
                            });
                        });
                    });
                });
            });
        });
    });
}

static void CheckServerWindow(NSWindow *settings, void (^next)(void));

static void CheckSettingsPanes(void (^next)(void)) {
    if (!OpenMenuItem(nil, @"Settings")) {
        Record(@"settings.opens", NO, @"no Settings menu item");
        next();
        return;
    }
    After(2, ^{
        NSWindow *settings = SettingsWindow();
        Record(@"settings.opens", settings.isVisible, WindowList());
        if (!settings) { next(); return; }
        NSMutableArray *panes = [NSMutableArray array];
        for (NSToolbarItem *item in settings.toolbar.items) [panes addObject:item.label];
        NSString *names = [panes componentsJoinedByString:@", "];
        Record(@"settings.panes",
            [names isEqualToString:@"General, Appearance, Data, Network, Sharing, Updates, Advanced"],
            names);
        [(id<CelesteSettingsPanes>)settings selectPane:0];
        After(1, ^{
            NSPopUpButton *language = Popup(settings, @"System Default (en_US)") ?: Popup(settings, @"System Default");
            if (!language) DumpViews(settings.contentView, 0);
            Record(@"settings.general.language", language != nil && language.numberOfItems > 1,
                language ? [language.itemTitles componentsJoinedByString:@", "] : @"no language menu");
            // Native shortcuts, prompt on exit, prompt on chart close (on by
            // default), then connect telescope at startup, unavailable while
            // no telescope has connected.
            NSArray *general = Checkboxes(settings);
            NSMutableArray *states = [NSMutableArray array];
            for (NSButton *box in general) [states addObject:@(box.state)];
            Record(@"settings.general.chart_close_prompt",
                general.count == 4 && [general[2] state] == NSControlStateValueOn,
                [NSString stringWithFormat:@"checkbox states %@",
                    [states componentsJoinedByString:@","]]);
            NSButton *telescope = general.count == 4 ? general[3] : nil;
            Record(@"settings.general.telescope_autoconnect",
                telescope && !telescope.enabled && telescope.state == NSControlStateValueOff,
                telescope ? [NSString stringWithFormat:@"enabled %d, state %ld",
                                telescope.enabled, (long)telescope.state]
                          : @"no option");
            [(id<CelesteSettingsPanes>)settings selectPane:3];
            After(1, ^{
                NSPopUpButton *mirror = Popup(settings, @"CDS - Strasbourg, France");
                // The server and SAMP are in Sharing, not here.
                NSUInteger network = Checkboxes(settings).count;
                Record(@"settings.network.controls", mirror && network == 0,
                    [NSString stringWithFormat:@"mirror=%d checkboxes=%lu", mirror != nil,
                        (unsigned long)network]);
                Record(@"settings.network.title", [settings.title isEqualToString:@"Network"],
                    settings.title);
                Record(@"settings.network.mirrors", mirror.numberOfItems == 3,
                    [mirror.itemTitles componentsJoinedByString:@", "]);
                // Choose the last mirror; phase 2 checks it was kept.
                if (mirror) Choose(mirror, 2);
                After(1, ^{
                    Record(@"settings.network.mirror_chosen", mirror.indexOfSelectedItem == 2,
                        mirror.titleOfSelectedItem ?: @"none");
                    [(id<CelesteSettingsPanes>)settings selectPane:4];
                    After(1, ^{
                        NSPopUpButton *coordinates = Popup(settings, @"Always J2000");
                        NSTextField *address = Field(settings, @"127.0.0.1");
                        NSTextField *port = Field(settings, @"3292");
                        // The server's toggle and SAMP's nine.
                        NSUInteger boxes = Checkboxes(settings).count;
                        if (!(coordinates && address && port && boxes == 10))
                            DumpViews(settings.contentView, 0);
                        Record(@"settings.sharing.controls",
                            coordinates && address && port && boxes == 10,
                            [NSString stringWithFormat:@"coordinates=%d address=%d port=%d "
                                @"checkboxes=%lu", coordinates != nil, address != nil,
                                port != nil, (unsigned long)boxes]);
                        Record(@"settings.sharing.title",
                            [settings.title isEqualToString:@"Sharing"], settings.title);
                        CheckServerWindow(settings, next);
                    });
                });
            });
        });
    });
}

/// View > Server information is View > TCP/IP Server, named as Settings >
/// Sharing names the server, and is unavailable while the server is off
/// there. Turned on, the item opens the server's own window, titled for it,
/// which says the server starts the next time Celeste opens and has no
/// Close button. The server is then turned off again, as it was.
static void CheckServerWindow(NSWindow *settings, void (^next)(void)) {
    NSMenuItem *off = ViewItem(@"tcp/ip server");
    Record(@"menus.tcp_server_off", off && !off.enabled && !ViewItem(@"server information"),
        off ? [NSString stringWithFormat:@"%@, enabled %d", Plain(off.title), off.enabled]
            : @"no TCP/IP Server item");
    // The server's switch comes before SAMP's nine.
    NSArray *boxes = Checkboxes(settings);
    NSButton *server = boxes.count == 10 ? boxes.firstObject : nil;
    if (server.state != NSControlStateValueOff) server = nil;
    // A posted click, as for the restart toggle: SwiftUI's checkbox does not
    // update its setting for performClick.
    if (server) Click(settings, server);
    After(1, ^{
        NSMenuItem *on = ViewItem(@"tcp/ip server");
        Record(@"menus.tcp_server_on", server && on.enabled,
            [NSString stringWithFormat:@"setting %ld, enabled %d", (long)server.state, on.enabled]);
        OpenMenuItem(@"View", @"TCP/IP Server");
        After(2, ^{
            NSWindow *window = ModalTitled(@"TCP/IP Server");
            if (window) SaveWindowImage(window, @"tcp-server.png");
            Record(@"setup.tcp_server.window", window && !ModalTitled(@"Info"),
                WindowList());
            Record(@"setup.tcp_server.no_close", window && !ShownButton(window, @"Close"),
                window && ShownButton(window, @"Close") ? @"Close shown" : @"no Close");
            // What the window says (not running, no programs) is checked by
            // tests/notices/server-window.pas and shown in tcp-server.png.
            if (window.isVisible) [window performClose:nil];
            [settings makeKeyAndOrderFront:nil];
            if (server) Click(settings, server);
            After(1, ^{
                NSMenuItem *again = ViewItem(@"tcp/ip server");
                Record(@"menus.tcp_server_off_again",
                    server.state == NSControlStateValueOff && again && !again.enabled,
                    [NSString stringWithFormat:@"setting %ld, enabled %d", (long)server.state,
                        again.enabled]);
                next();
            });
        });
    });
}

/// Appearance's switches in order: the menu bar icon, the chart's position
/// in the title bar, text-only object details, then
/// the screen resolution's; nil when there are not four. SwiftUI's checkbox
/// title is not its label, so they are found by place.
static NSButton *AppearanceSwitch(NSWindow *settings, NSUInteger index) {
    NSArray *boxes = Checkboxes(settings);
    return boxes.count == 4 ? boxes[index] : nil;
}

/// Settings > Appearance holds the app-wide choices of Chart > Display for
/// every chart: night vision's colour and three switches. macOS has one
/// icon set, so there is no icon theme. Show only text in object details is
/// turned on, for phase 2 to find kept. The menu bar icon replaces the chart
/// information written in the menu bar: turned on, its panel shows the
/// chart in front's details, the field of view among them. It is left on,
/// for phase 2 to find it shown again.
static void CheckChartAppearance(NSWindow *settings, void (^next)(void)) {
    NSPopUpButton *theme = Popup(settings, @"default");
    NSPopUpButton *night = Popup(settings, @"Orange");
    NSButton *icon = AppearanceSwitch(settings, 0);
    NSButton *title = AppearanceSwitch(settings, 1);
    NSButton *text = AppearanceSwitch(settings, 2);
    id<CelesteChartStatus> status = ChartStatusObject();
    BOOL iconBefore = status.isShown;
    if (text && text.state == NSControlStateValueOff) Click(settings, text);
    After(1, ^{
        if (icon && icon.state == NSControlStateValueOff) Click(settings, icon);
        After(2, ^{
            if (settings) SaveWindowImage(settings, @"appearance.png");
            Record(@"settings.appearance.charts",
                !theme && night.numberOfItems == 2 && icon && title &&
                    text.state == NSControlStateValueOn,
                [NSString stringWithFormat:@"theme %@, night %@, switches %d%d%d, text only %ld",
                    theme ? @"shown" : @"absent",
                    [night.itemTitles componentsJoinedByString:@"/"] ?: @"missing", icon != nil,
                    title != nil, text != nil, (long)text.state]);
            BOOL shown = status.isShown;
            [status togglePanel:nil];
            After(1, ^{
                BOOL panel = status.isPanelShown;
                NSArray *lines = status.detailLines ?: @[];
                BOOL fov = NO;
                for (NSString *line in lines)
                    if ([line hasPrefix:@"FOV:"]) fov = YES;
                for (NSWindow *window in NSApp.windows)
                    if (window.isVisible &&
                        [NSStringFromClass(window.class) containsString:@"Popover"])
                        SaveWindowImage(window, @"menu-bar-panel.png");
                Record(@"settings.appearance.menu_bar_icon",
                    status && !iconBefore && shown && panel && fov &&
                        status.detailTitle.length > 0,
                    [NSString stringWithFormat:@"before %d, shown %d, panel %d, title %@, "
                                               @"details %@",
                        iconBefore, shown, panel, status.detailTitle ?: @"none",
                        [lines componentsJoinedByString:@" | "]]);
                if (status.isPanelShown) [status togglePanel:nil];
                [settings makeKeyAndOrderFront:nil];
                After(1, next);
            });
        });
    });
}

static void RestartThroughSettings(void) {
    NSWindow *settings = SettingsWindow();
    [(id<CelesteSettingsPanes>)settings selectPane:1];
    After(1, ^{ CheckChartAppearance(settings, ^{
        NSButton *toggle = AppearanceSwitch(settings, 3);
        if (!toggle) {
            DumpViews(settings.contentView, 0);
            Record(@"restart.toggle", NO,
                [NSString stringWithFormat:@"%lu checkboxes on Appearance",
                    (unsigned long)Checkboxes(settings).count]);
            Finish();
            return;
        }
        NSInteger before = toggle.state;
        Record(@"restart.toggle", YES, [NSString stringWithFormat:@"state before %ld", (long)before]);
        Click(settings, toggle);
        After(1.5, ^{
            NSWindow *sheet = Confirmation(settings);
            NSButton *restart = sheet ? Button(sheet, @"Restart") : nil;
            Record(@"restart.confirmation", restart != nil,
                sheet ? [NSString stringWithFormat:@"sheet \"%@\"",
                    [(NSTextField *)ViewsOf(sheet, [NSTextField class]).firstObject stringValue]]
                      : @"no sheet");
            NSString *state = [NSString stringWithFormat:@"pid=%d\nscaling_before=%ld\n",
                getpid(), (long)before];
            [state writeToFile:[WorkDir stringByAppendingPathComponent:@"phase1-state"]
                    atomically:YES encoding:NSUTF8StringEncoding error:nil];
            Finish();
            if (restart) {
                Log(@"choosing Restart");
                [restart performClick:nil];
            }
        });
    }); });
}

/// Visible chart windows: every ordinary window but Settings.
static NSArray *ChartWindows(void) {
    NSMutableArray *charts = [NSMutableArray array];
    for (NSWindow *window in NSApp.windows)
        if (window.isVisible && !window.sheet && ![window isKindOfClass:[NSPanel class]] &&
            window != SettingsWindow())
            [charts addObject:window];
    return charts;
}

/// The menu item Command-W chooses, as "Menu > Item", or nil.
static NSString *CommandWItem(void) {
    for (NSMenuItem *top in NSApp.mainMenu.itemArray)
        for (NSMenuItem *item in top.submenu.itemArray)
            if ([item.keyEquivalent isEqualToString:@"w"] &&
                (item.keyEquivalentModifierMask & NSEventModifierFlagDeviceIndependentFlagsMask) ==
                    NSEventModifierFlagCommand)
                return [NSString stringWithFormat:@"%@ > %@", Plain(top.title), Plain(item.title)];
    return nil;
}

// Celeste is never the active app in the VM (loginwindow stays in front and
// refuses to yield), so AppKit reports no key window. While Front is set,
// -[NSApplication keyWindow] reports it, as AppKit would after a click on it.
static NSWindow *Front;
static IMP KeyWindowImp;

static NSWindow *FrontKeyWindow(id self, SEL _cmd) {
    if (Front) return Front;
    return ((NSWindow * (*)(id, SEL))KeyWindowImp)(self, _cmd);
}

static void PutInFront(NSWindow *window) {
    if (!KeyWindowImp) {
        Method method = class_getInstanceMethod([NSApplication class], @selector(keyWindow));
        KeyWindowImp = method_setImplementation(method, (IMP)FrontKeyWindow);
    }
    [window orderFront:nil];
    Front = window;
}

/// Command-W, delivered in-process as AppKit delivers a key press.
static void PressCommandW(void) {
    NSWindow *key = NSApp.keyWindow;
    NSEvent *event = [NSEvent keyEventWithType:NSEventTypeKeyDown location:NSZeroPoint
        modifierFlags:NSEventModifierFlagCommand timestamp:[[NSProcessInfo processInfo] systemUptime]
        windowNumber:key.windowNumber context:nil characters:@"w" charactersIgnoringModifiers:@"w"
        isARepeat:NO keyCode:13];
    Log(@"Command-W with \"%@\" in front", key.title);
    [NSApp sendEvent:event];
}

/// The toolbar item `identifier` of the chart window's native toolbar, or nil.
static NSToolbarItem *ToolbarItem(NSWindow *window, NSString *identifier) {
    for (NSToolbarItem *item in window.toolbar.items)
        if ([item.itemIdentifier isEqualToString:identifier]) return item;
    return nil;
}

/// The menu item titled `title` anywhere in `menu`, with the menu holding it.
static NSMenuItem *FindMenuItem(NSMenu *menu, NSString *title, NSMenu **holder) {
    [menu update];
    for (NSMenuItem *item in menu.itemArray) {
        if ([Plain(item.title) isEqualToString:title]) {
            if (holder) *holder = menu;
            return item;
        }
        if (item.submenu) {
            NSMenuItem *found = FindMenuItem(item.submenu, title, holder);
            if (found) return found;
        }
    }
    return nil;
}

/// The item `title` of View > Customize, with the menu holding it.
static NSMenuItem *CustomizeItem(NSString *title, NSMenu **holder) {
    NSMenuItem *parent = FindMenuItem(NSApp.mainMenu, @"Customize", NULL);
    if (!parent.submenu) return nil;
    return FindMenuItem(parent.submenu, title, holder);
}

/// The Extra Tools sheet's model (CDCExtraTools), as Celeste shows it.
@protocol CelesteExtraTools
- (BOOL)isShown;
- (NSInteger)selectedBar;
- (NSArray<NSString *> *)paletteNames;
- (NSArray<NSString *> *)barNames:(NSInteger)index;
- (BOOL)isAvailable:(NSString *)name;
- (void)selectBar:(NSInteger)index;
- (void)insert:(NSString *)name at:(NSInteger)index;
- (void)done;
- (void)cancel;
@end

static id<CelesteExtraTools> ExtraToolsSheet(void) {
    return [NSClassFromString(@"CDCExtraTools") valueForKey:@"current"];
}

/// The item phase 1 adds to the left Extra Tools bar; phase 2 checks it is kept.
static NSString *const AddedExtraTool = @"Grid";

/// View > Customize > Extra Tools opens the sheet; `then` runs with it shown.
static void OpenExtraTools(NSString *check, void (^then)(id<CelesteExtraTools> tools)) {
    NSMenu *holder = nil;
    NSMenuItem *item = CustomizeItem(@"Extra Tools", &holder);
    if (!item) {
        Record(check, NO, @"no View > Customize > Extra Tools menu item");
        then(nil);
        return;
    }
    [holder performActionForItemAtIndex:[holder indexOfItem:item]];
    After(2, ^{
        id<CelesteExtraTools> tools = ExtraToolsSheet();
        NSWindow *chart = ChartWindows().firstObject;
        BOOL shown = tools.isShown && [chart.attachedSheet.title isEqualToString:@"Customize Extra Tools"];
        Record(check, shown, chart.attachedSheet.title ?: @"no sheet");
        then(shown ? tools : nil);
    });
}

/// Customize Extra Tools adds an item to the left bar, kept when it opens again.
static void CheckExtraTools(void (^next)(void)) {
    OpenExtraTools(@"extra_tools.opens", ^(id<CelesteExtraTools> tools) {
        if (!tools) { next(); return; }
        NSArray *palette = tools.paletteNames;
        Record(@"extra_tools.palette",
            palette.count > 100 && [palette containsObject:@"ToolBarFOV"] &&
                [palette containsObject:@"Divider"] && [palette containsObject:AddedExtraTool],
            [NSString stringWithFormat:@"%lu items", (unsigned long)palette.count]);
        Record(@"extra_tools.main_items_used", ![tools isAvailable:@"Calendar"],
            @"Calendar is in the toolbar");
        [tools selectBar:1];
        [tools insert:AddedExtraTool at:-1];
        BOOL added = [[tools barNames:1] containsObject:AddedExtraTool];
        [tools done];
        After(2, ^{
            Record(@"extra_tools.done_closes", !tools.isShown &&
                ((NSWindow *)ChartWindows().firstObject).attachedSheet == nil, @"");
            OpenExtraTools(@"extra_tools.reopens", ^(id<CelesteExtraTools> again) {
                NSArray *left = [again barNames:1];
                Record(@"extra_tools.applied", added && [left containsObject:AddedExtraTool],
                    [left componentsJoinedByString:@" "]);
                [again cancel];
                After(1, next);
            });
        });
    });
}

/// The left bar kept the item phase 1 added, after the restart.
static void CheckExtraToolsKept(void (^next)(void)) {
    OpenExtraTools(@"extra_tools.opens_after_restart", ^(id<CelesteExtraTools> tools) {
        NSArray *left = [tools barNames:1];
        Record(@"extra_tools.saved", [left containsObject:AddedExtraTool],
            [left componentsJoinedByString:@" "]);
        [tools cancel];
        After(1, next);
    });
}

/// The item Customize Toolbar removes in phase 1; phase 2 checks it stayed out.
static NSString *const RemovedItem = @"action.rotate180";

static NSArray *Identifiers(NSArray *items) {
    NSMutableArray *names = [NSMutableArray array];
    for (id item in items)
        [names addObject:[item isKindOfClass:[NSToolbarItem class]]
                ? [(NSToolbarItem *)item itemIdentifier] : item];
    return names;
}

/// Customize Toolbar opens the native sheet with the Toolbar Editor's items, and a
/// change to the toolbar becomes the main bar.
static void CheckCustomizeToolbar(void (^next)(void)) {
    NSWindow *chart = ChartWindows().firstObject;
    NSToolbar *toolbar = chart.toolbar;
    NSMenu *holder = nil;
    NSMenuItem *menuItem = CustomizeItem(@"Toolbar", &holder);
    Record(@"toolbar.customize_menu", menuItem.isEnabled && toolbar.allowsUserCustomization,
        menuItem ? [NSString stringWithFormat:@"enabled %d, customizable %d",
            menuItem.isEnabled, toolbar.allowsUserCustomization] : @"no menu item");
    if (!menuItem || !toolbar) { next(); return; }
    [holder performActionForItemAtIndex:[holder indexOfItem:menuItem]];
    After(2, ^{
        NSWindow *sheet = chart.attachedSheet;
        NSArray *allowed = Identifiers([toolbar.delegate toolbarAllowedItemIdentifiers:toolbar]);
        NSArray *defaults = Identifiers([toolbar.delegate toolbarDefaultItemIdentifiers:toolbar]);
        Record(@"toolbar.palette_opens", toolbar.customizationPaletteIsRunning && sheet != nil,
            sheet ? sheet.className : @"no sheet");
        Record(@"toolbar.palette_items",
            allowed.count > 100 && [allowed containsObject:@"group.MagPanel"] &&
                [allowed containsObject:@"control.search"] &&
                [allowed containsObject:@"action.TelescopeConnect"],
            [NSString stringWithFormat:@"%lu items", (unsigned long)allowed.count]);
        // The standard main bar without new, open, save, print, Cascade, Tile
        // Vertically, Redo, advanced search and Now, with a space before search.
        BOOL thinned = YES;
        for (NSString *name in @[ @"action.FileNew1", @"action.FileOpen1", @"action.FileSaveAs1",
                 @"action.Print1", @"action.Search1", @"action.TimeReset", @"action.Redo",
                 @"action.Cascade1", @"action.TileVertical1" ])
            if ([defaults containsObject:name]) thinned = NO;
        NSUInteger search = [defaults indexOfObject:@"control.search"];
        BOOL spaced = search != NSNotFound && search >= 2 &&
            [defaults[search - 1] isEqual:NSToolbarSpaceItemIdentifier] &&
            [defaults[search - 2] isEqual:@"action.LockMagnitude"];
        Record(@"toolbar.palette_default_set",
            thinned && spaced && [defaults.firstObject isEqual:@"action.ViewNightVision"] &&
                [defaults[1] isEqual:NSToolbarSpaceItemIdentifier] &&
                [defaults[2] isEqual:@"action.Undo"] &&
                [defaults containsObject:@"group.MagPanel"],
            [defaults componentsJoinedByString:@" "]);
        NSButton *done = sheet ? Button(sheet, @"Done") : nil;
        if (done) MouseClick(done);
        After(2, ^{
            Record(@"toolbar.palette_closes", done && !toolbar.customizationPaletteIsRunning &&
                chart.attachedSheet == nil, done ? @"mouse click on Done" : @"no Done button");
            if (chart.attachedSheet) [chart endSheet:chart.attachedSheet];
            NSArray *before = Identifiers(toolbar.items);
            NSUInteger index = [before indexOfObject:RemovedItem];
            if (index != NSNotFound) [toolbar removeItemAtIndex:(NSInteger)index];
            After(2, ^{
                NSToolbar *now = chart.toolbar;
                NSArray *after = Identifiers(now.items);
                Record(@"toolbar.customized",
                    index != NSNotFound && ![after containsObject:RemovedItem] &&
                        after.count + 1 == before.count &&
                        [now.identifier isEqualToString:toolbar.identifier],
                    [NSString stringWithFormat:@"%lu then %lu items, %@", (unsigned long)before.count,
                        (unsigned long)after.count, now.identifier]);
                next();
            });
        });
    });
}

/// The main bar is a native window toolbar with the default items, and its
/// buttons run their actions and show their state.
static void CheckNativeToolbar(void (^next)(void)) {
    NSWindow *chart = ChartWindows().firstObject;
    NSToolbar *toolbar = chart.toolbar;
    NSMutableArray *names = [NSMutableArray array];
    for (NSToolbarItem *item in toolbar.items) [names addObject:item.itemIdentifier];
    NSString *list = [names componentsJoinedByString:@" "];
    Record(@"toolbar.native", [toolbar.identifier hasPrefix:@"CelesteMainBar"] && toolbar.isVisible,
        toolbar ? toolbar.identifier : @"no toolbar");
    BOOL defaults = YES;
    for (NSString *name in @[ @"action.Calendar", @"action.Search1", @"control.search",
             @"control.timeStep", @"control.timeUnit", @"action.zoomplus", @"action.ShowMark",
             @"action.TelescopeConnect" ])
        if (![names containsObject:name]) defaults = NO;
    Record(@"toolbar.default_items", defaults && names.count >= 20, list);
    Record(@"toolbar.customize_saved", names.count > 0 && ![names containsObject:RemovedItem],
        [NSString stringWithFormat:@"%@ %@", RemovedItem,
            [names containsObject:RemovedItem] ? @"came back" : @"stayed out"]);
    NSToolbarItem *mark = ToolbarItem(chart, @"action.ShowMark");
    NSButton *button = [mark.view isKindOfClass:[NSButton class]] ? (NSButton *)mark.view : nil;
    [mark validate];
    NSInteger before = button.state;
    [button performClick:nil];
    After(1, ^{
        [mark validate];
        NSInteger after = button.state;
        Record(@"toolbar.click_toggles", button != nil && after != before,
            [NSString stringWithFormat:@"state %ld then %ld", (long)before, (long)after]);
        [button performClick:nil];
        After(1, ^{
            [mark validate];
            Record(@"toolbar.click_restores", button.state == before,
                [NSString stringWithFormat:@"state %ld", (long)button.state]);
            next();
        });
    });
}

/// Menu commands that other commands cover on macOS are hidden.
static void CheckHiddenMenus(void (^next)(void)) {
    NSArray *gone = @[ @"full screen", @"edit label", @"toolbar editor", @"reset language",
        @"save configuration now", @"all configuration options", @"reset chart and options" ];
    NSMutableArray *shown = [NSMutableArray array];
    for (NSMenuItem *top in NSApp.mainMenu.itemArray)
        for (NSMenuItem *item in top.submenu.itemArray) {
            NSString *title = [Plain(item.title) lowercaseString];
            if (!item.isHidden && [gone containsObject:title])
                [shown addObject:[NSString stringWithFormat:@"%@ > %@", top.title, item.title]];
        }
    Record(@"menus.hidden", shown.count == 0,
        shown.count ? [shown componentsJoinedByString:@", "] : @"none shown");
    // View > Toolbar > Main menu would empty the Mac menu bar.
    NSString *mainMenu = @"hidden";
    for (NSMenuItem *top in NSApp.mainMenu.itemArray)
        for (NSMenuItem *item in top.submenu.itemArray)
            for (NSMenuItem *sub in item.submenu.itemArray)
                if (!sub.isHidden && [[Plain(sub.title) lowercaseString] hasPrefix:@"main menu"])
                    mainMenu = [NSString stringWithFormat:@"%@ > %@ > %@", top.title, item.title,
                        sub.title];
    Record(@"menus.main_menu_hidden", [mainMenu isEqualToString:@"hidden"], mainMenu);
    // With no telescope connected and no INDI server running, the Telescope
    // menu shows one Slew item and leaves Sync, Track telescope and the INDI
    // control panel unavailable.
    NSMutableArray *telescope = [NSMutableArray array];
    for (NSMenuItem *top in NSApp.mainMenu.itemArray) {
        if (![Plain(top.title) isEqualToString:@"Telescope"]) continue;
        for (NSMenuItem *item in top.submenu.itemArray)
            if (!item.isHidden && !item.isSeparatorItem)
                [telescope addObject:[NSString stringWithFormat:@"%@%@",
                    [Plain(item.title) lowercaseString], item.enabled ? @"" : @" (off)"]];
    }
    // Window has no lock item; Lock chart position follows Position in View.
    NSString *window = @"", *view = @"";
    for (NSMenuItem *top in NSApp.mainMenu.itemArray) {
        NSMutableArray *visible = [NSMutableArray array];
        for (NSMenuItem *item in top.submenu.itemArray)
            if (!item.isHidden && !item.isSeparatorItem)
                [visible addObject:[Plain(item.title) lowercaseString]];
        if ([Plain(top.title) isEqualToString:@"Window"])
            window = [visible componentsJoinedByString:@" | "];
        if ([Plain(top.title) isEqualToString:@"View"])
            view = [visible componentsJoinedByString:@" | "];
    }
    Record(@"menus.window_lock",
        ![window containsString:@"lock"] &&
            [view containsString:@"position | lock chart position"],
        [NSString stringWithFormat:@"Window: %@; View: %@", window, view]);
    // View offers no Trajectories, mouse-mode or distance-measurement item,
    // Toolbar no Edit tool bar (View > Customize edits the bars), and no
    // two separators meet where the items were.
    NSString *bar = @"";
    BOOL doubled = NO;
    for (NSMenuItem *top in NSApp.mainMenu.itemArray) {
        if (![Plain(top.title) isEqualToString:@"View"]) continue;
        BOOL separator = NO;
        for (NSMenuItem *item in top.submenu.itemArray) {
            if (item.isHidden) continue;
            if (item.isSeparatorItem && separator) doubled = YES;
            separator = item.isSeparatorItem;
            if ([[Plain(item.title) lowercaseString] hasPrefix:@"toolbar"]) {
                NSMutableArray *visible = [NSMutableArray array];
                for (NSMenuItem *sub in item.submenu.itemArray)
                    if (!sub.isHidden && !sub.isSeparatorItem)
                        [visible addObject:[Plain(sub.title) lowercaseString]];
                bar = [visible componentsJoinedByString:@" | "];
            }
        }
    }
    Record(@"menus.view_cleanup",
        bar.length > 0 && ![bar containsString:@"edit tool bar"] &&
            ![view containsString:@"trajector"] && ![view containsString:@"mouse mode"] &&
            ![view containsString:@"distance measure"] && !doubled,
        [NSString stringWithFormat:@"Tool Bar: %@; separators doubled: %@; View: %@", bar,
            doubled ? @"yes" : @"no", view]);
    NSString *items = [telescope componentsJoinedByString:@" | "];
    Record(@"menus.telescope_states",
        [telescope containsObject:@"slew"] && ![telescope containsObject:@"abort slew"] &&
            [telescope containsObject:@"sync (off)"] &&
            [telescope containsObject:@"track telescope (off)"] &&
            [telescope containsObject:@"indi control panel (off)"],
        items);
    // Setup is folded into the Chart menu: its windows end Chart after a
    // separator, and Manage tool box script ends View > Tool box.
    NSString *setup = @"hidden", *chart = @"", *toolbox = @"";
    for (NSMenuItem *top in NSApp.mainMenu.itemArray) {
        NSString *name = Plain(top.title);
        NSMutableArray *visible = [NSMutableArray array];
        for (NSMenuItem *item in top.submenu.itemArray) {
            if (item.isHidden) continue;
            [visible addObject:item.isSeparatorItem ? @"-" : Plain(item.title)];
            if ([name isEqualToString:@"View"] && [Plain(item.title) isEqualToString:@"Tool box"]) {
                NSMutableArray *box = [NSMutableArray array];
                for (NSMenuItem *sub in item.submenu.itemArray)
                    if (!sub.isHidden) [box addObject:sub.isSeparatorItem ? @"-" : Plain(sub.title)];
                toolbox = [box componentsJoinedByString:@" | "];
            }
        }
        if ([name isEqualToString:@"Setup"] && !top.isHidden)
            setup = [visible componentsJoinedByString:@" | "];
        if ([name isEqualToString:@"Chart"]) chart = [visible componentsJoinedByString:@" | "];
    }
    // Setup > Calendar's one setting is in Date, Time, & Calendar, and
    // Update's are in Settings > Data.
    NSString *windows = @"- | Date, Time, & Calendar | Observatory | Chart Features | Catalog | "
                         "Solar System | Display | Pictures";
    Record(@"menus.setup_folded",
        [setup isEqualToString:@"hidden"] && [chart hasSuffix:windows] &&
            [toolbox hasSuffix:@"- | Manage tool box script"],
        [NSString stringWithFormat:@"Setup %@; Chart ends %@; Tool box %@", setup,
            chart.length > windows.length ? [chart substringFromIndex:chart.length - windows.length]
                                          : chart, toolbox]);
    next();
}

/// The chart print job (CDCChartPrint) while its sheet is shown.
@protocol CelesteChartPrint
- (BOOL)isRunning;
- (NSInteger)drawCount;
- (NSWindow *)sheetParent;
- (NSViewController *)accessory;
- (BOOL)writePDFTo:(NSString *)path jobTitle:(NSString *)title;
@end

/// Runs block with the first chart window's sheet once one is shown, or with
/// nil after timeout seconds.
static void WhenSheet(NSWindow *window, NSTimeInterval timeout, void (^block)(NSWindow *)) {
    if (window.attachedSheet || timeout <= 0) {
        block(window.attachedSheet);
        return;
    }
    After(0.25, ^{ WhenSheet(window, timeout - 0.25, block); });
}

/// Runs block once the print job has drawn the page, or after timeout seconds.
static void WhenDrawn(id<CelesteChartPrint> job, NSTimeInterval timeout, void (^block)(void)) {
    if (job.drawCount > 0 || timeout <= 0) {
        block();
        return;
    }
    After(0.25, ^{ WhenDrawn(job, timeout - 0.25, block); });
}

/// File > Print shows the macOS print panel as a sheet on the chart window,
/// with a Celeste section and a preview Celeste draws; Cancel closes it. The
/// chart written to a PDF is kept as print.pdf for a look. File > Print Preview
/// and Printer setup are hidden, with no Page Setup in their place.
static void CheckPrintPanel(void (^next)(void)) {
    NSMenuItem *preview = FindMenuItem(NSApp.mainMenu, @"Print Preview", NULL);
    NSMenuItem *setup = FindMenuItem(NSApp.mainMenu, @"Page Setup", NULL);
    NSMenuItem *printer = FindMenuItem(NSApp.mainMenu, @"Printer setup", NULL);
    Record(@"print.menus", (!preview || preview.isHidden) && (!setup || setup.isHidden)
            && (!printer || printer.isHidden),
        [NSString stringWithFormat:@"preview %@, page setup %@, printer setup %@",
            preview ? (preview.isHidden ? @"hidden" : @"shown") : @"none",
            setup ? (setup.isHidden ? @"hidden" : @"shown") : @"none",
            printer ? (printer.isHidden ? @"hidden" : @"shown") : @"none"]);
    NSWindow *chart = ChartWindows().firstObject;
    PutInFront(chart);
    // Celeste's own Print window is modal and would run inside the menu
    // command, so the wait is queued before the menu is opened.
    __block BOOL opened = NO;
    After(0.5, ^{ WhenSheet(chart, 15, ^(NSWindow *sheet) {
        id<CelesteChartPrint> job = [NSClassFromString(@"CDCChartPrint") valueForKey:@"current"];
        Record(@"print.sheet", opened && sheet && job.isRunning && job.sheetParent == chart,
            [NSString stringWithFormat:@"menu %d, sheet %@, job %@, modal %@", opened,
                sheet.className ?: @"none", job ? @"running" : @"none",
                NSApp.modalWindow.title ?: @"none"]);
        if (!sheet || !job) {
            // Close Celeste's own Print window, if that is what opened.
            NSWindow *modal = NSApp.modalWindow;
            [(modal ? Button(modal, @"Cancel") : nil) performClick:nil];
            for (NSString *name in @[ @"print.celeste_section", @"print.preview_draws_chart",
                     @"print.cancel", @"print.pdf" ])
                Record(name, NO, @"no print sheet");
            After(1, next);
            return;
        }
        Record(@"print.celeste_section", [job.accessory.title isEqualToString:@"Celeste"],
            job.accessory.title ?: @"no section");
        WhenDrawn(job, 15, ^{
            Record(@"print.preview_draws_chart", job.drawCount > 0,
                [NSString stringWithFormat:@"%ld draws", (long)job.drawCount]);
            NSButton *cancel = Button(sheet, @"Cancel");
            if (cancel) MouseClick(cancel);
            After(2, ^{
                Record(@"print.cancel", cancel && !chart.attachedSheet && !job.isRunning,
                    cancel ? WindowList() : @"no Cancel button");
                NSString *pdf = [WorkDir stringByAppendingPathComponent:@"print.pdf"];
                BOOL written = [job writePDFTo:pdf jobTitle:@"Chart"];
                unsigned long long size = [[[NSFileManager defaultManager]
                    attributesOfItemAtPath:pdf error:NULL] fileSize];
                // A chart of lines and labels, not an empty page (about 1 KB).
                Record(@"print.pdf", written && size > 20000,
                    [NSString stringWithFormat:@"written %d, %llu bytes", written, size]);
                next();
            });
        });
    }); });
    opened = OpenMenuItem(@"File", @"Print");
}

// The Advanced Search panel (CDCAdvancedSearch).
@protocol CelesteAdvancedSearch <NSObject>
@property(readonly) NSWindow *panel;
@property(readonly) BOOL isShown;
@property(readonly) NSInteger kind;
@property(readonly) NSString *message;
@property(readonly) NSInteger searchCount;
@property(readonly) NSArray<NSString *> *shownNames;
@property(readonly) NSSearchField *filterField;
@property(readonly) NSTextField *idField;
@property(readonly) NSButton *infoButton;
- (void)selectKind:(NSInteger)kind;
- (void)findInfo:(id)sender;
- (void)filterChanged:(id)sender;
- (void)find:(id)sender;
- (void)closePanel;
@end

/// Edit > Advanced search opens the floating Find panel. Jupiter, chosen in the
/// planets' filtered list, is found and the panel stays open; a catalog number
/// that does not exist is said in the panel, with no alert. Celeste's own
/// search window is modal and would run inside the menu command, so the check
/// is queued before the menu is opened.
static void CheckSearchPanel(void (^next)(void)) {
    __block BOOL opened = NO;
    After(1, ^{
        id<CelesteAdvancedSearch> search =
            [NSClassFromString(@"CDCAdvancedSearch") valueForKey:@"current"];
        NSWindow *panel = search.panel;
        BOOL floating = [panel isKindOfClass:[NSPanel class]] && ((NSPanel *)panel).isFloatingPanel;
        Record(@"search.panel", opened && search.isShown && floating && !NSApp.modalWindow,
            [NSString stringWithFormat:@"menu %d, panel %@, floating %d, modal %@", opened,
                search ? (search.isShown ? @"shown" : @"hidden") : @"none", floating,
                NSApp.modalWindow.title ?: @"none"]);
        if (!search.isShown) {
            // Close Celeste's own search window, if that is what opened.
            NSWindow *modal = NSApp.modalWindow;
            [(modal ? Button(modal, @"Cancel") : nil) performClick:nil];
            for (NSString *name in @[ @"search.find_planet", @"search.object_details",
                     @"search.info_needs_object", @"search.miss_in_panel", @"search.close" ])
                Record(name, NO, @"no search panel");
            After(1, next);
            return;
        }
        // Planets (the search window's kind 8), filtered by the panel.
        [search selectKind:8];
        search.filterField.stringValue = @"Jup";
        [search filterChanged:nil];
        NSArray *names = search.shownNames;
        NSInteger before = search.searchCount;
        [search find:nil];
        Record(@"search.find_planet",
            search.kind == 8 && [names isEqualToArray:@[ @"Jupiter" ]] &&
                search.searchCount == before + 1 && search.message.length == 0 && search.isShown,
            [NSString stringWithFormat:@"kind %ld, names %@, message '%@', shown %d", (long)search.kind,
                [names componentsJoinedByString:@","], search.message, search.isShown]);
        // Object Info for Jupiter opens Object Details beside the panel.
        BOOL infoAvailable = search.infoButton.isEnabled;
        [search findInfo:nil];
        After(1, ^{
            NSWindow *details = nil;
            for (NSWindow *window in NSApp.windows)
                if (window.isVisible && [window.title isEqualToString:@"Object Details"])
                    details = window;
            // LCL keeps a hidden button's view, hidden.
            NSButton *close = details ? Button(details, @"Close") : nil;
            Record(@"search.object_details",
                infoAvailable && [search.infoButton.title isEqualToString:@"Object Info"] &&
                    details && Button(details, @"Center on Object") &&
                    Button(details, @"View Neighbor") &&
                    (!close || close.isHiddenOrHasHiddenAncestor) &&
                    !Button(details, @"Center Object"),
                [NSString stringWithFormat:@"available %d, title %@, windows %@", infoAvailable,
                    search.infoButton.title, WindowList()]);
            [details performClose:nil];
            // Nebulae (kind 0): Object Info waits for a number; then a number no
            // catalog has.
            [search selectKind:0];
            Record(@"search.info_needs_object", !search.infoButton.isEnabled,
                search.infoButton.isEnabled ? @"available with no number" : @"unavailable");
            search.idField.stringValue = @"NGC 99999";
            [search find:nil];
            After(0.5, ^{
                Record(@"search.miss_in_panel",
                    search.message.length > 0 && search.isShown && !NSApp.modalWindow,
                    [NSString stringWithFormat:@"message '%@', shown %d, modal %@", search.message,
                        search.isShown, NSApp.modalWindow.title ?: @"none"]);
                [search closePanel];
                After(0.5, ^{
                    Record(@"search.close", !search.isShown, search.isShown ? @"still shown" : @"closed");
                    next();
                });
            });
        });
    });
    opened = OpenMenuItem(@"Edit", @"Advanced search");
}

/// The visible window titled title, or nil.
static NSWindow *WindowTitled(NSString *title) {
    for (NSWindow *window in NSApp.windows)
        if (window.isVisible && [window.title isEqualToString:title]) return window;
    return nil;
}

/// Saves window's content, drawn in-process, as name in the work folder for a
/// look; no screen capture.
static void SaveWindowImage(NSWindow *window, NSString *name) {
    // The frame view, which draws the window's background: alone, the
    // content view of a SwiftUI form leaves its backgrounds black.
    NSView *view = window.contentView.superview ?: window.contentView;
    if (!view) return;
    NSBitmapImageRep *rep = [view bitmapImageRepForCachingDisplayInRect:view.bounds];
    [view cacheDisplayInRect:view.bounds toBitmapImageRep:rep];
    [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}]
        writeToFile:[WorkDir stringByAppendingPathComponent:name] atomically:YES];
}

/// Object Info for Jupiter opens Object Details, whose buttons sit in a bar
/// along the bottom; View Neighbor opens Neighbor Information, which shows no
/// Close button. Both windows are kept as details.png and neighbor.png.
static void CheckNeighborWindow(void (^next)(void)) {
    OpenMenuItem(@"Edit", @"Advanced search");
    id<CelesteAdvancedSearch> search =
        [NSClassFromString(@"CDCAdvancedSearch") valueForKey:@"current"];
    [search selectKind:8];
    search.filterField.stringValue = @"Jup";
    [search filterChanged:nil];
    [search findInfo:nil];
    After(1, ^{
        NSWindow *details = WindowTitled(@"Object Details");
        NSButton *center = details ? Button(details, @"Center on Object") : nil;
        NSButton *neighbor = details ? Button(details, @"View Neighbor") : nil;
        CGFloat height = details.contentView.bounds.size.height;
        CGFloat y = [center convertRect:center.bounds toView:nil].origin.y;
        SaveWindowImage(details, @"details.png");
        Record(@"details.bottom_bar", center && neighbor && y < height / 4,
            [NSString stringWithFormat:@"button at %.0f of %.0f, windows %@", y, height,
                WindowList()]);
        [neighbor performClick:nil];
        After(1.5, ^{
            NSWindow *list = WindowTitled(@"Neighbor Information");
            NSButton *close = list ? Button(list, @"Close") : nil;
            SaveWindowImage(list, @"neighbor.png");
            Record(@"neighbor.window",
                list && (!close || close.isHiddenOrHasHiddenAncestor) &&
                    !WindowTitled(@"Information"),
                [NSString stringWithFormat:@"close %@, windows %@",
                    close ? (close.isHiddenOrHasHiddenAncestor ? @"hidden" : @"shown") : @"none",
                    WindowList()]);
            // Close the list under either title, so a failure leaves no window
            // in front of the charts for the next checks.
            [(list ?: WindowTitled(@"Information")) performClose:nil];
            [details performClose:nil];
            [search closePanel];
            After(0.5, next);
        });
    });
}

static NSMenuItem *UpdateItem(NSString *prefix);

/// View > Clock opens the clock beside the chart without LCL's "Can not
/// focus" error: with the charts in window tabs the main form is hidden, so
/// the chart's window takes the focus back instead.
static void CheckClock(void (^next)(void)) {
    NSMenuItem *clock = ViewItem(@"clock");
    if (!clock) {
        Record(@"view.clock", NO, @"no Clock item in View");
        next();
        return;
    }
    __block BOOL done = NO;
    After(2, ^{
        if (done) return;
        done = YES;
        NSWindow *shown = WindowTitled(@"Clock");
        if (shown) SaveWindowImage(shown, @"clock.png");
        // QA found a red-on-black tool window under a light title bar; it is
        // now a standard window showing the SwiftUI clock.
        BOOL hosted = NO;
        for (NSView *view in ViewsOf(shown, [NSView class]))
            if ([NSStringFromClass(view.class) containsString:@"NSHostingView"]) hosted = YES;
        BOOL utility = (shown.styleMask & NSWindowStyleMaskUtilityWindow) != 0;
        Record(@"view.clock_native", shown && hosted && !utility,
            [NSString stringWithFormat:@"hosted %d, utility %d", hosted, utility]);
        // Tool box > All configuration options is upstream's settings panel,
        // which macOS keeps in Settings; the GRS item had a stray colon.
        BOOL allConfig = NO, toolbox = NO;
        NSMenuItem *box = ViewItem(@"tool box");
        for (NSMenuItem *item in box.submenu.itemArray) {
            toolbox = YES;
            if (!item.isHidden && [Plain(item.title) hasPrefix:@"All configuration"]) allConfig = YES;
        }
        Record(@"view.toolbox_no_all_config", toolbox && !allConfig,
            [NSString stringWithFormat:@"tool box %d, all configuration shown %d", toolbox,
                allConfig]);
        NSMenuItem *grs = UpdateItem(@"update jupiter grs");
        Record(@"update.grs_caption", grs && ![grs.title hasSuffix:@":"],
            [NSString stringWithFormat:@"title %@", grs.title]);
        NSWindow *modal = NSApp.modalWindow;
        NSWindow *key = NSApp.keyWindow;
        Record(@"view.clock", shown && !modal,
            [NSString stringWithFormat:@"clock %@, modal %@, key %@, windows %@",
                shown ? @"shown" : @"missing", modal ? modal.title : @"none",
                key ? key.title : @"none", WindowList()]);
        if (modal) [NSApp abortModal];
        OpenMenuItemIn(clock.menu, @"View", Plain(clock.title));
        After(0.5, next);
    });
    OpenMenuItemIn(clock.menu, @"View", Plain(clock.title));
}

static NSString *Shown(NSWindow *window, NSString *title);

/// The visible window whose title starts with prefix; Calendar's title
/// carries the time and the zone after the name.
static NSWindow *WindowStarting(NSString *prefix) {
    for (NSWindow *window in NSApp.windows)
        if (window.isVisible && [window.title hasPrefix:prefix]) return window;
    return nil;
}

/// A button hidden before the window first showed has no NSView ("none");
/// both that and "hidden" mean the user cannot see it.
static BOOL Gone(NSWindow *window, NSString *title) {
    return window && ![Shown(window, title) isEqualToString:@"shown"];
}

static NSString *Shown(NSWindow *window, NSString *title) {
    NSButton *button = window ? Button(window, title) : nil;
    if (!button) return @"none";
    return button.isHiddenOrHasHiddenAncestor ? @"hidden" : @"shown";
}

/// Calendar, Mosaic and Object List close from the title bar, without a
/// Close button; Mosaic has no Clear and keeps Load and Save; Pole
/// precession's button reads Draw.
static void CheckWindowButtons(void (^next)(void)) {
    OpenMenuItem(@"View", @"Calendar");
    After(2, ^{
        NSWindow *calendar = WindowStarting(@"Calendar");
        SaveWindowImage(calendar, @"calendar.png");
        Record(@"view.calendar_buttons",
            Gone(calendar, @"Close") &&
                [Shown(calendar, @"Refresh") isEqualToString:@"shown"],
            [NSString stringWithFormat:@"close %@, windows %@", Shown(calendar, @"Close"),
                WindowList()]);
        [calendar performClose:nil];
        OpenMenuItem(@"View", @"Mosaic");
        After(2, ^{
            NSWindow *mosaic = WindowTitled(@"Mosaic");
            NSButton *load = mosaic ? Button(mosaic, @"Load") : nil;
            NSButton *save = mosaic ? Button(mosaic, @"Save") : nil;
            SaveWindowImage(mosaic, @"mosaic.png");
            Record(@"view.mosaic_buttons",
                Gone(mosaic, @"Close") && Gone(mosaic, @"Clear") &&
                    [Shown(mosaic, @"Load") isEqualToString:@"shown"] &&
                    [Shown(mosaic, @"Save") isEqualToString:@"shown"] &&
                    NSMinX(load.frame) < NSMinX(save.frame),
                [NSString stringWithFormat:@"close %@, clear %@, load %@ at %.0f, save %@ at %.0f",
                    Shown(mosaic, @"Close"), Shown(mosaic, @"Clear"), Shown(mosaic, @"Load"),
                    NSMinX(load.frame), Shown(mosaic, @"Save"), NSMinX(save.frame)]);
            [mosaic performClose:nil];
            OpenMenuItem(@"View", @"Pole precession");
            After(2, ^{
                NSWindow *pole = WindowTitled(@"Pole precession");
                SaveWindowImage(pole, @"pole-precession.png");
                Record(@"view.pole_draw",
                    pole && [Shown(pole, @"Draw") isEqualToString:@"shown"] &&
                        [Shown(pole, @"Apply") isEqualToString:@"none"],
                    [NSString stringWithFormat:@"draw %@, apply %@, windows %@",
                        Shown(pole, @"Draw"), Shown(pole, @"Apply"), WindowList()]);
                [pole performClose:nil];
                OpenMenuItem(@"View", @"Object list");
                After(2, ^{
                    NSWindow *list = WindowTitled(@"Object List");
                    SaveWindowImage(list, @"object-list.png");
                    Record(@"view.object_list",
                        list && ![Shown(list, @"Close") isEqualToString:@"shown"],
                        [NSString stringWithFormat:@"close %@, windows %@",
                            Shown(list, @"Close"), WindowList()]);
                    [(list ?: WindowTitled(@"Info")) performClose:nil];
                    After(0.5, next);
                });
            });
        });
    });
}

static NSString *ButtonState(NSWindow *window, NSString *title) {
    NSButton *button = window ? Button(window, title) : nil;
    if (!button) return @"none";
    return button.isHiddenOrHasHiddenAncestor ? @"hidden" : @"shown";
}

static NSString *FieldTexts(NSWindow *window) {
    NSMutableArray *texts = [NSMutableArray array];
    for (NSTextField *field in ViewsOf(window, [NSTextField class]))
        if (field.isEditable && !field.isHiddenOrHasHiddenAncestor)
            [texts addObject:field.stringValue];
    return [texts componentsJoinedByString:@" "];
}

static BOOL NoDialogButtons(NSWindow *window) {
    for (NSString *title in @[ @"OK", @"Apply", @"Cancel" ])
        if ([ButtonState(window, title) isEqualToString:@"shown"]) return NO;
    return YES;
}

/// Set FOV and Position have no OK, Apply or Cancel. Moving Set FOV's
/// slider changes the chart's field of view by itself: the window opened
/// again shows the new field, as it starts from the chart's.
static void CheckLiveFov(void (^next)(void)) {
    __block NSString *moved = @"";
    After(2, ^{
        NSWindow *zoom = WindowTitled(@"Set FOV");
        NSString *before = FieldTexts(zoom);
        NSSlider *slider = ViewsOf(zoom, [NSSlider class]).firstObject;
        BOOL buttons = zoom && NoDialogButtons(zoom);
        SaveWindowImage(zoom, @"set-fov.png");
        if (slider) {
            slider.doubleValue = slider.minValue + (slider.maxValue - slider.minValue) * 0.3;
            [slider sendAction:slider.action to:slider.target];
        }
        After(1.5, ^{
            moved = FieldTexts(zoom);
            [zoom performClose:nil];
            After(1.5, ^{
                After(2, ^{
                    NSWindow *again = WindowTitled(@"Set FOV");
                    NSString *reopened = FieldTexts(again);
                    Record(@"view.set_fov_live",
                        buttons && slider && moved.length && ![moved isEqualToString:before] &&
                            [reopened isEqualToString:moved],
                        [NSString stringWithFormat:
                            @"buttons %@, field %@ -> %@, reopened %@",
                            buttons ? @"none" : @"shown", before, moved, reopened]);
                    [again performClose:nil];
                    After(1.5, ^{
                        After(2, ^{
                            NSWindow *position = WindowTitled(@"Position");
                            SaveWindowImage(position, @"position.png");
                            Record(@"view.position_live", position && NoDialogButtons(position),
                                [NSString stringWithFormat:@"OK %@, Apply %@, Cancel %@",
                                    ButtonState(position, @"OK"),
                                    ButtonState(position, @"Apply"),
                                    ButtonState(position, @"Cancel")]);
                            [position performClose:nil];
                            After(1, next);
                        });
                        // Modal: returns once the window above closes it.
                        OpenMenuItem(@"View", @"Position");
                    });
                });
                OpenMenuItem(@"View", @"Set FOV");
            });
        });
    });
    OpenMenuItem(@"View", @"Set FOV");
}

/// Edit > Find (Command-F) puts the cursor in the front chart window's search
/// field; Edit > Advanced search has Shift-Command-F.
/// View > Solar System Information shows a SwiftUI sidebar beside the
/// picture: a view list, the time bar's buttons and the window's options.
/// Picking Jupiter changes the view; Play turns into Pause while time plays.
/// Help > Copy Diagnostic Report puts a report on the clipboard and says so.
/// The report gives the versions and the always-on log (each launch is
/// logged), and the home folder appears only as ~.
static void CheckDiagnostics(void (^next)(void)) {
    [[NSPasteboard generalPasteboard] clearContents];
    NSString *home = NSProcessInfo.processInfo.environment[@"HOME"] ?: NSHomeDirectory();
    NSString *logPath = [home stringByAppendingPathComponent:
        @"Library/Application Support/Celeste/diagnostics.log"];
    // The confirmation is modal, so its check runs from a timer while the
    // menu action waits for it.
    After(2, ^{
        NSWindow *alert = nil;
        for (NSWindow *window in NSApp.windows) {
            if (!window.isVisible || !Button(window, @"OK")) continue;
            for (NSTextField *text in ViewsOf(window, [NSTextField class]))
                if ([text.stringValue containsString:@"clipboard"]) alert = window;
        }
        NSString *report =
            [[NSPasteboard generalPasteboard] stringForType:NSPasteboardTypeString] ?: @"";
        NSString *log = [NSString stringWithContentsOfFile:logPath
                                                  encoding:NSUTF8StringEncoding
                                                     error:nil] ?: @"";
        BOOL ok = alert && [report hasPrefix:@"Celeste diagnostic report"] &&
            [report containsString:@"\nmacOS "] && [report containsString:@"Recent events:"] &&
            [report containsString:@"Started: Celeste"] &&
            ![report containsString:[home stringByAppendingString:@"/"]] &&
            [log containsString:@"Report: Copied from the Help menu"];
        Record(@"help.copy_diagnostic_report", ok,
            [NSString stringWithFormat:@"alert %@, report %lu chars, first line %@, log %lu bytes",
                alert ? @"yes" : @"no", (unsigned long)report.length,
                [report componentsSeparatedByString:@"\n"].firstObject,
                (unsigned long)log.length]);
        NSButton *button = Button(alert, @"OK");
        // A posted click doesn't reach NSAlert buttons; press it directly.
        [button performClick:nil];
        After(1, next);
    });
    if (!OpenMenuItem(@"Help", @"Copy Diagnostic Report"))
        Record(@"help.copy_diagnostic_report_item", NO, @"no Help > Copy Diagnostic Report");
}

/// Clicks the view named identifier in window, if it is there.
static BOOL ClickNamed(NSWindow *window, NSString *identifier) {
    NSView *view = Identified(window, identifier);
    if (!view) return NO;
    Click(window, view);
    return YES;
}

/// Runs done(YES) once test holds, checking every second up to tries times.
static void Until(int tries, BOOL (^test)(void), void (^done)(BOOL)) {
    if (test()) { done(YES); return; }
    if (tries <= 0) { done(NO); return; }
    After(1, ^{ Until(tries - 1, test, done); });
}

/// Update > Manage Object Catalog: a SwiftUI window with a sidebar of kinds
/// and no Close or Open Catalog Setup button. SH 2 (15 KB) is installed
/// with its row's Install button, then removed with Remove… and the
/// confirmation's Remove button, and its files come and go. The row
/// buttons are Mac push buttons named for their catalog, and each sidebar
/// item has an empty view named for it underneath.
/// The Data menu's item (upstream's Update menu) whose plain title, in lower
/// case, begins with prefix.
static NSMenuItem *UpdateItem(NSString *prefix) {
    for (NSMenuItem *top in NSApp.mainMenu.itemArray) {
        if (![Plain(top.title) isEqualToString:@"Data"]) continue;
        [top.submenu update];
        for (NSMenuItem *item in top.submenu.itemArray)
            if ([Plain(item.title).lowercaseString hasPrefix:prefix]) return item;
    }
    return nil;
}

/// A visible alert whose text includes text, or nil.
static NSWindow *AlertSaying(NSString *text) {
    for (NSWindow *window in NSApp.windows) {
        if (!window.isVisible) continue;
        for (NSTextField *field in ViewsOf(window, [NSTextField class]))
            if ([field.stringValue containsString:text]) return window;
    }
    return nil;
}

/// Runs Update > item (by title prefix) and waits for the alert that ends it.
/// Upstream opened Solar System or the Calendar for these and closed them
/// again, with a download dialog per file; QA could not tell what happened.
/// Now one "Updating …" window shows the steps, nothing else opens, and an
/// alert says what was updated.
static void CheckDataUpdate(NSString *name, NSString *prefix, NSString *title,
    NSString *done, NSString *what, void (^next)(void)) {
    NSString *home = NSProcessInfo.processInfo.environment[@"HOME"] ?: NSHomeDirectory();
    NSString *logPath = [home stringByAppendingPathComponent:
        @"Library/Application Support/Celeste/diagnostics.log"];
    NSMenuItem *item = UpdateItem(prefix);
    Log(@"update %@: item %@", name, Plain(item.title));
    __block BOOL progress = NO, borrowed = NO;
    __block NSMutableSet *seen = [NSMutableSet set];
    // The item runs the whole update and its alert before it returns, so the
    // watch starts first and the item runs from a timer.
    if (item)
        After(0.2, ^{ [item.menu performActionForItemAtIndex:[item.menu indexOfItem:item]]; });
    Until(180, ^BOOL {
        for (NSWindow *window in NSApp.windows) {
            if (!window.isVisible) continue;
            if ([window.title isEqualToString:title]) progress = YES;
            if ([window.title hasPrefix:@"Solar System"] || [window.title hasPrefix:@"Calendar"] ||
                [window.title hasPrefix:@"Date, Time"])
                borrowed = YES;
            if (window.title.length) [seen addObject:window.title];
        }
        return AlertSaying(done) != nil || AlertSaying(@"couldn") != nil ||
            AlertSaying(@"browser security check") != nil;
    }, ^(BOOL ended) {
        // ap-i.net's host may ask for a browser check, which only a person
        // can pass: the update can't be tested now, which isn't a failure.
        NSWindow *check = AlertSaying(@"browser security check");
        if (check) {
            [Button(check, @"Cancel") performClick:nil];
            Skip([NSString stringWithFormat:@"update.data_%@", name],
                @"the server asked for a browser security check");
            After(2, next);
            return;
        }
        NSWindow *alert = AlertSaying(done);
        NSWindow *failure = AlertSaying(@"couldn");
        NSMutableArray *texts = [NSMutableArray array];
        for (NSTextField *field in ViewsOf(alert ?: failure, [NSTextField class]))
            if (field.stringValue.length) [texts addObject:field.stringValue];
        NSString *log = [NSString stringWithContentsOfFile:logPath
            encoding:NSUTF8StringEncoding error:nil] ?: @"";
        // A small file can download between two looks; the window logs its
        // title as it opens.
        if ([log containsString:[@"Update: " stringByAppendingString:title]]) progress = YES;
        Record([NSString stringWithFormat:@"update.data_%@", name],
            item && ended && alert && progress && !borrowed &&
                [log containsString:[what stringByAppendingString:@" updated"]],
            [NSString stringWithFormat:@"item %@, progress %d, borrowed %d, texts %@, windows %@",
                Plain(item.title), progress, borrowed, [texts componentsJoinedByString:@" | "],
                [seen.allObjects componentsJoinedByString:@", "]]);
        // A posted click doesn't reach NSAlert buttons; press it directly.
        NSButton *ok = Button(alert ?: failure, @"OK");
        [ok performClick:nil];
        After(1, next);
    });
}

/// Stop ends an update with no alert: the window closes and the log says so.
static void CheckDataUpdateStop(void (^next)(void)) {
    NSString *home = NSProcessInfo.processInfo.environment[@"HOME"] ?: NSHomeDirectory();
    NSString *logPath = [home stringByAppendingPathComponent:
        @"Library/Application Support/Celeste/diagnostics.log"];
    NSMenuItem *item = UpdateItem(@"update asteroids");
    if (item)
        After(0.2, ^{ [item.menu performActionForItemAtIndex:[item.menu indexOfItem:item]]; });
    __block NSWindow *window = nil;
    Until(20, ^BOOL {
        for (NSWindow *candidate in NSApp.windows)
            if (candidate.isVisible && [candidate.title isEqualToString:@"Updating Asteroid Elements"])
                window = candidate;
        return window && Identified(window, @"update.stop") != nil;
    }, ^(BOOL shown) {
        NSButton *stop = (NSButton *)Identified(window, @"update.stop");
        [stop performClick:nil];
        Until(30, ^BOOL { return !window.isVisible; }, ^(BOOL closed) {
            NSString *log = [NSString stringWithContentsOfFile:logPath
                encoding:NSUTF8StringEncoding error:nil] ?: @"";
            BOOL alert = AlertSaying(@"Asteroid elements are up to date") != nil ||
                AlertSaying(@"couldn") != nil;
            Record(@"update.data_stop",
                item && shown && closed && !alert &&
                    [log containsString:@"asteroid elements: stopped by the user"],
                [NSString stringWithFormat:@"item %@, shown %d, closed %d, alert %d",
                    Plain(item.title), shown, closed, alert]);
            for (NSWindow *other in NSApp.windows) {
                NSButton *ok = other.isVisible ? Button(other, @"OK") : nil;
                if (ok && alert) [ok performClick:nil];
            }
            After(1, next);
        });
    });
}

/// ap-i.net's host can answer with a browser security check (a captcha)
/// instead of the file, which waiting and retrying can't pass. The update
/// says so at once, offers the browser and a file, and Cancel ends it
/// quietly. The run's comet list points at a local server sending that page.
static void CheckSecurityCheck(void (^next)(void)) {
    NSString *home = NSProcessInfo.processInfo.environment[@"HOME"] ?: NSHomeDirectory();
    NSString *logPath = [home stringByAppendingPathComponent:
        @"Library/Application Support/Celeste/diagnostics.log"];
    // Satellites, whose first source is a local captcha page: comets and
    // asteroids now go to NASA/JPL instead of offering the browser.
    NSMenuItem *item = UpdateItem(@"update artificial");
    Log(@"update security check: item %@", Plain(item.title));
    if (item)
        After(0.2, ^{ [item.menu performActionForItemAtIndex:[item.menu indexOfItem:item]]; });
    NSDate *start = [NSDate date];
    // Under 15 s: a retry would wait that long before the alert.
    Until(12, ^BOOL { return AlertSaying(@"browser security check") != nil; }, ^(BOOL asked) {
        NSTimeInterval took = -start.timeIntervalSinceNow;
        NSWindow *alert = AlertSaying(@"browser security check");
        NSButton *browser = Button(alert, @"Open in Browser");
        NSButton *choose = Button(alert, @"Choose File");
        NSButton *cancel = Button(alert, @"Cancel");
        BOOL steps = AlertSaying(@"Save the file check.txt") != nil;
        [cancel performClick:nil];
        Until(10, ^BOOL {
            for (NSWindow *window in NSApp.windows)
                if (window.isVisible && [window.title isEqualToString:@"Updating Satellite Elements"])
                    return NO;
            return YES;
        }, ^(BOOL closed) {
            NSString *log = [NSString stringWithContentsOfFile:logPath
                encoding:NSUTF8StringEncoding error:nil] ?: @"";
            BOOL failure = AlertSaying(@"couldn") != nil;
            Record(@"update.security_check",
                item && asked && browser && choose && cancel && steps && closed && !failure &&
                    [log containsString:@"Security check page instead of"] &&
                    [log containsString:@"Security check: cancelled by the user"] &&
                    ![log containsString:@"Server busy, trying again"],
                [NSString stringWithFormat:@"asked %d after %.1fs, buttons %d%d%d, steps %d, "
                    @"closed %d, failure alert %d", asked, took, browser != nil, choose != nil,
                    cancel != nil, steps, closed, failure]);
            if (failure) [Button(AlertSaying(@"couldn"), @"OK") performClick:nil];
            // The browser now has the file: the local source serves a real
            // TLE, so the satellite update that follows can finish.
            NSString *dir = NSProcessInfo.processInfo.environment[@"CELESTE_E2E_DIR"];
            [@"ISS (ZARYA)\n"
              "1 25544U 98067A   08264.51782528 -.00002182  00000-0 -11606-4 0  2927\n"
              "2 25544  51.6416 247.4627 0006703 130.5360 325.0288 15.72125391563537\n"
                writeToFile:[dir stringByAppendingPathComponent:@"web/check.txt"]
                atomically:YES encoding:NSASCIIStringEncoding error:nil];
            After(1, next);
        });
    });
}

/// Comet elements whose configured source answers with a security check
/// page now come from the NASA/JPL Small-Body Database: no browser detour,
/// no failure alert, and the done message says where they came from.
static void CheckJplFallback(void (^next)(void)) {
    NSString *home = NSProcessInfo.processInfo.environment[@"HOME"] ?: NSHomeDirectory();
    NSString *logPath = [home stringByAppendingPathComponent:
        @"Library/Application Support/Celeste/diagnostics.log"];
    NSMenuItem *item = UpdateItem(@"update comets");
    Log(@"update jpl fallback: item %@", Plain(item.title));
    if (item)
        After(0.2, ^{ [item.menu performActionForItemAtIndex:[item.menu indexOfItem:item]]; });
    __block BOOL browser = NO;
    Until(180, ^BOOL {
        if (AlertSaying(@"browser security check")) browser = YES;
        return AlertSaying(@"Comet elements are up to date") != nil ||
            AlertSaying(@"couldn") != nil || browser;
    }, ^(BOOL ended) {
        NSWindow *done = AlertSaying(@"Comet elements are up to date");
        NSWindow *failure = AlertSaying(@"couldn");
        BOOL jpl = AlertSaying(@"NASA/JPL Small-Body Database") != nil;
        NSString *log = [NSString stringWithContentsOfFile:logPath
            encoding:NSUTF8StringEncoding error:nil] ?: @"";
        NSRange from = [log rangeOfString:@"comet elements: " options:NSBackwardsSearch];
        NSString *count = from.location == NSNotFound ? @"" :
            [[log substringFromIndex:from.location] componentsSeparatedByString:@"\n"].firstObject;
        Record(@"update.jpl_fallback",
            item && ended && done && jpl && !failure && !browser &&
                [log containsString:@"comet elements: configured sources failed, trying NASA/JPL"] &&
                [log containsString:@"from NASA/JPL"] &&
                [log containsString:@"comet elements updated"],
            [NSString stringWithFormat:@"done %d, says NASA/JPL %d, failure %d, browser %d, %@",
                done != nil, jpl, failure != nil, browser, count]);
        if (browser) [Button(AlertSaying(@"browser security check"), @"Cancel") performClick:nil];
        [Button(done ?: failure, @"OK") performClick:nil];
        After(1, next);
    });
}

/// Update > Spacecraft downloads Horizons state tables and writes each one
/// as an SPK file in the private spk folder, which CALCEPH must accept.
/// The done message counts the spacecraft and no failure alert appears.
static void CheckSpacecraft(void (^next)(void)) {
    NSString *home = NSProcessInfo.processInfo.environment[@"HOME"] ?: NSHomeDirectory();
    NSString *support = [home stringByAppendingPathComponent:@"Library/Application Support/Celeste"];
    NSString *logPath = [support stringByAppendingPathComponent:@"diagnostics.log"];
    NSString *spk = [support stringByAppendingPathComponent:@"spk"];
    NSMenuItem *item = UpdateItem(@"update spacecraft");
    Log(@"update spacecraft: item %@", Plain(item.title));
    if (item)
        After(0.2, ^{ [item.menu performActionForItemAtIndex:[item.menu indexOfItem:item]]; });
    Until(300, ^BOOL {
        return AlertSaying(@"Spacecraft positions are up to date") != nil ||
            AlertSaying(@"couldn") != nil || AlertSaying(@"can't show spacecraft") != nil;
    }, ^(BOOL ended) {
        NSWindow *done = AlertSaying(@"Spacecraft positions are up to date");
        NSWindow *failure = AlertSaying(@"couldn") ?: AlertSaying(@"can't show spacecraft");
        BOOL counted = AlertSaying(@"spacecraft from NASA/JPL Horizons") != nil;
        NSInteger files = 0, valid = 0;
        for (NSString *name in [NSFileManager.defaultManager contentsOfDirectoryAtPath:spk error:nil]) {
            if (![name.pathExtension isEqualToString:@"bsp"]) continue;
            files++;
            NSData *head = [[NSFileHandle fileHandleForReadingAtPath:
                [spk stringByAppendingPathComponent:name]] readDataOfLength:96];
            if (head.length == 96 &&
                [[[NSString alloc] initWithData:[head subdataWithRange:NSMakeRange(0, 8)]
                    encoding:NSASCIIStringEncoding] isEqualToString:@"DAF/SPK "] &&
                [[[NSString alloc] initWithData:[head subdataWithRange:NSMakeRange(88, 8)]
                    encoding:NSASCIIStringEncoding] isEqualToString:@"LTL-IEEE"])
                valid++;
        }
        BOOL jwst = [NSFileManager.defaultManager fileExistsAtPath:
            [spk stringByAppendingPathComponent:@"JWST.bsp"]];
        NSString *log = [NSString stringWithContentsOfFile:logPath
            encoding:NSUTF8StringEncoding error:nil] ?: @"";
        Record(@"update.spacecraft",
            item && ended && done && counted && !failure && jwst && files >= 10 && valid == files &&
                [log containsString:@"spacecraft updated"],
            [NSString stringWithFormat:@"done %d, counted %d, failure %d, files %ld, valid %ld, jwst %d",
                done != nil, counted, failure != nil, (long)files, (long)valid, jwst]);
        [Button(done ?: failure, @"OK") performClick:nil];
        After(1, next);
    });
}

/// The menu item titled title anywhere under menu, or nil.
static NSMenuItem *MenuItemTitled(NSMenu *menu, NSString *title) {
    [menu update];
    for (NSMenuItem *item in menu.itemArray) {
        if ([Plain(item.title) isEqualToString:title]) return item;
        if (item.submenu) {
            NSMenuItem *found = MenuItemTitled(item.submenu, title);
            if (found) return found;
        }
    }
    return nil;
}

/// Chart > Show objects > Show spacecraft turns the spacecraft layer off
/// and on again; Update > Add from JPL Horizons finds Eros, adds it,
/// downloads its positions, then removes it and its file. The window's
/// labels are drawn, not text fields, so the list file and the tables'
/// rows tell what happened.
static void CheckHorizonsBodies(void (^next)(void)) {
    NSString *home = NSProcessInfo.processInfo.environment[@"HOME"] ?: NSHomeDirectory();
    NSString *spk = [home stringByAppendingPathComponent:
        @"Library/Application Support/Celeste/spk"];
    NSString *eros = [spk stringByAppendingPathComponent:@"433 Eros.bsp"];
    NSString *listPath = [spk stringByAppendingPathComponent:@"horizons-bodies.txt"];
    NSString * (^listed)(void) = ^NSString * {
        return [NSString stringWithContentsOfFile:listPath encoding:NSUTF8StringEncoding error:nil] ?: @"";
    };
    NSMenuItem *toggle = MenuItemTitled(NSApp.mainMenu, @"Show spacecraft");
    BOOL before = toggle.state == NSControlStateValueOn;
    if (toggle) [toggle.menu performActionForItemAtIndex:[toggle.menu indexOfItem:toggle]];
    After(1, ^{
        BOOL off = toggle && toggle.state == NSControlStateValueOff;
        if (toggle) [toggle.menu performActionForItemAtIndex:[toggle.menu indexOfItem:toggle]];
        After(1, ^{
            BOOL on = toggle && toggle.state == NSControlStateValueOn;
            Record(@"view.show_spacecraft", toggle && before && off && on,
                [NSString stringWithFormat:@"item %d in %@ > %@, before %d, off %d, on %d",
                    toggle != nil, Plain(toggle.menu.supermenu.title ?: @""), Plain(toggle.menu.title ?: @""),
                    before, off, on]);
            NSMenuItem *add = UpdateItem(@"add from jpl horizons");
            if (add)
                After(0.2, ^{ [add.menu performActionForItemAtIndex:[add.menu indexOfItem:add]]; });
            Until(20, ^BOOL { return ModalTitled(@"Add from JPL Horizons") != nil; }, ^(BOOL shown) {
                NSWindow *window = ModalTitled(@"Add from JPL Horizons");
                NSTextField *query = Field(window, @"");
                query.stringValue = @"Eros";
                // The search runs inside the click, so the rows are there after it.
                [Button(window, @"Search") performClick:nil];
                NSTableView *results = ViewsOf(window, [NSTableView class]).firstObject;
                NSInteger rows = results.numberOfRows;
                SaveWindowImage(window, @"horizons-search.png");
                // An ordinary window: no Done button, and Add downloads at
                // once, inside the click, so it is pressed from a timer.
                BOOL noDone = window && !Button(window, @"Done");
                After(0.2, ^{ [Button(window, @"Add") performClick:nil]; });
                Until(180, ^BOOL {
                    return AlertSaying(@"Added from JPL Horizons") != nil || AlertSaying(@"couldn") != nil;
                }, ^(BOOL ended) {
                    BOOL added = [listed() containsString:@"20000433\ta\tA898 PA\t433 Eros"];
                    Record(@"update.horizons_search",
                        add && shown && query && rows == 1 && added && noDone && window.isVisible,
                        [NSString stringWithFormat:@"item %d, shown %d, field %d, rows %ld, added %d, "
                            "no Done %d, stays open %d", add != nil, shown, query != nil, (long)rows,
                            added, noDone, window.isVisible]);
                    NSWindow *done = AlertSaying(@"Added from JPL Horizons");
                    NSWindow *failure = AlertSaying(@"couldn");
                    NSData *head = [[NSFileHandle fileHandleForReadingAtPath:eros] readDataOfLength:8];
                    BOOL valid = head.length == 8 && [[[NSString alloc] initWithData:head
                        encoding:NSASCIIStringEncoding] isEqualToString:@"DAF/SPK "];
                    Record(@"update.horizons_add", ended && done && !failure && valid &&
                            AlertSaying(@"Charts show 433 Eros") != nil,
                        [NSString stringWithFormat:@"done %d, failure %d, file %d", done != nil,
                            failure != nil, valid]);
                    [Button(done ?: failure, @"OK") performClick:nil];
                    // Removing it deletes its file.
                    After(1, ^{ [add.menu performActionForItemAtIndex:[add.menu indexOfItem:add]]; });
                    Until(20, ^BOOL { return ModalTitled(@"Add from JPL Horizons") != nil; }, ^(BOOL again) {
                        NSWindow *second = ModalTitled(@"Add from JPL Horizons");
                        NSTableView *list = ViewsOf(second, [NSTableView class]).lastObject;
                        NSInteger entries = list.numberOfRows;
                        [list selectRowIndexes:[NSIndexSet indexSetWithIndex:0] byExtendingSelection:NO];
                        After(0.5, ^{
                            NSButton *remove = Button(second, @"Remove");
                            BOOL enabled = remove.isEnabled;
                            [remove performClick:nil];
                            BOOL emptied = ![listed() containsString:@"433 Eros"] && list.numberOfRows == 0;
                            // Remove deletes the file at once, window open.
                            BOOL gone = ![NSFileManager.defaultManager fileExistsAtPath:eros];
                            SaveWindowImage(second, @"horizons-removed.png");
                            // The close button, as a person closes it.
                            NSButton *close = [second standardWindowButton:NSWindowCloseButton];
                            Log(@"horizons close: button %d, enabled %d, closable %d, modal %@",
                                close != nil, close.isEnabled,
                                (second.styleMask & NSWindowStyleMaskClosable) != 0,
                                NSApp.modalWindow.title ?: @"none");
                            if (close) [close performClick:nil];
                            else [second performClose:nil];
                            After(2, ^{
                                Record(@"update.horizons_remove",
                                    again && entries == 1 && enabled && emptied && gone &&
                                        !second.isVisible,
                                    [NSString stringWithFormat:
                                        @"shown %d, entries %ld, enabled %d, emptied %d, file gone %d, "
                                        "closed %d", again, (long)entries, enabled, emptied, gone,
                                        !second.isVisible]);
                                After(1, next);
                            });
                        });
                    });
                });
            });
        });
    });
}

/// On macOS upstream's Update menu is Data, grouped as refreshes of solar
/// system objects, then of time data, then adding and installing objects,
/// then Data Status; each refresh says what it does. QA found the old menu
/// mixed these, read as software updates and named items with bare nouns.
static void CheckDataMenu(void (^next)(void)) {
    NSMutableArray<NSString *> *titles = [NSMutableArray array];
    NSMutableArray<NSString *> *menus = [NSMutableArray array];
    BOOL oldMenu = NO;
    NSMenuItem *all = nil;
    // The menu bar after the app menu: Data before Window and Help.
    for (NSMenuItem *top in NSApp.mainMenu.itemArray)
        if (!top.isHidden && top != NSApp.mainMenu.itemArray.firstObject &&
            Plain(top.title).length)
            [menus addObject:Plain(top.title)];
    NSArray *bar = @[ @"File", @"Edit", @"View", @"Chart", @"Telescope", @"Data", @"Window",
        @"Help" ];
    for (NSMenuItem *top in NSApp.mainMenu.itemArray) {
        if ([Plain(top.title) isEqualToString:@"Update"]) oldMenu = YES;
        if (![Plain(top.title) isEqualToString:@"Data"]) continue;
        [top.submenu update];
        for (NSMenuItem *item in top.submenu.itemArray) {
            if (item.isHidden) continue;
            [titles addObject:item.isSeparatorItem ? @"-" : Plain(item.title)];
            if ([Plain(item.title) isEqualToString:@"Update All"]) all = item;
        }
    }
    NSArray *expected = @[ @"Update All", @"-", @"Update Comets", @"Update Asteroids",
        @"Update Artificial Satellites", @"Update Spacecraft", @"-", @"Update Delta T",
        @"Update Jupiter GRS Longitude", @"-", @"Add from JPL Horizons",
        @"Manage Object Catalog", @"-", @"Data Status" ];
    NSEventModifierFlags flags = all.keyEquivalentModifierMask;
    BOOL shortcut = [all.keyEquivalent.lowercaseString isEqualToString:@"u"] &&
        (flags & NSEventModifierFlagCommand) &&
        ((flags & NSEventModifierFlagShift) || [all.keyEquivalent isEqualToString:@"U"]);
    Record(@"data.menu",
        !oldMenu && [titles isEqualToArray:expected] && shortcut && [menus isEqualToArray:bar],
        [NSString stringWithFormat:@"menu bar %@, old menu %d, shortcut %d (%@, %lu), items %@",
            [menus componentsJoinedByString:@" "], oldMenu, shortcut, all.keyEquivalent,
            (unsigned long)flags, [titles componentsJoinedByString:@" | "]]);
    After(0.5, next);
}

/// The text shown in a view-based table's cell, or "".
static NSString *CellText(NSTableView *table, NSInteger row, NSInteger column) {
    if (row < 0 || row >= table.numberOfRows || column >= table.numberOfColumns) return @"";
    NSView *cell = [table viewAtColumn:column row:row makeIfNecessary:YES];
    if ([cell isKindOfClass:[NSTableCellView class]])
        return ((NSTableCellView *)cell).textField.stringValue ?: @"";
    for (NSTextField *field in ViewsOf((id)cell, [NSTextField class]))
        return field.stringValue ?: @"";
    if ([table.dataSource respondsToSelector:@selector(tableView:objectValueForTableColumn:row:)])
        return [[table.dataSource tableView:table
            objectValueForTableColumn:table.tableColumns[column] row:row] description] ?: @"";
    return @"";
}

/// Clicks a table's column header, as a person sorts by it.
static void ClickHeader(NSTableView *table, NSInteger column) {
    NSTableColumn *tc = table.tableColumns[column];
    if ([table.delegate respondsToSelector:@selector(tableView:didClickTableColumn:)])
        [table.delegate tableView:table didClickTableColumn:tc];
}

/// Data > Data Status lists each kind of data with its state, date, span and
/// source, from the records the updates above left in data-sources.ini.
static void CheckDataStatus(void (^next)(void)) {
    NSString *home = NSProcessInfo.processInfo.environment[@"HOME"] ?: NSHomeDirectory();
    NSString *sources = [[NSString stringWithContentsOfFile:[home stringByAppendingPathComponent:
        @"Library/Application Support/Celeste/data-sources.ini"] encoding:NSUTF8StringEncoding
        error:nil] ?: @"" copy];
    BOOL recorded = [sources containsString:@"[leap-seconds.list]"] &&
        [sources containsString:@"[spacecraft]"] && [sources containsString:@"Updated="];
    NSMenuItem *item = UpdateItem(@"data status");
    if (item)
        After(0.2, ^{ [item.menu performActionForItemAtIndex:[item.menu indexOfItem:item]]; });
    Until(20, ^BOOL { return ModalTitled(@"Data Status") != nil; }, ^(BOOL shown) {
        NSWindow *window = ModalTitled(@"Data Status");
        NSTableView *table = ViewsOf(window, [NSTableView class]).firstObject;
        NSInteger rows = table.numberOfRows;
        BOOL buttons = Button(window, @"Update") && Button(window, @"Update All") &&
            Button(window, @"Open Source") && Button(window, @"Show in Finder");
        // Nothing is selected yet, so there is nothing to update or open.
        BOOL idle = !Button(window, @"Update").isEnabled && !Button(window, @"Open Source").isEnabled;
        // An ordinary window, closed as others are: no Done, not modal.
        BOOL ordinary = !Button(window, @"Done") && NSApp.modalWindow != window;
        SaveWindowImage(window, @"data-status.png");
        // Update on Artificial Satellites (row 2, served locally) runs with the
        // window open, which stays; after the update's alert, the close button
        // still closes it (a hidden window once stayed on screen).
        // A header click sorts by that column, and a second reverses it.
        NSString *natural = CellText(table, 0, 0);
        ClickHeader(table, 0);
        NSString *ascending = CellText(table, 0, 0);
        BOOL arrow = [table indicatorImageInTableColumn:table.tableColumns[0]] != nil;
        ClickHeader(table, 0);
        NSString *descending = CellText(table, 0, 0);
        BOOL sorted = [natural isEqualToString:@"Comets"] &&
            [ascending isEqualToString:@"Artificial Satellites"] &&
            [descending isEqualToString:@"Spacecraft"] && arrow;
        Record(@"data.status_sort", sorted,
            [NSString stringWithFormat:@"first row %@, then %@, then %@, arrow %d", natural,
                ascending, descending, arrow]);
        // Selected by name: the sorted rows keep the rows they show.
        NSInteger satellites = 2;
        for (NSInteger row = 0; row < table.numberOfRows; row++)
            if ([CellText(table, row, 0) isEqualToString:@"Artificial Satellites"]) satellites = row;
        [table selectRowIndexes:[NSIndexSet indexSetWithIndex:satellites] byExtendingSelection:NO];
        After(0.5, ^{
            NSButton *update = Button(window, @"Update");
            BOOL ready = update.isEnabled;
            After(0.2, ^{ [update performClick:nil]; });
            Until(120, ^BOOL {
                return AlertSaying(@"Satellite elements are up to date") != nil ||
                    AlertSaying(@"couldn") != nil;
            }, ^(BOOL ended) {
                NSWindow *alert = AlertSaying(@"Satellite elements are up to date");
                BOOL stayed = window.isVisible;
                [Button(alert ?: AlertSaying(@"couldn"), @"OK") performClick:nil];
                After(1, ^{
                    [[window standardWindowButton:NSWindowCloseButton] performClick:nil];
                    Until(10, ^BOOL { return ModalTitled(@"Data Status") == nil; }, ^(BOOL closed) {
                        Record(@"data.status",
                            item && shown && rows == 8 && buttons && idle && ordinary && ready &&
                                alert && stayed && closed && recorded,
                            [NSString stringWithFormat:@"item %d, shown %d, rows %ld, buttons %d, "
                                "idle %d, ordinary %d, update ready %d, updated %d, stayed open %d, "
                                "closed %d, recorded %d", item != nil, shown, (long)rows, buttons,
                                idle, ordinary, ready, alert != nil, stayed, closed, recorded]);
                        After(1, next);
                    });
                });
            });
        });
    });
}

/// Data > Update All runs the refreshes in one "Updating All Data" window;
/// Stop ends it, skips the rest, and one alert says it was stopped.
static void CheckUpdateAllStop(void (^next)(void)) {
    NSString *home = NSProcessInfo.processInfo.environment[@"HOME"] ?: NSHomeDirectory();
    NSString *logPath = [home stringByAppendingPathComponent:
        @"Library/Application Support/Celeste/diagnostics.log"];
    NSMenuItem *item = UpdateItem(@"update all");
    if (item)
        After(0.2, ^{ [item.menu performActionForItemAtIndex:[item.menu indexOfItem:item]]; });
    __block NSWindow *window = nil;
    Until(20, ^BOOL {
        for (NSWindow *candidate in NSApp.windows)
            if (candidate.isVisible && [candidate.title isEqualToString:@"Updating All Data"])
                window = candidate;
        return window && Identified(window, @"update.stop") != nil;
    }, ^(BOOL shown) {
        [(NSButton *)Identified(window, @"update.stop") performClick:nil];
        Until(60, ^BOOL { return AlertSaying(@"Update All was stopped") != nil; }, ^(BOOL ended) {
            NSWindow *alert = AlertSaying(@"Update All was stopped");
            NSString *log = [NSString stringWithContentsOfFile:logPath
                encoding:NSUTF8StringEncoding error:nil] ?: @"";
            BOOL others = AlertSaying(@"couldn") != nil || AlertSaying(@"are up to date.") != nil;
            Record(@"data.update_all_stop",
                item && shown && ended && !others && !window.isVisible &&
                    [log containsString:@"stopped True"],
                [NSString stringWithFormat:@"item %d, shown %d, ended %d, other alerts %d, "
                    "window left %d", item != nil, shown, ended, others, window.isVisible]);
            [Button(alert, @"OK") performClick:nil];
            After(1, next);
        });
    });
}

static void CheckDataUpdates(void (^next)(void)) {
    CheckDataUpdate(@"deltat", @"update delta t", @"Updating Delta T", @"Delta T is up to date",
        @"Delta T", ^{
        CheckDataUpdate(@"grs", @"update jupiter", @"Updating the Great Red Spot",
            @"Great Red Spot's position is up to date", @"the Great Red Spot", ^{
            CheckSecurityCheck(^{
                CheckDataUpdate(@"satellites", @"update artificial", @"Updating Satellite Elements",
                    @"Satellite elements are up to date", @"satellite elements", ^{
                    CheckJplFallback(^{
                        CheckSpacecraft(^{
                            CheckHorizonsBodies(^{
                                CheckDataMenu(^{
                                    CheckDataStatus(^{
                                        CheckUpdateAllStop(^{
                                            CheckDataUpdateStop(next);
                                        });
                                    });
                                });
                            });
                        });
                    });
                });
            });
        });
    });
}

static void CheckManageCatalogs(void (^next)(void)) {
    Log(@"manage catalogs: start");
    NSString *home = NSProcessInfo.processInfo.environment[@"HOME"] ?: NSHomeDirectory();
    NSString *version = [home stringByAppendingPathComponent:
        @"Library/Application Support/Celeste/catalog/sh2/SH 2_version.txt"];
    NSString *logPath = [home stringByAppendingPathComponent:
        @"Library/Application Support/Celeste/diagnostics.log"];
    BOOL renamed = NO, oldName = NO;
    for (NSMenuItem *top in NSApp.mainMenu.itemArray) {
        if (![Plain(top.title) isEqualToString:@"Data"]) continue;
        for (NSMenuItem *item in top.submenu.itemArray) {
            if ([Plain(item.title) isEqualToString:@"Manage Object Catalog"]) renamed = YES;
            if ([Plain(item.title) hasPrefix:@"Install object catalog"]) oldName = YES;
        }
    }
    Record(@"update.manage_catalog_menu", renamed && !oldName,
        [NSString stringWithFormat:@"renamed %d, old name %d", renamed, oldName]);
    // The catalog list downloads as the window first shows, in a modal
    // dialog, so the checks run from timers.
    __block BOOL opened = NO;
    Until(40, ^BOOL {
        NSWindow *window = ModalTitled(@"Manage Object Catalog");
        return window && Identified(window, @"catalogs.kind.6") != nil;
    }, ^(BOOL shown) {
        NSWindow *window = ModalTitled(@"Manage Object Catalog");
        int kinds = 0;
        for (int i = 0; i < 7; i++)
            if (Identified(window, [NSString stringWithFormat:@"catalogs.kind.%d", i])) kinds++;
        SaveWindowImage(window, @"manage-catalogs.png");
        Record(@"update.manage_catalog_window",
            shown && kinds == 7 && !ShownButton(window, @"Close") &&
                !ShownButton(window, @"Open Catalog Setup"),
            [NSString stringWithFormat:@"window %@, kinds %d, buttons %@, %@", window.title, kinds,
                DialogButtons(window), WindowList()]);
        if (!shown) { [window performClose:nil]; After(0.5, next); return; }
        ClickNamed(window, @"catalogs.kind.3");
        Until(10, ^BOOL { return Identified(window, @"catalogs.install.SH 2") != nil; }, ^(BOOL listed) {
            SaveWindowImage(window, @"manage-catalogs-dso.png");
            BOOL pressed = listed && ClickNamed(window, @"catalogs.install.SH 2");
            Until(60, ^BOOL {
                return Identified(window, @"catalogs.remove.SH 2") != nil &&
                    [[NSFileManager defaultManager] fileExistsAtPath:version];
            }, ^(BOOL installed) {
                NSString *log = [NSString stringWithContentsOfFile:logPath
                    encoding:NSUTF8StringEncoding error:nil] ?: @"";
                SaveWindowImage(window, @"manage-catalogs-installed.png");
                Record(@"update.catalog_install",
                    installed && [log containsString:@"Catalog install: Installed SH 2"],
                    [NSString stringWithFormat:@"listed %d, pressed %d, installed %d", listed,
                        pressed, installed]);
                if (!installed) { [window performClose:nil]; After(0.5, next); return; }
                // Remove… asks in a sheet on the window; its Remove button
                // is pressed from a timer once the sheet is down.
                __block NSString *question = @"";
                __block BOOL sheet = NO;
                After(2, ^{
                    for (NSWindow *alert in NSApp.windows) {
                        if (!alert.isVisible || alert == window) continue;
                        NSButton *remove = Button(alert, @"Remove");
                        if (!remove || !Button(alert, @"Cancel")) continue;
                        for (NSTextField *text in ViewsOf(alert, [NSTextField class]))
                            if ([text.stringValue hasPrefix:@"Remove"]) question = text.stringValue;
                        sheet = window.attachedSheet == alert;
                        // A posted click doesn't reach an NSAlert sheet's buttons.
                        [remove performClick:nil];
                    }
                    Until(20, ^BOOL {
                        return Identified(window, @"catalogs.install.SH 2") != nil &&
                            ![[NSFileManager defaultManager] fileExistsAtPath:version];
                    }, ^(BOOL removed) {
                        Record(@"update.catalog_remove",
                            removed && sheet && [question isEqualToString:@"Remove “SH 2”?"],
                            [NSString stringWithFormat:@"question \"%@\", sheet %d, removed %d",
                                question, sheet, removed]);
                        [window performClose:nil];
                        After(1, next);
                    });
                });
                ClickNamed(window, @"catalogs.remove.SH 2");
            });
        });
    });
    opened = OpenMenuItem(@"Data", @"Manage Object Catalog");
    if (!opened) Log(@"no Data > Manage Object Catalog item");
}

static void CheckPlanetInfo(void (^next)(void)) {
    OpenMenuItem(@"View", @"Solar System Information");
    After(3, ^{
        NSWindow *info = nil;
        for (NSWindow *window in NSApp.windows)
            if (window.isVisible && [window.title hasPrefix:@"Solar System"]) info = window;
        NSPopUpButton *views = nil;
        for (NSPopUpButton *popup in ViewsOf(info, [NSPopUpButton class]))
            if (popup.numberOfItems == 13) views = popup;
        NSButton *play = (NSButton *)Identified(info, @"planetinfo.NavPlay");
        SaveWindowImage(info, @"planet-info.png");
        Record(@"view.planetinfo_sidebar",
            info && views && play && Identified(info, @"planetinfo.NavReset") &&
                Identified(info, @"planetinfo.NavFaster"),
            [NSString stringWithFormat:@"window %@, views %@, play %@", info.title,
                [views.itemTitles componentsJoinedByString:@"|"], play ? @"yes" : @"no"]);
        if (!info || !views || !play) { [info performClose:nil]; After(0.5, next); return; }
        Choose(views, 6);
        After(2, ^{
            NSPopUpButton *after = nil;
            for (NSPopUpButton *popup in ViewsOf(info, [NSPopUpButton class]))
                if (popup.numberOfItems == 13) after = popup;
            SaveWindowImage(info, @"planet-info-jupiter.png");
            Record(@"view.planetinfo_view", after.indexOfSelectedItem == 6,
                [NSString stringWithFormat:@"selected %@ (%ld)", after.titleOfSelectedItem,
                    (long)after.indexOfSelectedItem]);
            NSButton *start = (NSButton *)Identified(info, @"planetinfo.NavPlay");
            Click(info, start);
            After(1.5, ^{
                NSButton *playing = (NSButton *)Identified(info, @"planetinfo.NavPlay");
                NSString *during = playing.toolTip ?: @"";
                SaveWindowImage(info, @"planet-info-playing.png");
                Click(info, playing);
                After(1.5, ^{
                    NSButton *stopped = (NSButton *)Identified(info, @"planetinfo.NavPlay");
                    Record(@"view.planetinfo_play",
                        [during isEqualToString:@"Pause"] &&
                            [stopped.toolTip isEqualToString:@"Play"],
                        [NSString stringWithFormat:@"while playing %@, after %@", during,
                            stopped.toolTip]);
                    [info performClose:nil];
                    After(0.5, next);
                });
            });
        });
    });
}

static void CheckFindKeys(void (^next)(void)) {
    NSMenuItem *find = FindMenuItem(NSApp.mainMenu, @"Find", NULL);
    NSMenuItem *advanced = FindMenuItem(NSApp.mainMenu, @"Advanced search", NULL);
    NSEventModifierFlags mask = NSEventModifierFlagCommand | NSEventModifierFlagShift |
        NSEventModifierFlagOption | NSEventModifierFlagControl;
    BOOL findKey = [find.keyEquivalent.lowercaseString isEqualToString:@"f"] &&
        (find.keyEquivalentModifierMask & mask) == NSEventModifierFlagCommand &&
        ![find.keyEquivalent isEqualToString:@"F"];
    BOOL advancedKey = [advanced.keyEquivalent.lowercaseString isEqualToString:@"f"] &&
        ((advanced.keyEquivalentModifierMask & mask) ==
                (NSEventModifierFlagCommand | NSEventModifierFlagShift) ||
            ([advanced.keyEquivalent isEqualToString:@"F"] &&
                (advanced.keyEquivalentModifierMask & mask) == NSEventModifierFlagCommand));
    Record(@"keys.find_menu", find && advanced && findKey && advancedKey,
        [NSString stringWithFormat:@"find '%@' %lu, advanced '%@' %lu", find.keyEquivalent,
            (unsigned long)(find.keyEquivalentModifierMask & mask), advanced.keyEquivalent,
            (unsigned long)(advanced.keyEquivalentModifierMask & mask)]);
    NSWindow *chart = ChartWindows().firstObject;
    PutInFront(chart);
    [chart makeFirstResponder:nil];
    BOOL opened = OpenMenuItem(@"Edit", @"Find");
    After(0.5, ^{
        NSResponder *responder = chart.firstResponder;
        NSTextField *field = nil;
        if ([responder isKindOfClass:[NSTextView class]] &&
            [((NSTextView *)responder).delegate isKindOfClass:[NSTextField class]])
            field = (NSTextField *)((NSTextView *)responder).delegate;
        NSToolbarItem *item = ToolbarItem(chart, @"control.search");
        Record(@"keys.find_focuses_search",
            opened && field && item.view && [field isDescendantOf:item.view],
            [NSString stringWithFormat:@"menu %d, responder %@, search item %@", opened,
                responder.className ?: @"none", item ? @"present" : @"none"]);
        [chart makeFirstResponder:nil];
        next();
    });
}

/// Runs block with the app's modal window once one is shown, or with nil after
/// timeout seconds.
static void WhenModal(NSTimeInterval timeout, void (^block)(NSWindow *)) {
    if (NSApp.modalWindow || timeout <= 0) {
        block(NSApp.modalWindow);
        return;
    }
    After(0.25, ^{ WhenModal(timeout - 0.25, block); });
}

/// Closing a chart asks to save it first (on by default): Cancel keeps the
/// chart and Don't Save closes it. The alert runs inside the key press, so
/// each answer is queued before Command-W is pressed.
static void CheckClosePrompt(NSWindow *chart, NSUInteger left, void (^next)(void)) {
    After(0.5, ^{
        WhenModal(10, ^(NSWindow *alert) {
            NSButton *cancel = alert ? Button(alert, @"Cancel") : nil;
            Record(@"close_prompt.asks",
                alert && Button(alert, @"Save") && cancel && Button(alert, @"Don't Save"),
                alert ? WindowList() : @"no alert");
            [cancel performClick:nil];
        });
    });
    PressCommandW();
    After(2, ^{
        Record(@"close_prompt.cancel_keeps_chart",
            NSApp.modalWindow == nil && ChartWindows().count == left,
            [NSString stringWithFormat:@"%lu of %lu chart windows",
                (unsigned long)ChartWindows().count, (unsigned long)left]);
        PutInFront(chart);
        After(1, ^{
            __block BOOL asked = NO;
            After(0.5, ^{
                WhenModal(10, ^(NSWindow *again) {
                    asked = again != nil;
                    [(again ? Button(again, @"Don't Save") : nil) performClick:nil];
                });
            });
            PressCommandW();
            After(2, ^{
                NSUInteger remaining = ChartWindows().count;
                Record(@"close_key.chart_closed", asked && remaining + 1 == left,
                    [NSString stringWithFormat:@"%lu of %lu chart windows",
                        (unsigned long)remaining, (unsigned long)left]);
                Front = nil;
                next();
            });
        });
    });
}

/// Command-W closes the chart only when a chart window is in front.
static void CheckCloseKey(void (^next)(void)) {
    NSString *item = CommandWItem();
    Record(@"close_key.shortcut", item != nil, item ?: @"no Command-W menu item");
    if (!OpenMenuItem(nil, @"New chart")) Log(@"no New chart menu item");
    After(3, ^{
        NSUInteger charts = ChartWindows().count;
        Record(@"close_key.two_charts", charts >= 2,
            [NSString stringWithFormat:@"%lu chart windows", (unsigned long)charts]);
        NSWindow *settings = SettingsWindow();
        PutInFront(settings);
        After(1, ^{
            Record(@"close_key.settings_in_front", NSApp.keyWindow == settings && settings != nil,
                NSApp.keyWindow.title ?: @"no key window");
            PressCommandW();
            After(2, ^{
                NSUInteger left = ChartWindows().count;
                Record(@"close_key.settings_closed", !settings.isVisible, WindowList());
                Record(@"close_key.charts_kept", left == charts,
                    [NSString stringWithFormat:@"%lu of %lu chart windows", (unsigned long)left,
                        (unsigned long)charts]);
                NSWindow *chart = ChartWindows().firstObject;
                PutInFront(chart);
                After(1, ^{ CheckClosePrompt(chart, left, next); });
            });
        });
    });
}

static void ReportRestarted(void) {
    NSString *settingsShown = OpenMenuItem(nil, @"Settings") ? @"yes" : @"no";
    After(2, ^{
        NSWindow *settings = SettingsWindow();
        [(id<CelesteSettingsPanes>)settings selectPane:1];
        After(1, ^{
            id<CelesteChartStatus> status = ChartStatusObject();
            Record(@"settings.appearance.menu_bar_icon_kept", status.isShown,
                [NSString stringWithFormat:@"shown %d, details %lu", status.isShown,
                    (unsigned long)status.detailLines.count]);
            NSButton *scaling = AppearanceSwitch(settings, 3);
            NSInteger after = scaling ? scaling.state : -1;
            NSButton *text = AppearanceSwitch(settings, 2);
            Record(@"settings.appearance.kept", text.state == NSControlStateValueOn,
                text ? [NSString stringWithFormat:@"text only %ld", (long)text.state]
                     : @"no switch");
            [(id<CelesteSettingsPanes>)settings selectPane:2];
            After(1, ^{
            NSArray *asteroids = ListLines(settings, @"AsteroidUrlList");
            Record(@"settings.data.kept", asteroids.count == 4,
                [NSString stringWithFormat:@"asteroid URLs %ld", (long)asteroids.count]);
            // Back to the default list, as before phase 1.
            ChoosePreset(settings, @"AsteroidUrlList", @"astdefault");
            [(id<CelesteSettingsPanes>)settings selectPane:3];
            After(1, ^{
                NSPopUpButton *mirror = Popup(settings, @"CDS - Strasbourg, France");
                NSInteger chosen = mirror ? mirror.indexOfSelectedItem : -1;
                NSString *chosenTitle = mirror.titleOfSelectedItem ?: @"no mirror menu";
                [(id<CelesteSettingsPanes>)settings selectPane:4];
                After(1, ^{
                NSArray *sharing = Checkboxes(settings);
                NSButton *keep = sharing.count == 10 ? sharing.lastObject : nil;
                Record(@"settings.sharing.samp_kept", keep.state == NSControlStateValueOn,
                    keep ? [NSString stringWithFormat:@"keep tables %ld", (long)keep.state]
                         : @"no SAMP options");
                NSString *state = [NSString stringWithFormat:
                    @"pid=%d\nexecutable=%@\nscaling_after=%ld\nmirror_after=%ld\nsettings=%@\n",
                    getpid(), [NSProcessInfo processInfo].arguments.firstObject, (long)after,
                    (long)chosen, settingsShown];
                [state writeToFile:[WorkDir stringByAppendingPathComponent:@"phase2-state"]
                        atomically:YES encoding:NSUTF8StringEncoding error:nil];
                Record(@"restart.reopened", YES, [NSString stringWithFormat:@"pid %d", getpid()]);
                Record(@"settings.network.mirror_kept", chosen == 2, chosenTitle);
                CheckNativeToolbar(^{ CheckExtraToolsKept(^{ CheckCloseKey(^{
                    Finish();
                    // Quit as Command-Q does, so Celeste closes normally.
                    After(1, ^{ [NSApp terminate:nil]; });
                }); }); });
                });
            });
            });
        });
    });
}

__attribute__((constructor)) static void Start(void) {
    NSString *dir = [NSProcessInfo processInfo].environment[@"CELESTE_E2E_DIR"];
    if (dir.length == 0) return;
    WorkDir = dir;
    Started = [NSDate timeIntervalSinceReferenceDate];
    Results = [NSMutableString string];
    BOOL restarted = [[NSFileManager defaultManager]
        fileExistsAtPath:[dir stringByAppendingPathComponent:@"phase1.tsv"]];
    Phase = restarted ? @"phase2" : @"phase1";
    Log(@"loaded in pid %d", getpid());
    dispatch_async(dispatch_get_main_queue(), ^{
        WhenReady(120, ^{
            if (restarted) {
                ReportRestarted();
            } else {
                CheckHiddenMenus(^{ CheckPrintPanel(^{ CheckSearchPanel(^{ CheckNeighborWindow(^{ CheckFindKeys(^{ CheckClock(^{ CheckWindowButtons(^{ CheckLiveFov(^{ CheckPlanetInfo(^{ CheckDiagnostics(^{ CheckManageCatalogs(^{ CheckDataUpdates(^{ CheckCustomizeToolbar(^{
                    CheckExtraTools(^{ CheckTelescopeSettings(^{ CheckTelescopeConnection(^{ CheckSetupWindows(^{ CheckSettingsPanes(^{
                        RestartThroughSettings();
                    }); }); }); }); });
                }); }); }); }); }); }); }); }); }); }); }); }); });
            }
        });
    });
}
