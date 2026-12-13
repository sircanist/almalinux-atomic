// SPDX-License-Identifier: LGPL-3.0-or-later
//
// Lomotion: one-handed GNOME workspace control with CapsLock.
// Copyright (C) Lorens Osman, https://github.com/lorens-osman-dev/lomotion
//
// Vendored into almalinux-atomic from upstream commit
// 080ddda18449e4ed8ade96d81954a0ac806534cf (dist/extension.js), with changes:
// - CapsLock is mapped to Super by adding caps:super to the user's
//   xkb-options, keeping their other options (upstream replaced the whole
//   list). Other caps:* options are dropped while it is enabled, since they
//   would conflict.
// - On disable, the shortcuts it changed are reset to their schema defaults
//   instead of hard-coded values.
// - No preferences window (upstream's only showed the logo).
//
// This program is free software: you can redistribute it and/or modify it
// under the terms of the GNU Lesser General Public License as published by the
// Free Software Foundation, either version 3 of the License, or (at your
// option) any later version. See https://www.gnu.org/licenses/lgpl-3.0.html

import Gio from "gi://Gio";
import { Extension } from "resource:///org/gnome/shell/extensions/extension.js";

const CAPS_OPTION = "caps:super";

// Shortcuts in org.gnome.desktop.wm.keybindings that this extension sets
const WM_KEYBINDINGS = {
    "switch-to-workspace-left": ["<Super>a"],
    "switch-to-workspace-right": ["<Super>s"],
    "move-to-workspace-left": ["<Super>d"],
    "move-to-workspace-right": ["<Super>f"],
    "switch-windows": ["<Super>e"],
    "toggle-fullscreen": ["<Super>z"],
    "close": ["<Super>q"],
};

// Shell shortcuts that clash with the ones above (Super+S, Super+A)
const SHELL_KEYBINDINGS = ["toggle-quick-settings", "toggle-application-view"];

export default class Lomotion extends Extension {
    enable() {
        this.mapCapslock();
        const shell = new Gio.Settings({ schema: "org.gnome.shell.keybindings" });
        for (const key of SHELL_KEYBINDINGS) shell.set_strv(key, []);
        const wm = new Gio.Settings({ schema: "org.gnome.desktop.wm.keybindings" });
        for (const [key, value] of Object.entries(WM_KEYBINDINGS)) wm.set_strv(key, value);
        Gio.Settings.sync();
    }

    disable() {
        this.unmapCapslock();
        const shell = new Gio.Settings({ schema: "org.gnome.shell.keybindings" });
        for (const key of SHELL_KEYBINDINGS) shell.reset(key);
        const wm = new Gio.Settings({ schema: "org.gnome.desktop.wm.keybindings" });
        for (const key of Object.keys(WM_KEYBINDINGS)) wm.reset(key);
        Gio.Settings.sync();
    }

    // xkb-options is a list of options, but some tools store several in one
    // comma-separated entry: split those so each option is checked on its own.
    _xkbOptions(inputs) {
        return inputs.get_strv("xkb-options")
            .flatMap((entry) => entry.split(","))
            .map((option) => option.trim())
            .filter((option) => option.length > 0);
    }

    mapCapslock() {
        const inputs = new Gio.Settings({ schema: "org.gnome.desktop.input-sources" });
        const options = this._xkbOptions(inputs);
        if (options.includes(CAPS_OPTION)) return;
        const kept = options.filter((option) => !option.startsWith("caps:"));
        inputs.set_strv("xkb-options", [...kept, CAPS_OPTION]);
    }

    unmapCapslock() {
        const inputs = new Gio.Settings({ schema: "org.gnome.desktop.input-sources" });
        const options = this._xkbOptions(inputs);
        if (!options.includes(CAPS_OPTION)) return;
        inputs.set_strv("xkb-options", options.filter((option) => option !== CAPS_OPTION));
    }
}
