"""External GTK clipboard and URI source for check-linux-transfers.sh."""

import os
from pathlib import Path

import gi

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
from gi.repository import Gdk, Gtk

text = os.environ["PSG_PROBE_TEXT"]
uri = Path(os.environ["PSG_PROBE_FILE"]).as_uri()
clipboard = Gtk.Clipboard.get(Gdk.SELECTION_CLIPBOARD)


def offer_text(widget, event):
    clipboard.set_text(text, -1)


def offer_file(widget, context, selection, info, time):
    selection.set_uris([uri])
    print("GTK supplied file URI", flush=True)


window = Gtk.Window(title="PSG transfer source")
window.set_default_size(172, 124)
window.set_resizable(False)
window.set_decorated(False)
box = Gtk.EventBox()
box.add(Gtk.Label(label="Drag a file"))
window.add(box)
box.add_events(Gdk.EventMask.BUTTON_PRESS_MASK)
box.connect("button-press-event", offer_text)
box.drag_source_set(Gdk.ModifierType.BUTTON1_MASK, [], Gdk.DragAction.COPY)
box.drag_source_add_uri_targets()
box.connect("drag-data-get", offer_file)
window.connect("destroy", Gtk.main_quit)
window.show_all()
Gtk.main()
