/* macmenubar@zulufrik — macOS-style menu bar applet for Cinnamon. */
const Applet = imports.ui.applet;
const PopupMenu = imports.ui.popupMenu;
const St = imports.gi.St;
const GLib = imports.gi.GLib;
const Gtk = imports.gi.Gtk;
const Util = imports.misc.util;
const Main = imports.ui.main;
const Cinnamon = imports.gi.Cinnamon;

const ITEMS = ['App', 'File', 'Edit', 'View', 'Go', 'Window', 'Help'];

class MacMenuBarApplet extends Applet.Applet {
    constructor(orientation, panel_height, instance_id) {
        super(orientation, panel_height, instance_id);
        this.setAllowedLayout(Applet.AllowedLayout.HORIZONTAL);
        this.set_applet_tooltip('');
        this._applet_tooltip.preventShow = true;
        this._box = new St.BoxLayout();
        this.actor.add(this._box, { y_align: St.Align.MIDDLE, y_fill: false });
        this.actor.set_style('padding: 0px; background-color: transparent;');
        this._labels = [];
        this._hoveredLabel = null;
        this._openMenuLabel = null;
        this._targetWindow = null;
        this._tracker = Cinnamon.WindowTracker.get_default();
        this._baseLabelStyle = 'padding: 3px 10px; font-weight: 500; color: #ffffff; font-size: 11pt;';
        this._appLabelStyle = 'padding: 3px 10px; font-weight: 600; color: #ffffff; font-size: 11pt;';
        this._hoverLabelStyle = 'padding: 3px 10px; font-weight: 500; color: #ffffff; font-size: 11pt; background-color: rgba(255, 255, 255, 0.18); border-radius: 6px;';
        this._appHoverLabelStyle = 'padding: 3px 10px; font-weight: 600; color: #ffffff; font-size: 11pt; background-color: rgba(255, 255, 255, 0.18); border-radius: 6px;';

        for (const name of ITEMS) {
            const label = new St.Label({ text: name, reactive: false, track_hover: false,
                y_align: St.Align.MIDDLE, style: this._baseLabelStyle });
            label._menuName = name;
            this._box.add_child(label);
            this._labels.push(label);
            label.reactive = true;
            label.connect('button-press-event', () => {
                this._openMenuFor(label);
                return true;
            });
        }
        this._appLabel = this._labels[0];
        this._updateAppName();
        this._refreshLabelStyles();
        this._focusSignal = global.display.connect('notify::focus-window', () => this._updateAppName());
        this._trackerSignal = this._tracker.connect('window-app-changed', () => this._updateAppName());

        this.actor.connect('motion-event', (actor, event) => {
            this._updateLabelHover(event);
            return false;
        });
        this.actor.connect('leave-event', () => {
            this._setHoveredLabel(null);
            return false;
        });

        this.menuManager = new PopupMenu.PopupMenuManager(this);
        this.menu = new Applet.AppletPopupMenu(this, orientation);
        this.menuManager.addMenu(this.menu);
        this.menu.connect('open-state-changed', (menu, open) => {
            if (!open) {
                this._openMenuLabel = null;
                this._targetWindow = null;
                this._refreshLabelStyles();
            }
        });
    }

    _updateLabelHover(event) {
        const [sx, sy] = event.get_coords();
        let hovered = null;
        for (const label of this._labels) {
            const [x, y] = label.get_transformed_position();
            const [w, h] = label.get_transformed_size();
            if (sx >= x && sx <= x + w && sy >= y && sy <= y + h) {
                hovered = label;
                break;
            }
        }
        this._setHoveredLabel(hovered);
    }

    _setHoveredLabel(label) {
        this._hoveredLabel = label;
        this._refreshLabelStyles();
    }

    _refreshLabelStyles() {
        for (const label of this._labels) {
            const active = label === this._hoveredLabel || label === this._openMenuLabel;
            const isApp = label === this._appLabel;
            let style;
            if (active)
                style = isApp ? this._appHoverLabelStyle : this._hoverLabelStyle;
            else
                style = isApp ? this._appLabelStyle : this._baseLabelStyle;
            label.set_style(style);
        }
    }

    _updateAppName() {
        let name = 'Finder';
        const win = global.display.get_focus_window();
        if (win) {
            const app = this._tracker.get_window_app(win);
            if (app)
                name = app.get_name();
            else
                name = win.get_wm_class() || win.get_title() || 'Finder';
        }
        if (this._appLabel && this._appLabel.text !== name)
            this._appLabel.set_text(name);
    }

    _quitApp() {
        const target = this._targetWindow || global.display.get_focus_window();
        this.menu.close();
        if (!target)
            return;
        // Cinnamon's App object has no request_quit(), so ask the application to
        // quit the way a keyboard user would, then close the window if it is
        // still around. Not every app honours Ctrl+Q, hence the fallback.
        try { target.activate(global.get_current_time()); } catch (e) { }
        Util.spawn(['xdotool', 'key', '--clearmodifiers', 'ctrl+q']);
        GLib.timeout_add(GLib.PRIORITY_DEFAULT, 700, () => {
            // If Ctrl+Q already closed the app, the window object is gone and
            // delete() throws; otherwise this is what actually closes it.
            try { target.delete(global.get_current_time()); } catch (e) { }
            return GLib.SOURCE_REMOVE;
        });
    }

    _launch(argv) {
        this.menu.close();
        try { Util.spawn(argv); }
        catch (e) { global.logError('macmenubar: could not launch ' + argv[0] + ': ' + e); }
    }

    // Use the desktop's default file manager instead of hardcoding nemo.
    _openPath(path) {
        if (GLib.find_program_in_path('gio'))
            this._launch(['gio', 'open', path]);
        else
            this._launch(['xdg-open', path]);
    }

    _openRecent() {
        if (GLib.find_program_in_path('nemo'))
            this._launch(['nemo', 'recent://']);
        else
            this._openPath('recent://');
    }

    _sendKey(key) {
        const target = this._targetWindow;
        this.menu.close();
        if (target) {
            try { target.activate(global.get_current_time()); } catch (e) { }
        }
        Util.spawn(['xdotool', 'key', '--clearmodifiers', key]);
    }

    _closeWindow() {
        const target = this._targetWindow;
        this.menu.close();
        if (target) target.delete(global.get_current_time());
    }

    _minimizeWindow() {
        const target = this._targetWindow;
        this.menu.close();
        if (target) target.minimize();
    }

    _addAction(menu, label, icon, shortcut, callback) {
        const item = new PopupMenu.PopupIndicatorMenuItem(label);
        if (icon) {
            item.setIconName(icon);
            if (item._icon) item._icon.set_icon_type(St.IconType.SYMBOLIC);
        }
        if (shortcut) item.setAccel(shortcut);
        item.connect('activate', callback);
        menu.addMenuItem(item);
        return item;
    }

    _addSeparator(menu = this.menu) {
        menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());
    }

    _buildRecentMenu() {
        const submenu = new PopupMenu.PopupSubMenuMenuItem('Recent Items');
        this.menu.addMenuItem(submenu);
        let recent = [];
        try {
            recent = Gtk.RecentManager.get_default().get_items()
                .filter(info => info.exists())
                .sort((a, b) => b.get_modified() - a.get_modified())
                .slice(0, 6);
        } catch (e) {
            global.logWarning('macmenubar: could not read recent items: ' + e);
        }
        if (recent.length === 0) {
            const empty = new PopupMenu.PopupMenuItem('No Recent Items');
            empty.setSensitive(false);
            submenu.menu.addMenuItem(empty);
        } else {
            for (const info of recent) {
                const title = info.get_display_name();
                const uri = info.get_uri();
                this._addAction(submenu.menu, title, 'text-x-generic-symbolic', '',
                    () => this._openPath(uri));
            }
        }
        this._addSeparator(submenu.menu);
        this._addAction(submenu.menu, 'Show All Recent Items…', 'folder-open-symbolic', '',
            () => this._openRecent());
    }

    _populateMenu(name) {
        this.menu.removeAll();
        const add = (label, icon, shortcut, callback) => this._addAction(this.menu, label, icon, shortcut, callback);
        const sep = () => this._addSeparator();
        switch (name) {
        case 'App':
            add('Minimize', 'window-minimize-symbolic', 'Super+M', () => this._minimizeWindow());
            add('Close Window', 'window-close-symbolic', 'Super+W', () => this._closeWindow());
            sep();
            add('Quit ' + this._appLabel.text, 'application-exit-symbolic', 'Super+Q', () => this._quitApp());
            break;
        case 'File':
            add('New Window', 'window-new-symbolic', 'C+N', () => this._openPath(GLib.get_home_dir()));
            add('New Folder', 'folder-new-symbolic', 'C+S+N', () => this._sendKey('ctrl+shift+n'));
            sep();
            add('Close Window', 'window-close-symbolic', 'A+F4', () => this._closeWindow());
            break;
        case 'Edit':
            add('Undo', 'edit-undo-symbolic', 'C+Z', () => this._sendKey('ctrl+z'));
            add('Redo', 'edit-redo-symbolic', 'C+S+Z', () => this._sendKey('ctrl+shift+z'));
            sep();
            add('Cut', 'edit-cut-symbolic', 'C+X', () => this._sendKey('ctrl+x'));
            add('Copy', 'edit-copy-symbolic', 'C+C', () => this._sendKey('ctrl+c'));
            add('Paste', 'edit-paste-symbolic', 'C+V', () => this._sendKey('ctrl+v'));
            add('Select All', 'edit-select-all-symbolic', 'C+A', () => this._sendKey('ctrl+a'));
            break;
        case 'View':
            add('Hidden Files', 'object-hidden-symbolic', 'C+H', () => this._sendKey('ctrl+h'));
            add('Show Desktop', 'user-desktop-symbolic', 'Super+D', () => this._sendKey('super+d'));
            break;
        case 'Go':
            add('Recent Items', 'document-open-recent-symbolic', '', () => this._openRecent());
            sep();
            add('Home', 'user-home-symbolic', '', () => this._openPath(GLib.get_home_dir()));
            add('Documents', 'folder-documents-symbolic', '', () => this._openPath(GLib.get_home_dir() + '/Documents'));
            add('Downloads', 'folder-download-symbolic', '', () => this._openPath(GLib.get_home_dir() + '/Downloads'));
            add('Desktop', 'user-desktop-symbolic', '', () => this._openPath(GLib.get_home_dir() + '/Desktop'));
            sep();
            add('Applications', 'applications-all-symbolic', '', () => this._openPath('/usr/share/applications'));
            break;
        case 'Window':
            add('Minimize', 'window-minimize-symbolic', 'A+F9', () => this._minimizeWindow());
            add('All Windows', 'view-grid-symbolic', '', () => { this.menu.close(); Main.expo.toggle(); });
            add('Show Desktop', 'user-desktop-symbolic', 'Super+D', () => this._sendKey('super+d'));
            break;
        case 'Help':
            add('Search', 'system-search-symbolic', 'C+Space', () => {
                this.menu.close();
                if (Main.overview) Main.overview.toggle();
            });
            sep();
            add('About This System', 'help-about-symbolic', '', () => this._launch(['cinnamon-settings', 'info']));
            break;
        }
    }

    finalizeContextMenu() {}

    _openMenuFor(label) {
        if (this.menu.isOpen && this._openMenuLabel === label) {
            this.menu.close(false);
            return;
        }
        const target = this.menu.isOpen ? this._targetWindow : global.display.get_focus_window();
        if (this.menu.isOpen) this.menu.close(false);
        this._targetWindow = target;
        this._openMenuLabel = label;
        this._refreshLabelStyles();
        this._populateMenu(label._menuName || label.text);
        this.menu.sourceActor = label;
        this.menu.open(false);
    }

    on_applet_clicked(event) {
        const [stageX] = event.get_coords();
        const label = this._labels.find(item => {
            const [x] = item.get_transformed_position();
            const [width] = item.get_transformed_size();
            return stageX >= x && stageX <= x + width;
        });
        if (label)
            this._openMenuFor(label);
    }

    on_applet_removed_from_panel() {
        if (this._focusSignal) global.display.disconnect(this._focusSignal);
        if (this._trackerSignal) this._tracker.disconnect(this._trackerSignal);
        if (this.menu) this.menu.destroy();
        if (this.menuManager) this.menuManager.destroy();
    }
}

function main(metadata, orientation, panel_height, instance_id) {
    return new MacMenuBarApplet(orientation, panel_height, instance_id);
}
