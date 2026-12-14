/* macapplemenu@zulufrik — Apple-style system menu applet for Cinnamon. */
const Applet = imports.ui.applet;
const PopupMenu = imports.ui.popupMenu;
const Gtk = imports.gi.Gtk;
const GLib = imports.gi.GLib;
const Util = imports.misc.util;

const APPLE_ICON_SIZE = 22;

class MacAppleMenuApplet extends Applet.IconApplet {
    constructor(orientation, panel_height, instance_id) {
        super(orientation, panel_height, instance_id);
        this.setAllowedLayout(Applet.AllowedLayout.HORIZONTAL);
        this.set_applet_icon_name('start-here');
        this._setAppleIconSize();
        this.set_applet_tooltip('');
        this._applet_tooltip.preventShow = true;

        this.menuManager = new PopupMenu.PopupMenuManager(this);
        this.menu = new Applet.AppletPopupMenu(this, orientation);
        this.menuManager.addMenu(this.menu);
        this._buildMenu();
    }

    _launch(argv) {
        this.menu.close();
        try {
            Util.spawn(argv);
        } catch (e) {
            global.logError('macapplemenu: could not launch ' + argv[0] + ': ' + e);
        }
    }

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

    _setAppleIconSize() {
        if (this._applet_icon)
            this._applet_icon.set_icon_size(APPLE_ICON_SIZE);
    }

    on_panel_icon_size_changed() {
        this._setAppleIconSize();
    }

    on_panel_height_changed() {
        this._setAppleIconSize();
    }

    _addAction(menu, label, callback) {
        menu.addAction(label, callback);
    }

    _buildRecentItems() {
        const submenu = new PopupMenu.PopupSubMenuMenuItem('Recent Items');
        this.menu.addMenuItem(submenu);

        let recent = [];
        try {
            recent = Gtk.RecentManager.get_default().get_items()
                .filter(info => info.exists())
                .sort((a, b) => b.get_modified() - a.get_modified())
                .slice(0, 6);
        } catch (e) {
            global.logWarning('macapplemenu: could not read recent items: ' + e);
        }

        if (recent.length === 0) {
            const empty = new PopupMenu.PopupMenuItem('No Recent Items');
            empty.setSensitive(false);
            submenu.menu.addMenuItem(empty);
        } else {
            for (const info of recent) {
                const title = info.get_display_name();
                const uri = info.get_uri();
                submenu.menu.addAction(title, () => this._openPath(uri));
            }
        }

        submenu.menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());
        submenu.menu.addAction('Show All Recent Items…', () => this._openRecent());
    }

    _buildMenu() {
        this._addAction(this.menu, 'About This Mac', () => this._launch(['cinnamon-settings', 'info']));
        this._addAction(this.menu, 'System Settings…', () => this._launch(['cinnamon-settings']));
        this._addAction(this.menu, 'App Store…', () => {
            if (GLib.find_program_in_path('gnome-software'))
                this._launch(['gnome-software']);
            else
                this._launch(['xdg-open', 'https://flathub.org']);
        });

        this.menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());
        this._buildRecentItems();
        this.menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());

        this._addAction(this.menu, 'Force Quit…', () => {
            if (GLib.find_program_in_path('xkill'))
                this._launch(['xkill']);
            else if (GLib.find_program_in_path('wmctrl'))
                this._launch(['wmctrl', '-c', ':ACTIVE:']);
            else
                this._launch(['xdotool', 'key', '--clearmodifiers', 'alt+F4']);
        });
        this.menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());

        this._addAction(this.menu, 'Sleep', () => this._launch(['systemctl', 'suspend']));
        this._addAction(this.menu, 'Restart…', () => this._launch(['cinnamon-session-quit', '--reboot']));
        this._addAction(this.menu, 'Shut Down…', () => this._launch(['cinnamon-session-quit', '--power-off']));
        this.menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());

        this._addAction(this.menu, 'Lock Screen', () => this._launch(['cinnamon-screensaver-command', '--lock']));
        this._addAction(this.menu, 'Log Out ' + GLib.get_user_name() + '…',
            () => this._launch(['cinnamon-session-quit', '--logout']));
    }

    // Hide Cinnamon's generic About/Remove applet context menu.
    finalizeContextMenu() {}

    on_applet_clicked() {
        this.menu.toggle();
    }

    on_applet_removed_from_panel() {
        if (this.menu)
            this.menu.destroy();
        if (this.menuManager)
            this.menuManager.destroy();
    }
}

function main(metadata, orientation, panel_height, instance_id) {
    return new MacAppleMenuApplet(orientation, panel_height, instance_id);
}
