{
  Author: Marcin S. (Matek0611)
  Copyright (c) 2022-2026 Marcin Stefanowicz
  Project: Topaz Programming Language (https://github.com/Matek0611/Topaz-Interpreter)
  License: Apache-2.0 (https://github.com/Matek0611/Topaz-Interpreter/blob/main/LICENSE)
}

unit Topaz.Gtk;

{$mode objfpc}{$H+}
{$packrecords c}

interface

uses
  SysUtils, CTypes, dynlibs, Topaz.ErrorMessages;

type
  PGtkWidget = Pointer;
  PCairo = Pointer;
  PGError = ^TGError;
  TGError = record
    domain: cuint32;
    code: cint;
    message: PAnsiChar;
  end;

  PGdkRGBA = ^TGdkRGBA;
  TGdkRGBA = record
    red, green, blue, alpha: cdouble;
  end;

  TGdkRectangle = record
    x, y, width, height: cint;
  end;
  PGdkRectangle = ^TGdkRectangle;

  PGSList = ^TGSList;
  TGSList = record
    data: Pointer;
    next: PGSList;
  end;

  TGtkTextIter = record
    dummy: array[0..15] of Pointer;
  end;
  PGtkTextIter = ^TGtkTextIter;

  TGtkTreeIter = record
    stamp: cint;
    user_data, user_data2, user_data3: Pointer;
  end;
  PGtkTreeIter = ^TGtkTreeIter;

const
  GTK_WINDOW_TOPLEVEL = 0;
  GTK_WINDOW_POPUP = 1;
  GTK_ORIENTATION_HORIZONTAL = 0;
  GTK_ORIENTATION_VERTICAL = 1;
  G_TYPE_STRING = 16 shl 2;
  G_TYPE_BOOLEAN = 5 shl 2;
  G_TYPE_INT = 6 shl 2;
  CAIRO_FORMAT_A8 = 2;
  CAIRO_FORMAT_ARGB32 = 0;

var
  pango_cairo_font_map_get_default: function: Pointer; cdecl;
  pango_font_map_list_families: procedure(fontmap: Pointer; out families: PPointer; out n_families: LongInt); cdecl;
  pango_font_family_get_name: function(family: Pointer): PAnsiChar; cdecl;
  g_free: procedure(mem: Pointer); cdecl;
  g_object_ref: function(obj: Pointer): Pointer; cdecl;
  g_object_unref: procedure(obj: Pointer); cdecl;
  g_object_ref_sink: function(obj: Pointer): Pointer; cdecl;
  g_object_set_data: procedure(obj: Pointer; key: PAnsiChar; data: Pointer); cdecl;
  g_object_get_data: function(obj: Pointer; key: PAnsiChar): Pointer; cdecl;
  g_signal_connect_data: function(instance: Pointer; signal: PAnsiChar; handler, data, destroy: Pointer; flags: cint): culong; cdecl;
  g_timeout_add: function(interval: cuint; func, data: Pointer): cuint; cdecl;
  g_source_remove: function(tag: cuint): cint; cdecl;
  g_error_free: procedure(error: PGError); cdecl;
  g_slist_free: procedure(list: PGSList); cdecl;
  g_set_prgname: procedure(name: PAnsiChar); cdecl;
  g_set_application_name: procedure(name: PAnsiChar); cdecl;

  gtk_init_check: function(argc, argv: Pointer): cint; cdecl;
  gtk_main_iteration_do: function(blocking: cint): cint; cdecl;
  gtk_events_pending: function: cint; cdecl;
  gtk_css_provider_new: function: Pointer; cdecl;
  gtk_css_provider_load_from_data: function(provider: Pointer; data: PAnsiChar; length: PtrInt; error: Pointer): cint; cdecl;
  gtk_style_context_add_provider_for_screen: procedure(screen, provider: Pointer; priority: cuint); cdecl;
  gdk_screen_get_default: function: Pointer; cdecl;
  gdk_set_allowed_backends: procedure(backends: PAnsiChar); cdecl;
  gtk_widget_realize: procedure(w: PGtkWidget); cdecl;
  gdk_window_set_override_redirect: procedure(window: Pointer; value: cint); cdecl;
  gdk_event_handler_set: procedure(func, data, notify: Pointer); cdecl;
  gtk_main_do_event: procedure(event: Pointer); cdecl;
  gdk_event_get_root_coords: function(event: Pointer; x, y: pcdouble): cint; cdecl;
  gdk_seat_grab: function(seat, window: Pointer; capabilities: cuint; ownerEvents: cint; cursor, event, prepare, data: Pointer): cint; cdecl;
  gdk_seat_ungrab: procedure(seat: Pointer); cdecl;
  gtk_window_is_active: function(window: PGtkWidget): cint; cdecl;
  cairo_image_surface_get_data: function(surface: Pointer): PByte; cdecl;
  cairo_image_surface_get_stride: function(surface: Pointer): cint; cdecl;
  cairo_surface_mark_dirty: procedure(surface: Pointer); cdecl;
  pango_layout_set_spacing: procedure(layout: Pointer; spacing: cint); cdecl;
  pango_layout_get_line_count: function(layout: Pointer): cint; cdecl;
  pango_layout_index_to_pos: procedure(layout: Pointer; index: cint; pos: pcint); cdecl;

  gtk_window_new: function(kind: cint): PGtkWidget; cdecl;
  gtk_window_set_titlebar: procedure(w, titlebar: PGtkWidget); cdecl;
  gtk_icon_theme_get_default: function: Pointer; cdecl;
  gtk_icon_theme_has_icon: function(theme: Pointer; name: PAnsiChar): cint; cdecl;
  gtk_button_new_from_icon_name: function(name: PAnsiChar; size: cint): PGtkWidget; cdecl;
  gtk_button_new_with_label: function(text: PAnsiChar): PGtkWidget; cdecl;
  gtk_header_bar_pack_end: procedure(bar, child: PGtkWidget); cdecl;
  gtk_window_iconify: procedure(w: PGtkWidget); cdecl;
  gtk_window_begin_move_drag: procedure(w: PGtkWidget; button, root_x, root_y: cint; timestamp: LongWord); cdecl;
  gtk_window_begin_resize_drag: procedure(w: PGtkWidget; edge, button, root_x, root_y: cint; timestamp: LongWord); cdecl;
  gtk_window_maximize: procedure(w: PGtkWidget); cdecl;
  gtk_window_fullscreen: procedure(w: PGtkWidget); cdecl;
  gtk_window_unfullscreen: procedure(w: PGtkWidget); cdecl;
  gtk_window_unmaximize: procedure(w: PGtkWidget); cdecl;
  gtk_window_is_maximized: function(w: PGtkWidget): cint; cdecl;
  gtk_window_close: procedure(w: PGtkWidget); cdecl;
  gdk_get_default_root_window: function: Pointer; cdecl;
  gdk_window_get_width: function(window: Pointer): cint; cdecl;
  gdk_window_get_height: function(window: Pointer): cint; cdecl;
  gdk_pixbuf_get_from_window: function(window: Pointer; x, y, width, height: cint): Pointer; cdecl;
  gdk_pixbuf_get_pixels: function(pixbuf: Pointer): PByte; cdecl;
  gdk_pixbuf_get_rowstride: function(pixbuf: Pointer): cint; cdecl;
  gdk_pixbuf_get_n_channels: function(pixbuf: Pointer): cint; cdecl;
  gdk_cairo_region_create_from_surface: function(surface: Pointer): Pointer; cdecl;
  cairo_region_destroy: procedure(region: Pointer); cdecl;
  cairo_region_create: function: Pointer; cdecl;
  gdk_window_raise: procedure(window: Pointer); cdecl;
  gdk_window_restack: procedure(window, sibling: Pointer; above: cint); cdecl;
  gdk_window_input_shape_combine_region: procedure(window, region: Pointer; x, y: cint); cdecl;
  gdk_window_shape_combine_region: procedure(window, region: Pointer; x, y: cint); cdecl;
  cairo_set_operator: procedure(cr: PCairo; op: cint); cdecl;
  gtk_widget_set_visual: procedure(w: PGtkWidget; visual: Pointer); cdecl;
  gtk_widget_set_app_paintable: procedure(w: PGtkWidget; value: cint); cdecl;
  gdk_screen_get_rgba_visual: function(screen: Pointer): Pointer; cdecl;
  gdk_screen_is_composited: function(screen: Pointer): cint; cdecl;
  gtk_window_set_position: procedure(w: PGtkWidget; position: cint); cdecl;
  gtk_header_bar_new: function: PGtkWidget; cdecl;
  gtk_header_bar_set_title: procedure(bar: PGtkWidget; title: PAnsiChar); cdecl;
  gtk_header_bar_set_show_close_button: procedure(bar: PGtkWidget; value: cint); cdecl;
  gtk_header_bar_set_decoration_layout: procedure(bar: PGtkWidget; layout: PAnsiChar); cdecl;
  gtk_widget_set_name: procedure(w: PGtkWidget; name: PAnsiChar); cdecl;
  gtk_style_context_remove_provider_for_screen: procedure(screen, provider: Pointer); cdecl;
  gtk_window_set_title: procedure(w: PGtkWidget; title: PAnsiChar); cdecl;
  gtk_window_set_default_size: procedure(w: PGtkWidget; width, height: cint); cdecl;
  gtk_window_resize: procedure(w: PGtkWidget; width, height: cint); cdecl;
  gtk_window_move: procedure(w: PGtkWidget; x, y: cint); cdecl;
  gtk_window_get_size: procedure(w: PGtkWidget; width, height: pcint); cdecl;
  gtk_window_get_position: procedure(w: PGtkWidget; x, y: pcint); cdecl;
  gtk_window_set_resizable: procedure(w: PGtkWidget; value: cint); cdecl;
  gtk_window_set_decorated: procedure(w: PGtkWidget; value: cint); cdecl;
  gtk_window_set_deletable: procedure(w: PGtkWidget; value: cint); cdecl;
  gtk_window_set_keep_above: procedure(w: PGtkWidget; value: cint); cdecl;
  gtk_window_set_transient_for: procedure(w, parent: PGtkWidget); cdecl;
  gtk_window_set_modal: procedure(w: PGtkWidget; value: cint); cdecl;
  gtk_window_set_type_hint: procedure(w: PGtkWidget; hint: cint); cdecl;
  gtk_window_set_skip_taskbar_hint: procedure(w: PGtkWidget; value: cint); cdecl;
  gtk_window_set_accept_focus: procedure(w: PGtkWidget; value: cint); cdecl;
  gtk_window_set_icon: procedure(w: PGtkWidget; pixbuf: Pointer); cdecl;
  gtk_window_set_default_icon: procedure(pixbuf: Pointer); cdecl;
  gtk_window_present: procedure(w: PGtkWidget); cdecl;
  gtk_window_add_accel_group: procedure(w: PGtkWidget; group: Pointer); cdecl;
  gtk_window_remove_accel_group: procedure(w: PGtkWidget; group: Pointer); cdecl;
  gtk_window_get_focus: function(w: PGtkWidget): PGtkWidget; cdecl;

  gtk_widget_show: procedure(w: PGtkWidget); cdecl;
  gtk_widget_show_all: procedure(w: PGtkWidget); cdecl;
  gtk_widget_hide: procedure(w: PGtkWidget); cdecl;
  gtk_widget_destroy: procedure(w: PGtkWidget); cdecl;
  gtk_widget_queue_draw: procedure(w: PGtkWidget); cdecl;
  gtk_widget_queue_draw_area: procedure(w: PGtkWidget; x, y, width, height: cint); cdecl;
  gtk_widget_set_size_request: procedure(w: PGtkWidget; width, height: cint); cdecl;
  gtk_widget_set_sensitive: procedure(w: PGtkWidget; value: cint); cdecl;
  gtk_widget_set_visible: procedure(w: PGtkWidget; value: cint); cdecl;
  gtk_widget_get_visible: function(w: PGtkWidget): cint; cdecl;
  gtk_widget_set_opacity: procedure(w: PGtkWidget; value: cdouble); cdecl;
  gtk_widget_set_can_focus: procedure(w: PGtkWidget; value: cint); cdecl;
  gtk_widget_grab_focus: procedure(w: PGtkWidget); cdecl;
  gtk_widget_add_events: procedure(w: PGtkWidget; events: cint); cdecl;
  gtk_widget_get_allocated_width: function(w: PGtkWidget): cint; cdecl;
  gtk_widget_get_allocated_height: function(w: PGtkWidget): cint; cdecl;
  gtk_widget_get_window: function(w: PGtkWidget): Pointer; cdecl;
  gtk_widget_get_preferred_height: procedure(w: PGtkWidget; minimum, natural: pcint); cdecl;
  gtk_widget_get_scale_factor: function(w: PGtkWidget): cint; cdecl;
  gtk_widget_set_hexpand: procedure(w: PGtkWidget; value: cint); cdecl;
  gtk_widget_set_vexpand: procedure(w: PGtkWidget; value: cint); cdecl;
  gtk_widget_is_focus: function(w: PGtkWidget): cint; cdecl;
  gtk_widget_add_accelerator: procedure(w: PGtkWidget; signal: PAnsiChar; group: Pointer; key: cuint; mods, flags: cint); cdecl;
  gtk_accelerator_parse: procedure(accel: PAnsiChar; key, mods: pcuint); cdecl;
  gtk_accel_group_new: function: Pointer; cdecl;
  gtk_cairo_should_draw_window: function(cr: PCairo; window: Pointer): cint; cdecl;

  gtk_container_add: procedure(c, w: PGtkWidget); cdecl;
  gtk_box_new: function(orientation, spacing: cint): PGtkWidget; cdecl;
  gtk_box_pack_start: procedure(box, child: PGtkWidget; expand, fill: cint; padding: cuint); cdecl;
  gtk_box_reorder_child: procedure(box, child: PGtkWidget; position: cint); cdecl;
  gtk_layout_new: function(h, v: Pointer): PGtkWidget; cdecl;
  gtk_layout_put: procedure(layout, child: PGtkWidget; x, y: cint); cdecl;
  gtk_layout_move: procedure(layout, child: PGtkWidget; x, y: cint); cdecl;
  gtk_layout_get_bin_window: function(layout: PGtkWidget): Pointer; cdecl;

  gtk_button_new: function: PGtkWidget; cdecl;
  gtk_button_set_label: procedure(button: PGtkWidget; text: PAnsiChar); cdecl;
  gtk_button_set_relief: procedure(button: PGtkWidget; relief: cint); cdecl;
  gtk_button_set_image: procedure(button, image: PGtkWidget); cdecl;
  gtk_button_set_always_show_image: procedure(button: PGtkWidget; value: cint); cdecl;
  gtk_check_button_new: function: PGtkWidget; cdecl;
  gtk_radio_button_new: function(group: Pointer): PGtkWidget; cdecl;
  gtk_radio_button_new_from_widget: function(member: PGtkWidget): PGtkWidget; cdecl;
  gtk_toggle_button_set_active: procedure(button: PGtkWidget; value: cint); cdecl;
  gtk_toggle_button_get_active: function(button: PGtkWidget): cint; cdecl;

  gtk_entry_new: function: PGtkWidget; cdecl;
  gtk_entry_set_text: procedure(entry: PGtkWidget; text: PAnsiChar); cdecl;
  gtk_entry_get_text: function(entry: PGtkWidget): PAnsiChar; cdecl;
  gtk_entry_set_visibility: procedure(entry: PGtkWidget; value: cint); cdecl;
  gtk_entry_set_placeholder_text: procedure(entry: PGtkWidget; text: PAnsiChar); cdecl;
  gtk_entry_set_has_frame: procedure(entry: PGtkWidget; value: cint); cdecl;
  gtk_entry_set_width_chars: procedure(entry: PGtkWidget; value: cint); cdecl;

  gtk_text_view_new: function: PGtkWidget; cdecl;
  gtk_text_view_get_buffer: function(view: PGtkWidget): Pointer; cdecl;
  gtk_text_view_set_editable: procedure(view: PGtkWidget; value: cint); cdecl;
  gtk_text_view_set_wrap_mode: procedure(view: PGtkWidget; mode: cint); cdecl;
  gtk_widget_set_tooltip_text: procedure(w: PGtkWidget; text: PAnsiChar); cdecl;
  gtk_widget_get_style_context: function(w: PGtkWidget): Pointer; cdecl;
  gtk_render_background: procedure(context: Pointer; cr: PCairo; x, y, width, height: cdouble); cdecl;
  gtk_style_context_add_provider: procedure(context, provider: Pointer; priority: cuint); cdecl;
  gtk_editable_set_editable: procedure(editable: PGtkWidget; value: cint); cdecl;
  gtk_entry_set_alignment: procedure(entry: PGtkWidget; xalign: Single); cdecl;
  gtk_text_view_set_justification: procedure(view: PGtkWidget; justification: cint); cdecl;
  gtk_button_set_image_position: procedure(button: PGtkWidget; position: cint); cdecl;
  gtk_bin_get_child: function(bin: PGtkWidget): PGtkWidget; cdecl;
  gtk_widget_set_halign: procedure(w: PGtkWidget; align: cint); cdecl;
  gtk_widget_set_direction: procedure(w: PGtkWidget; direction: cint); cdecl;
  gtk_toggle_button_set_inconsistent: procedure(button: PGtkWidget; value: cint); cdecl;
  gtk_orientable_set_orientation: procedure(orientable: PGtkWidget; orientation: cint); cdecl;
  gtk_range_set_inverted: procedure(range: PGtkWidget; value: cint); cdecl;
  gtk_scale_add_mark: procedure(scale: PGtkWidget; value: cdouble; position: cint; markup: PAnsiChar); cdecl;
  gtk_scale_clear_marks: procedure(scale: PGtkWidget); cdecl;
  gtk_progress_bar_pulse: procedure(bar: PGtkWidget); cdecl;
  gtk_spin_button_set_wrap: procedure(button: PGtkWidget; value: cint); cdecl;
  gtk_tree_view_set_grid_lines: procedure(view: PGtkWidget; lines: cint); cdecl;
  gtk_cell_layout_get_cells: function(layout: Pointer): Pointer; cdecl;
  gtk_cell_renderer_set_fixed_size: procedure(cell: Pointer; width, height: cint); cdecl;
  g_list_free: procedure(list: Pointer); cdecl;
  gtk_container_get_children: function(container: PGtkWidget): Pointer; cdecl;
  gtk_label_set_xalign: procedure(labelw: PGtkWidget; xalign: Single); cdecl;
  gtk_text_buffer_set_text: procedure(buffer: Pointer; text: PAnsiChar; len: cint); cdecl;
  gtk_text_buffer_get_text: function(buffer: Pointer; first, last: PGtkTextIter; hidden: cint): PAnsiChar; cdecl;
  gtk_text_buffer_get_bounds: procedure(buffer: Pointer; first, last: PGtkTextIter); cdecl;

  gtk_scrolled_window_new: function(h, v: Pointer): PGtkWidget; cdecl;
  gtk_scrolled_window_set_shadow_type: procedure(w: PGtkWidget; kind: cint); cdecl;

  gtk_combo_box_text_new: function: PGtkWidget; cdecl;
  gtk_combo_box_text_append_text: procedure(combo: PGtkWidget; text: PAnsiChar); cdecl;
  gtk_combo_box_text_remove_all: procedure(combo: PGtkWidget); cdecl;
  gtk_combo_box_set_active: procedure(combo: PGtkWidget; index: cint); cdecl;
  gtk_combo_box_get_active: function(combo: PGtkWidget): cint; cdecl;

  gtk_scale_new_with_range: function(orientation: cint; min, max, step: cdouble): PGtkWidget; cdecl;
  gtk_scale_set_draw_value: procedure(scale: PGtkWidget; value: cint); cdecl;
  gtk_range_set_range: procedure(range: PGtkWidget; min, max: cdouble); cdecl;
  gtk_range_set_value: procedure(range: PGtkWidget; value: cdouble); cdecl;
  gtk_range_get_value: function(range: PGtkWidget): cdouble; cdecl;
  gtk_progress_bar_new: function: PGtkWidget; cdecl;
  gtk_progress_bar_set_fraction: procedure(bar: PGtkWidget; value: cdouble); cdecl;
  gtk_spin_button_new_with_range: function(min, max, step: cdouble): PGtkWidget; cdecl;
  gtk_spin_button_set_range: procedure(spin: PGtkWidget; min, max: cdouble); cdecl;
  gtk_spin_button_set_value: procedure(spin: PGtkWidget; value: cdouble); cdecl;
  gtk_spin_button_get_value: function(spin: PGtkWidget): cdouble; cdecl;
  gtk_spin_button_set_increments: procedure(spin: PGtkWidget; step, page: cdouble); cdecl;
  gtk_spin_button_set_digits: procedure(spin: PGtkWidget; digits: cuint); cdecl;

  gtk_list_store_newv: function(count: cint; types: Pointer): Pointer; cdecl;
  gtk_list_store_append: procedure(store: Pointer; iter: PGtkTreeIter); cdecl;
  gtk_list_store_set: procedure(store: Pointer; iter: PGtkTreeIter); cdecl varargs;
  gtk_tree_store_newv: function(count: cint; types: Pointer): Pointer; cdecl;
  gtk_tree_store_append: procedure(store: Pointer; iter, parent: PGtkTreeIter); cdecl;
  gtk_tree_store_set: procedure(store: Pointer; iter: PGtkTreeIter); cdecl varargs;
  gtk_tree_model_get_iter_first: function(model: Pointer; iter: PGtkTreeIter): cint; cdecl;
  gtk_tree_model_iter_next: function(model: Pointer; iter: PGtkTreeIter): cint; cdecl;
  gtk_tree_model_iter_children: function(model: Pointer; iter, parent: PGtkTreeIter): cint; cdecl;
  gtk_tree_model_get_path: function(model: Pointer; iter: PGtkTreeIter): Pointer; cdecl;
  gtk_tree_model_get: procedure(model: Pointer; iter: PGtkTreeIter); cdecl varargs;
  gtk_tree_view_new: function: PGtkWidget; cdecl;
  gtk_tree_view_set_model: procedure(view: PGtkWidget; model: Pointer); cdecl;
  gtk_tree_view_get_model: function(view: PGtkWidget): Pointer; cdecl;
  gtk_tree_view_set_headers_visible: procedure(view: PGtkWidget; value: cint); cdecl;
  gtk_tree_view_get_selection: function(view: PGtkWidget): Pointer; cdecl;
  gtk_tree_view_append_column: function(view: PGtkWidget; column: Pointer): cint; cdecl;
  gtk_tree_view_get_column: function(view: PGtkWidget; index: cint): Pointer; cdecl;
  gtk_tree_view_remove_column: function(view: PGtkWidget; column: Pointer): cint; cdecl;
  gtk_tree_view_expand_row: function(view: PGtkWidget; path: Pointer; all: cint): cint; cdecl;
  gtk_tree_view_column_new: function: Pointer; cdecl;
  gtk_tree_view_column_set_title: procedure(column: Pointer; title: PAnsiChar); cdecl;
  gtk_tree_view_column_set_fixed_width: procedure(column: Pointer; width: cint); cdecl;
  gtk_tree_view_column_set_resizable: procedure(column: Pointer; value: cint); cdecl;
  gtk_tree_view_column_pack_start: procedure(column, cell: Pointer; expand: cint); cdecl;
  gtk_tree_view_column_add_attribute: procedure(column, cell: Pointer; attribute: PAnsiChar; index: cint); cdecl;
  gtk_cell_renderer_text_new: function: Pointer; cdecl;
  gtk_tree_selection_get_selected: function(selection: Pointer; model: PPointer; iter: PGtkTreeIter): cint; cdecl;
  gtk_tree_selection_select_iter: procedure(selection: Pointer; iter: PGtkTreeIter); cdecl;
  gtk_tree_selection_unselect_all: procedure(selection: Pointer); cdecl;
  gtk_tree_path_free: procedure(path: Pointer); cdecl;

  gtk_label_new: function(text: PAnsiChar): PGtkWidget; cdecl;
  gtk_frame_new: function(text: PAnsiChar): PGtkWidget; cdecl;
  gtk_image_new_from_pixbuf: function(pixbuf: Pointer): PGtkWidget; cdecl;

  gtk_menu_bar_new: function: PGtkWidget; cdecl;
  gtk_menu_new: function: PGtkWidget; cdecl;
  gtk_menu_item_new_with_label: function(text: PAnsiChar): PGtkWidget; cdecl;
  gtk_check_menu_item_new_with_label: function(text: PAnsiChar): PGtkWidget; cdecl;
  gtk_check_menu_item_set_active: procedure(item: PGtkWidget; value: cint); cdecl;
  gtk_separator_menu_item_new: function: PGtkWidget; cdecl;
  gtk_menu_item_set_submenu: procedure(item, menu: PGtkWidget); cdecl;
  gtk_menu_shell_append: procedure(shell, item: PGtkWidget); cdecl;
  gtk_menu_popup_at_rect: procedure(menu: PGtkWidget; window: Pointer; rect: PGdkRectangle; rect_anchor, menu_anchor: cint; event: Pointer); cdecl;
  gdk_screen_get_monitor_workarea: procedure(screen: Pointer; monitor: cint; dest: PGdkRectangle); cdecl;
  gtk_menu_popup_at_pointer: procedure(menu: PGtkWidget; event: Pointer); cdecl;
  gtk_status_icon_new_from_pixbuf: function(pixbuf: Pointer): Pointer; cdecl;
  gtk_status_icon_set_from_pixbuf: procedure(icon, pixbuf: Pointer); cdecl;
  gtk_status_icon_set_tooltip_text: procedure(icon: Pointer; text: PAnsiChar); cdecl;
  gtk_status_icon_set_visible: procedure(icon: Pointer; visible: cint); cdecl;

  gtk_dialog_new: function: PGtkWidget; cdecl;
  gtk_dialog_add_button: function(dialog: PGtkWidget; text: PAnsiChar; response: cint): PGtkWidget; cdecl;
  gtk_dialog_set_default_response: procedure(dialog: PGtkWidget; response: cint); cdecl;
  gtk_dialog_get_content_area: function(dialog: PGtkWidget): PGtkWidget; cdecl;
  gtk_dialog_run: function(dialog: PGtkWidget): cint; cdecl;
  gtk_file_chooser_dialog_new: function(title: PAnsiChar; parent: PGtkWidget; action: cint; first: PAnsiChar): PGtkWidget; cdecl varargs;
  gtk_file_chooser_set_select_multiple: procedure(chooser: PGtkWidget; value: cint); cdecl;
  gtk_file_chooser_set_current_folder: function(chooser: PGtkWidget; path: PAnsiChar): cint; cdecl;
  gtk_file_chooser_set_current_name: procedure(chooser: PGtkWidget; name: PAnsiChar); cdecl;
  gtk_file_chooser_set_do_overwrite_confirmation: procedure(chooser: PGtkWidget; value: cint); cdecl;
  gtk_file_chooser_get_filenames: function(chooser: PGtkWidget): PGSList; cdecl;
  gtk_file_chooser_add_filter: procedure(chooser: PGtkWidget; filter: Pointer); cdecl;
  gtk_file_filter_new: function: Pointer; cdecl;
  gtk_file_filter_set_name: procedure(filter: Pointer; name: PAnsiChar); cdecl;
  gtk_file_filter_add_pattern: procedure(filter: Pointer; pattern: PAnsiChar); cdecl;
  gtk_color_chooser_dialog_new: function(title: PAnsiChar; parent: PGtkWidget): PGtkWidget; cdecl;
  gtk_color_chooser_set_rgba: procedure(chooser: PGtkWidget; color: PGdkRGBA); cdecl;
  gtk_color_chooser_get_rgba: procedure(chooser: PGtkWidget; color: PGdkRGBA); cdecl;
  gtk_font_chooser_dialog_new: function(title: PAnsiChar; parent: PGtkWidget): PGtkWidget; cdecl;
  gtk_font_chooser_set_font: procedure(chooser: PGtkWidget; name: PAnsiChar); cdecl;
  gtk_font_chooser_get_font_desc: function(chooser: PGtkWidget): Pointer; cdecl;

  gtk_clipboard_get: function(selection: Pointer): Pointer; cdecl;
  gtk_clipboard_set_text: procedure(clipboard: Pointer; text: PAnsiChar; len: cint); cdecl;
  gtk_clipboard_wait_for_text: function(clipboard: Pointer): PAnsiChar; cdecl;

  gdk_event_get_coords: function(event: Pointer; x, y: pcdouble): cint; cdecl;
  gdk_event_get_state: function(event: Pointer; state: pcuint): cint; cdecl;
  gdk_event_get_button: function(event: Pointer; button: pcuint): cint; cdecl;
  gdk_event_get_keyval: function(event: Pointer; keyval: pcuint): cint; cdecl;
  gdk_event_get_event_type: function(event: Pointer): cint; cdecl;
  gdk_event_get_scroll_deltas: function(event: Pointer; x, y: pcdouble): cint; cdecl;
  gdk_event_get_scroll_direction: function(event: Pointer; direction: pcint): cint; cdecl;
  gdk_event_get_window: function(event: Pointer): Pointer; cdecl;
  gdk_keyval_to_unicode: function(keyval: cuint): cuint32; cdecl;
  gdk_window_get_origin: function(window: Pointer; x, y: pcint): cint; cdecl;
  gdk_display_get_default: function: Pointer; cdecl;
  gdk_display_get_primary_monitor: function(display: Pointer): Pointer; cdecl;
  gdk_display_get_monitor: function(display: Pointer; index: cint): Pointer; cdecl;
  gdk_display_get_monitor_at_point: function(display: Pointer; x, y: cint): Pointer; cdecl;
  gdk_display_get_default_seat: function(display: Pointer): Pointer; cdecl;
  gdk_seat_get_pointer: function(seat: Pointer): Pointer; cdecl;
  gdk_device_get_position: procedure(device: Pointer; screen: PPointer; x, y: pcint); cdecl;
  gdk_monitor_get_workarea: procedure(monitor: Pointer; area: PGdkRectangle); cdecl;
  gdk_cursor_new_from_name: function(display: Pointer; name: PAnsiChar): Pointer; cdecl;
  gdk_window_set_cursor: procedure(window, cursor: Pointer); cdecl;
  gdk_atom_intern_static_string: function(name: PAnsiChar): Pointer; cdecl;
  gdk_cairo_set_source_pixbuf: procedure(cr: PCairo; pixbuf: Pointer; x, y: cdouble); cdecl;

  gdk_pixbuf_new_from_file: function(filename: PAnsiChar; error: Pointer): Pointer; cdecl;
  gdk_pixbuf_loader_new: function: Pointer; cdecl;
  gdk_pixbuf_loader_write: function(loader: Pointer; buf: Pointer; count: csize_t; error: Pointer): cint; cdecl;
  gdk_pixbuf_loader_close: function(loader: Pointer; error: Pointer): cint; cdecl;
  gdk_pixbuf_loader_get_pixbuf: function(loader: Pointer): Pointer; cdecl;
  gdk_pixbuf_get_width: function(pixbuf: Pointer): cint; cdecl;
  gdk_pixbuf_get_height: function(pixbuf: Pointer): cint; cdecl;
  gdk_pixbuf_get_from_surface: function(surface: Pointer; x, y, width, height: cint): Pointer; cdecl;
  gdk_pixbuf_save: function(pixbuf: Pointer; filename, kind: PAnsiChar; error: Pointer; first: Pointer): cint; cdecl varargs;

  cairo_create: function(surface: Pointer): PCairo; cdecl;
  cairo_destroy: procedure(cr: PCairo); cdecl;
  cairo_save: procedure(cr: PCairo); cdecl;
  cairo_restore: procedure(cr: PCairo); cdecl;
  cairo_translate: procedure(cr: PCairo; x, y: cdouble); cdecl;
  cairo_scale: procedure(cr: PCairo; x, y: cdouble); cdecl;
  cairo_rotate: procedure(cr: PCairo; angle: cdouble); cdecl;
  cairo_transform: procedure(cr: PCairo; matrix: Pointer); cdecl;
  cairo_set_source_rgba: procedure(cr: PCairo; r, g, b, a: cdouble); cdecl;
  cairo_set_source: procedure(cr: PCairo; pattern: Pointer); cdecl;
  cairo_set_line_width: procedure(cr: PCairo; width: cdouble); cdecl;
  cairo_set_line_cap: procedure(cr: PCairo; cap: cint); cdecl;
  cairo_set_line_join: procedure(cr: PCairo; join: cint); cdecl;
  cairo_set_dash: procedure(cr: PCairo; dashes: pcdouble; count: cint; offset: cdouble); cdecl;
  cairo_new_path: procedure(cr: PCairo); cdecl;
  cairo_new_sub_path: procedure(cr: PCairo); cdecl;
  cairo_move_to: procedure(cr: PCairo; x, y: cdouble); cdecl;
  cairo_line_to: procedure(cr: PCairo; x, y: cdouble); cdecl;
  cairo_curve_to: procedure(cr: PCairo; x1, y1, x2, y2, x3, y3: cdouble); cdecl;
  cairo_arc: procedure(cr: PCairo; xc, yc, radius, a1, a2: cdouble); cdecl;
  cairo_rectangle: procedure(cr: PCairo; x, y, w, h: cdouble); cdecl;
  cairo_close_path: procedure(cr: PCairo); cdecl;
  cairo_fill: procedure(cr: PCairo); cdecl;
  cairo_stroke: procedure(cr: PCairo); cdecl;
  cairo_clip: procedure(cr: PCairo); cdecl;
  cairo_clip_extents: procedure(cr: PCairo; x1, y1, x2, y2: pcdouble); cdecl;
  cairo_paint: procedure(cr: PCairo); cdecl;
  cairo_paint_with_alpha: procedure(cr: PCairo; alpha: cdouble); cdecl;
  cairo_mask_surface: procedure(cr: PCairo; surface: Pointer; x, y: cdouble); cdecl;
  cairo_push_group: procedure(cr: PCairo); cdecl;
  cairo_pop_group_to_source: procedure(cr: PCairo); cdecl;
  cairo_set_source_surface: procedure(cr: PCairo; surface: Pointer; x, y: cdouble); cdecl;
  cairo_pattern_create_linear: function(x0, y0, x1, y1: cdouble): Pointer; cdecl;
  cairo_pattern_create_radial: function(x0, y0, r0, x1, y1, r1: cdouble): Pointer; cdecl;
  cairo_pattern_add_color_stop_rgba: procedure(pattern: Pointer; offset, r, g, b, a: cdouble); cdecl;
  cairo_pattern_destroy: procedure(pattern: Pointer); cdecl;
  cairo_image_surface_create: function(format, width, height: cint): Pointer; cdecl;
  cairo_surface_destroy: procedure(surface: Pointer); cdecl;
  cairo_surface_flush: procedure(surface: Pointer); cdecl;
  cairo_surface_status: function(surface: Pointer): cint; cdecl;
  cairo_image_surface_get_width: function(surface: Pointer): cint; cdecl;
  cairo_image_surface_get_height: function(surface: Pointer): cint; cdecl;

  pango_font_description_new: function: Pointer; cdecl;
  pango_font_description_free: procedure(desc: Pointer); cdecl;
  pango_font_description_set_family: procedure(desc: Pointer; family: PAnsiChar); cdecl;
  pango_font_description_set_absolute_size: procedure(desc: Pointer; size: cdouble); cdecl;
  pango_font_description_get_family: function(desc: Pointer): PAnsiChar; cdecl;
  pango_font_description_get_size: function(desc: Pointer): cint; cdecl;
  pango_font_description_get_weight: function(desc: Pointer): cint; cdecl;
  pango_font_description_get_style: function(desc: Pointer): cint; cdecl;
  pango_layout_set_markup: procedure(layout: Pointer; markup: PAnsiChar; len: cint); cdecl;
  pango_layout_set_font_description: procedure(layout, desc: Pointer); cdecl;
  pango_layout_set_width: procedure(layout: Pointer; width: cint); cdecl;
  pango_layout_set_height: procedure(layout: Pointer; height: cint); cdecl;
  pango_layout_set_wrap: procedure(layout: Pointer; wrap: cint); cdecl;
  pango_layout_set_ellipsize: procedure(layout: Pointer; mode: cint); cdecl;
  pango_layout_set_alignment: procedure(layout: Pointer; alignment: cint); cdecl;
  pango_layout_set_justify: procedure(layout: Pointer; value: cint); cdecl;
  pango_layout_set_indent: procedure(layout: Pointer; indent: cint); cdecl;
  pango_layout_set_line_spacing: procedure(layout: Pointer; factor: single); cdecl;
  pango_layout_get_pixel_size: procedure(layout: Pointer; width, height: pcint); cdecl;
  pango_cairo_create_layout: function(cr: PCairo): Pointer; cdecl;
  pango_cairo_update_layout: procedure(cr: PCairo; layout: Pointer); cdecl;
  pango_cairo_show_layout: procedure(cr: PCairo; layout: Pointer); cdecl;
  pango_cairo_layout_path: procedure(cr: PCairo; layout: Pointer); cdecl;

procedure LoadGtkLibraries;
procedure InitializeGtkDisplay;
function GtkText(const AText: UnicodeString): UTF8String;
procedure GtkConnect(AInstance: Pointer; ASignal: PAnsiChar; AHandler, AData: Pointer);

implementation

const
  LibraryNames: array[0..8] of String = (
    'libglib-2.0.so.0', 'libgobject-2.0.so.0', 'libgtk-3.so.0', 'libgdk-3.so.0',
    'libgdk_pixbuf-2.0.so.0', 'libcairo.so.2', 'libpango-1.0.so.0',
    'libpangocairo-1.0.so.0', 'libgio-2.0.so.0');

var
  Libraries: array[0..8] of TLibHandle;
  Loaded: Boolean = False;
  DisplayReady: Boolean = False;

procedure Resolve(var ATarget; const AName: String);
var
  I: Integer;
  P: Pointer;
begin
  P := nil;
  for I := 0 to High(Libraries) do begin
    P := GetProcedureAddress(Libraries[I], AName);
    if P <> nil then
      break;
  end;
  if P = nil then
    raise EOSError.Create(TopazMessage(tmTheGTK3LibrariesDoNotProvide, [AName]));
  Pointer(ATarget) := P;
end;

{$i inc/topaz.gtk.resolve.inc}

procedure LoadGtkLibraries;
var
  I: Integer;
begin
  if Loaded then
    exit;
  for I := 0 to High(LibraryNames) do begin
    Libraries[I] := LoadLibrary(LibraryNames[I]);
    if Libraries[I] = NilHandle then
      raise EOSError.Create(
          TopazMessage(tmTheGraphicalInterfaceRequiresGTK3Cannot, [LibraryNames[I]]));
  end;
  ResolveAll;
  Loaded := True;
end;

procedure ApplyCompactStyle;
const
  Style: PAnsiChar = 'entry, button, combobox button, spinbutton { min-height: 0; padding-top: 1px; padding-bottom: 1px; } ' +
    'button, combobox button { padding-left: 4px; padding-right: 4px; } spinbutton button { padding: 0 2px; }';
var
  Provider: Pointer;
begin
  Provider := gtk_css_provider_new();
  gtk_css_provider_load_from_data(Provider, Style, -1, nil);
  gtk_style_context_add_provider_for_screen(gdk_screen_get_default(), Provider, 600);
  g_object_unref(Provider);
end;

procedure InitializeGtkDisplay;
begin
  LoadGtkLibraries;
  if DisplayReady then
    exit;
  gdk_set_allowed_backends('x11,*');
  if gtk_init_check(nil, nil) = 0 then
    raise EOSError.Create(TopazMessage(tmCannotOpenADisplayForTheGraphical));
  DisplayReady := True;
  ApplyCompactStyle;
end;

function GtkText(const AText: UnicodeString): UTF8String;
begin
  Result := UTF8Encode(AText);
end;

procedure GtkConnect(AInstance: Pointer; ASignal: PAnsiChar; AHandler, AData: Pointer);
begin
  g_signal_connect_data(AInstance, ASignal, AHandler, AData, nil, 0);
end;

end.
