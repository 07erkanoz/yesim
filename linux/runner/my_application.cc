#include "my_application.h"

#include <flutter_linux/flutter_linux.h>

#include "flutter/generated_plugin_registrant.h"

struct _MyApplication {
  GtkApplication parent_instance;
  char** dart_entrypoint_arguments;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

// Pencere durumu (boyut, ekran kaplama, tam ekran) ~/.config/yesim/pencere.ini
// dosyasında saklanır; oyun bir sonraki açılışta kaldığı gibi açılır.
static gchar* window_state_path() {
  return g_build_filename(g_get_user_config_dir(), "yesim", "pencere.ini", nullptr);
}

static gboolean window_fullscreen = FALSE;

static void save_window_state(GtkWindow* window) {
  g_autoptr(GKeyFile) kf = g_key_file_new();
  gint w = 0, h = 0;
  gtk_window_get_size(window, &w, &h);
  GdkWindow* gw = gtk_widget_get_window(GTK_WIDGET(window));
  gboolean maximized = gw != nullptr && (gdk_window_get_state(gw) & GDK_WINDOW_STATE_MAXIMIZED);
  g_key_file_set_integer(kf, "pencere", "genislik", w);
  g_key_file_set_integer(kf, "pencere", "yukseklik", h);
  g_key_file_set_boolean(kf, "pencere", "buyuk", maximized);
  g_key_file_set_boolean(kf, "pencere", "tamekran", window_fullscreen);
  g_autofree gchar* path = window_state_path();
  g_autofree gchar* dir = g_path_get_dirname(path);
  g_mkdir_with_parents(dir, 0700);
  g_key_file_save_to_file(kf, path, nullptr);
}

static gboolean on_window_state(GtkWidget*, GdkEventWindowState* e, gpointer) {
  window_fullscreen = (e->new_window_state & GDK_WINDOW_STATE_FULLSCREEN) != 0;
  return FALSE;
}

static gboolean on_delete(GtkWidget* widget, GdkEvent*, gpointer) {
  // Tam ekran/büyütülmüş boyutu "normal" boyut olarak kaydetmeyelim.
  GdkWindow* gw = gtk_widget_get_window(widget);
  gboolean special = gw != nullptr &&
      (gdk_window_get_state(gw) & (GDK_WINDOW_STATE_MAXIMIZED | GDK_WINDOW_STATE_FULLSCREEN));
  if (!special) {
    save_window_state(GTK_WINDOW(widget));
  } else {
    // Yalnız bayrakları güncelle, önceki normal boyutu koru.
    g_autoptr(GKeyFile) kf = g_key_file_new();
    g_autofree gchar* path = window_state_path();
    g_key_file_load_from_file(kf, path, G_KEY_FILE_NONE, nullptr);
    g_key_file_set_boolean(kf, "pencere", "buyuk",
                           (gdk_window_get_state(gw) & GDK_WINDOW_STATE_MAXIMIZED) != 0);
    g_key_file_set_boolean(kf, "pencere", "tamekran", window_fullscreen);
    g_autofree gchar* dir = g_path_get_dirname(path);
    g_mkdir_with_parents(dir, 0700);
    g_key_file_save_to_file(kf, path, nullptr);
  }
  return FALSE;
}

// F11: tam ekran aç/kapat (Flutter tuşu görmeden önce pencere yakalar).
static gboolean on_key_press(GtkWidget* widget, GdkEventKey* e, gpointer) {
  if (e->keyval == GDK_KEY_F11) {
    if (window_fullscreen) {
      gtk_window_unfullscreen(GTK_WINDOW(widget));
    } else {
      gtk_window_fullscreen(GTK_WINDOW(widget));
    }
    return TRUE;
  }
  return FALSE;
}

// Called when first Flutter frame received.
static void first_frame_cb(MyApplication* self, FlView* view) {
  gtk_widget_show(gtk_widget_get_toplevel(GTK_WIDGET(view)));
}

// Implements GApplication::activate.
static void my_application_activate(GApplication* application) {
  MyApplication* self = MY_APPLICATION(application);

  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));
  // Başlangıç boyutu: kayıtlı boyut, yoksa ekranın ~%80'i (16:10'a yakın).
  {
    gint w = 0, h = 0;
    gboolean maximized = FALSE, fullscreen = FALSE;
    g_autoptr(GKeyFile) kf = g_key_file_new();
    g_autofree gchar* path = window_state_path();
    if (g_key_file_load_from_file(kf, path, G_KEY_FILE_NONE, nullptr)) {
      w = g_key_file_get_integer(kf, "pencere", "genislik", nullptr);
      h = g_key_file_get_integer(kf, "pencere", "yukseklik", nullptr);
      maximized = g_key_file_get_boolean(kf, "pencere", "buyuk", nullptr);
      fullscreen = g_key_file_get_boolean(kf, "pencere", "tamekran", nullptr);
    }
    if (w < 480 || h < 480) {
      GdkRectangle area = {0, 0, 1280, 800};
      GdkDisplay* display = gdk_display_get_default();
      GdkMonitor* monitor = display ? gdk_display_get_primary_monitor(display) : nullptr;
      if (monitor == nullptr && display != nullptr) monitor = gdk_display_get_monitor(display, 0);
      if (monitor != nullptr) gdk_monitor_get_workarea(monitor, &area);
      h = MAX(640, area.height * 8 / 10);
      w = MIN(area.width * 9 / 10, h * 16 / 10);
    }
    gtk_window_set_default_size(window, w, h);
    if (maximized) gtk_window_maximize(window);
    if (fullscreen) gtk_window_fullscreen(window);
  }
  GdkGeometry geo;
  geo.min_width = 480;
  geo.min_height = 560;
  gtk_window_set_geometry_hints(window, nullptr, &geo, GDK_HINT_MIN_SIZE);
  g_signal_connect(window, "window-state-event", G_CALLBACK(on_window_state), nullptr);
  g_signal_connect(window, "delete-event", G_CALLBACK(on_delete), nullptr);
  g_signal_connect(window, "key-press-event", G_CALLBACK(on_key_press), nullptr);

  // If you want to use a header bar, uncomment the following lines.
  // Header bars are commonly used in GNOME based desktop environments and
  // allow additional widgets to be added to the title bar.
  // See https://docs.gtk.org/gtk3/class.HeaderBar.html
  // GtkHeaderBar* header_bar = GTK_HEADER_BAR(gtk_header_bar_new());
  // gtk_widget_show(GTK_WIDGET(header_bar));
  // gtk_header_bar_set_show_close_button(header_bar, TRUE);
  // gtk_window_set_titlebar(window, GTK_WIDGET(header_bar));

  gtk_window_set_title(window, "Yeşim Mahjong");

  // Uygulama ikonu: paketin yanındaki flutter_assets içinden yüklenir.
  {
    g_autofree gchar* exe = g_file_read_link("/proc/self/exe", nullptr);
    if (exe != nullptr) {
      g_autofree gchar* dir = g_path_get_dirname(exe);
      g_autofree gchar* icon = g_build_filename(dir, "data", "flutter_assets", "assets", "icon", "yesim_icon.png", nullptr);
      gtk_window_set_icon_from_file(window, icon, nullptr);
    }
  }

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  // Linux'ta Impeller (GLES) büyük saydam gradyanları sert basamak gibi
  // çiziyor (ana ekran kartı yarım, oyun arka planında şerit). Skia ile
  // Android'deki görüntünün aynısı elde ediliyor.
  fl_dart_project_set_enable_impeller(project, FALSE);
  fl_dart_project_set_dart_entrypoint_arguments(
      project, self->dart_entrypoint_arguments);

  FlView* view = fl_view_new(project);
  GdkRGBA background_color;
  // İlk kare çizilene dek siyah yerine oyunun koyu yeşim masası görünsün.
  gdk_rgba_parse(&background_color, "#0D1F18");
  fl_view_set_background_color(view, &background_color);
  gtk_widget_show(GTK_WIDGET(view));
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  // Show the window when Flutter renders.
  // Requires the view to be realized so we can start rendering.
  g_signal_connect_swapped(view, "first-frame", G_CALLBACK(first_frame_cb),
                           self);
  gtk_widget_realize(GTK_WIDGET(view));

  fl_register_plugins(FL_PLUGIN_REGISTRY(view));

  gtk_widget_grab_focus(GTK_WIDGET(view));
}

// Implements GApplication::local_command_line.
static gboolean my_application_local_command_line(GApplication* application,
                                                  gchar*** arguments,
                                                  int* exit_status) {
  MyApplication* self = MY_APPLICATION(application);
  // Strip out the first argument as it is the binary name.
  self->dart_entrypoint_arguments = g_strdupv(*arguments + 1);

  g_autoptr(GError) error = nullptr;
  if (!g_application_register(application, nullptr, &error)) {
    g_warning("Failed to register: %s", error->message);
    *exit_status = 1;
    return TRUE;
  }

  g_application_activate(application);
  *exit_status = 0;

  return TRUE;
}

// Implements GApplication::startup.
static void my_application_startup(GApplication* application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application startup.

  G_APPLICATION_CLASS(my_application_parent_class)->startup(application);
}

// Implements GApplication::shutdown.
static void my_application_shutdown(GApplication* application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application shutdown.

  G_APPLICATION_CLASS(my_application_parent_class)->shutdown(application);
}

// Implements GObject::dispose.
static void my_application_dispose(GObject* object) {
  MyApplication* self = MY_APPLICATION(object);
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  G_OBJECT_CLASS(my_application_parent_class)->dispose(object);
}

static void my_application_class_init(MyApplicationClass* klass) {
  G_APPLICATION_CLASS(klass)->activate = my_application_activate;
  G_APPLICATION_CLASS(klass)->local_command_line =
      my_application_local_command_line;
  G_APPLICATION_CLASS(klass)->startup = my_application_startup;
  G_APPLICATION_CLASS(klass)->shutdown = my_application_shutdown;
  G_OBJECT_CLASS(klass)->dispose = my_application_dispose;
}

static void my_application_init(MyApplication* self) {}

MyApplication* my_application_new() {
  // Set the program name to the application ID, which helps various systems
  // like GTK and desktop environments map this running application to its
  // corresponding .desktop file. This ensures better integration by allowing
  // the application to be recognized beyond its binary name.
  g_set_prgname(APPLICATION_ID);

  return MY_APPLICATION(g_object_new(my_application_get_type(),
                                     "application-id", APPLICATION_ID, "flags",
                                     G_APPLICATION_NON_UNIQUE, nullptr));
}
