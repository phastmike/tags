/* -*- Mode: Vala; indent-tabs-mode: nil; c-basic-offset: 4; tab-width: 4 -*- */
/* vim: set tabstop=4 softtabstop=4 shiftwidth=4 expandtab :                  */
/*
 * tag-dialog-window.vala
 *
 * Dialog Window to Add/Edit a Tag 
 * 
 *
 * José Miguel Fonte
 */

namespace Tags {
    [GtkTemplate (ui = "/io/github/phastmike/tags/ui/tag-dialog.ui")]
    public class TagDialog : Adw.PreferencesDialog {
        [GtkChild]
        private unowned Adw.ButtonRow row_btn_add_tag;
        [GtkChild]
        private unowned Adw.ButtonRow row_btn_edit_tag;
        [GtkChild]
        private unowned Adw.ButtonRow row_btn_delete_tag;
        [GtkChild]
        private unowned Gtk.ColorDialogButton button_fg_color;
        [GtkChild]
        private unowned Gtk.ColorDialogButton button_bg_color;
        [GtkChild]
        private unowned Adw.EntryRow entry_tag_pattern;
        [GtkChild]
        private unowned Adw.EntryRow entry_tag_name;
        [GtkChild]
        private unowned Gtk.Label label_sample_example;
        [GtkChild]
        private unowned Adw.SwitchRow row_regex;
        [GtkChild]
        private unowned Adw.SwitchRow row_case;
        [GtkChild]
        private unowned Adw.ActionRow row_atop;
        [GtkChild]
        private unowned Gtk.Switch switch_atop;
        [GtkChild]
        private unowned Gtk.Button button_regenerate_cs;
        [GtkChild]
        private unowned Gtk.Button button_use_selection;

        private Gtk.CssProvider provider;
        private const string    css_class = "color_scheme_example";

        public signal void      add_tag     (Tag tag, bool add_to_top);
        public signal void      edit_tag    (Tag tag);
        public signal void      delete_tag  (Tag tag);

        construct {
            provider = new Gtk.CssProvider ();
            Gtk.StyleContext.add_provider_for_display (
                Gdk.Display.get_default (),
                provider,
                Gtk.STYLE_PROVIDER_PRIORITY_USER
            );

            var dialog_fg_color = new Gtk.ColorDialog ();
            dialog_fg_color.set_modal (true);
            dialog_fg_color.set_with_alpha (false);
            dialog_fg_color.set_title (_("Select the foreground color"));
            button_fg_color.set_dialog (dialog_fg_color); 
            
            var dialog_bg_color = new Gtk.ColorDialog ();
            dialog_bg_color.set_modal (true);
            dialog_bg_color.set_with_alpha (false);
            dialog_bg_color.set_title (_("Select the background color"));
            button_bg_color.set_dialog (dialog_bg_color); 

            button_fg_color.notify["rgba"].connect (update_css);
            button_bg_color.notify["rgba"].connect (update_css);
            button_regenerate_cs.clicked.connect (set_random_color_scheme);

            row_atop.activated.connect (() => {
                switch_atop.set_active(!switch_atop.get_active ());
            });

            label_sample_example.add_css_class (TagDialog.css_class);
            label_sample_example.add_css_class ("frame");
        }

        public TagDialog (string? text = null, bool from_selection = false) {
            row_btn_add_tag.set_visible (true);

            if (from_selection == true) {
                button_use_selection.set_visible (true);
            }

            row_btn_add_tag.activated.connect (() => {
                var tag_builder = new TagBuilder (
                            new ColorScheme ("default",
                            button_fg_color.get_rgba (),
                            button_bg_color.get_rgba ())
                    ).
                    set_enabled (true).
                    set_pattern (entry_tag_pattern.get_text ()).
                    set_description (entry_tag_name.get_text ()).
                    set_is_regex (row_regex.get_active ()).
                    set_is_case_sensitive (row_case.get_active ());

                add_tag (tag_builder.build (), switch_atop.get_active ());
                close ();
            });

            entry_tag_pattern.changed.connect (validate_entries);
            entry_tag_name.changed.connect (validate_entries);

            set_random_color_scheme ();

            if (text != null && from_selection ==false) {
                entry_tag_pattern.set_text (text);
            }

            if (from_selection == true) {
                button_use_selection.clicked.connect ( () => {
                    entry_tag_pattern.set_text (text);
                });
            }
        }

        public TagDialog.for_editing (Tag tag) requires (tag != null) {

            row_btn_edit_tag.set_visible (true);
            row_btn_delete_tag.set_visible (true);
            row_atop.set_visible (false);

            if (tag.pattern != null) entry_tag_pattern.set_text (tag.pattern); 
            if (tag.description != null) entry_tag_name.set_text (tag.description);
            if (tag.colors.fg != null) button_fg_color.set_rgba (tag.colors.fg);
            if (tag.colors.bg != null ) button_bg_color.set_rgba (tag.colors.bg);

            row_btn_edit_tag.activated.connect (() => { 
                /* FIXME: Here we trigger many signals, but we should only trigger one signal with the new tag data. */
                /* EDIT OCCURS WITHIN THE DIALOG */
                /* WE SHOULD DECOUPLE THE DIALOG FROM THE TAG EDITING LOGIC */
                tag.pattern = entry_tag_pattern.get_text ();
                tag.description = entry_tag_name.get_text ();
                tag.colors.fg = button_fg_color.get_rgba ();
                tag.colors.bg = button_bg_color.get_rgba ();
                tag.is_regex = row_regex.get_active ();
                tag.is_case_sensitive = row_case.get_active ();
                edit_tag (tag);
                close ();
            });
            
            row_btn_delete_tag.activated.connect (() => {
                delete_tag (tag);
            });

            entry_tag_pattern.changed.connect (validate_entries);
            entry_tag_name.changed.connect (validate_entries);
            update_css ();

            row_regex.set_active(tag.is_regex);
            row_case.set_active(tag.is_case_sensitive);
        }

        ~TagDialog () {
            Gtk.StyleContext.remove_provider_for_display (Gdk.Display.get_default (), provider);
        }

        private void update_css () {
            var fg = button_fg_color.get_rgba ();
            var bg = button_bg_color.get_rgba ();
            
            var fg_web = "#%02x%02x%02x".
                    printf((uint) (fg.red * 255), (uint) (fg.green * 255), (uint) (fg.blue * 255));
            var bg_web = "#%02x%02x%02x".
                    printf((uint) (bg.red * 255), (uint) (bg.green * 255), (uint) (bg.blue * 255));

            string? lstyle = """
                label.%s {
                    padding: 6px 8px;
                    background-color: %s;
                    border-radius: 7px;
                    color: %s;
                    font-size: 0.8333em;
                }
            """.printf (TagDialog.css_class, bg_web, fg_web);

            provider.load_from_string (lstyle);
        }

        private void set_random_color_scheme () {
            int threshold = 105;

            int red   = Random.int_range (0, 255);
            int green = Random.int_range (0, 255);
            int blue  = Random.int_range (0, 255);
            string bgcolor_rgb = "rgb(%d,%d,%d)".printf (red, green, blue);
            int bg_delta = (int) ((red * 0.299) + (green * 0.587) + (blue * 0.114));

            Gdk.RGBA bgcolor = Gdk.RGBA ();
            bgcolor.parse (bgcolor_rgb);

            Gdk.RGBA fgcolor = Gdk.RGBA ();
            fgcolor.parse((255 - bg_delta < threshold) ? "rgb(0,0,0)" : "rgb(255,255,255)");

            button_bg_color.set_rgba (bgcolor);
            button_fg_color.set_rgba (fgcolor);
        }

        private void validate_entries () {
            bool sensitive;

            if (entry_tag_pattern.get_text ().length != 0) {
                sensitive = true;
            } else {
                sensitive = false;
            }
            row_btn_add_tag.set_sensitive (sensitive);
            row_btn_edit_tag.set_sensitive (sensitive);
        }
    }
}
