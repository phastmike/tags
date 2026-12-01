/* -*- Mode: Vala; indent-tabs-mode: nil; c-basic-offset: 4; tab-width: 4 -*- */
/* vim: set tabstop=4 softtabstop=4 shiftwidth=4 expandtab :                  */
/*
 * filterer.vala
 *
 * Class wrapper for Gtk.FilterListModel
 * Wraps a filtered model of the lines in a ListModel
 * 
 * - Depends on Tags.Filter to perform the filter match condition
 * - Needs a ListModel
 */

namespace Tags {
    public class Filterer : Object {
        public LineStore lines;
        public Tags.Filter filter;
        public Gtk.FilterListModel model;

        public Filterer (LineStore lines, Tags.Filter filter) {
            this.lines = lines;
            this.filter = filter;
            model = new Gtk.FilterListModel (lines.model, filter); 
            // NOTE:
            // incremental mode retriggers Selection to the top
            // which isnt nice in our particular case, but some may like it.
            // Minimap needs to be delayed, otherwise it's empty at start
            // False (Late) True (Early - Restarts selection)
            model.set_incremental (false);
            // Can't see any impact for both values
            model.set_watch_items (false);
        }

        public Line? get_line_numbered (uint nr) {
            return model.get_item (nr) as Line;
        }

        public async void to_file (File file) {
            Line line;
            StringBuilder str;
            FileOutputStream fsout;

            str = new StringBuilder ();

            for (uint i = 0; i < model.get_n_items (); i++) {
                line = model.get_item (i) as Line;
                str.append_printf ("%s\n", line.text);
            }

            if (file.query_exists () == true) {
                try {
                    file.@delete ();
                } catch (Error e) {
                    warning (e.message);
                }
            }

            try {
                fsout = yield file.replace_async (null, false, FileCreateFlags.REPLACE_DESTINATION); 
                yield fsout.write_all_async (str.str.data, Priority.DEFAULT, null, null);
                yield fsout.close_async (Priority.DEFAULT, null);
            } catch (Error e) {
                warning (e.message);
            }
        }
    }
}

