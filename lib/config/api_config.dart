class ApiConfig {
  // Konfigurasi untuk berbagai platform
  // (dikurangi: konstanta URL platform lokal yang tidak terpakai)
  
  // Gunakan IP LAN untuk semua platform (emulator + device fisik)
  static const String baseUrl = "https://gallery4u.my.id";
  
  // Endpoint autentikasi
  static const String loginPath = "/api/login";
  static const String registerPath = "/api/register";
  static const String logoutPath = "/api/logout";
  static const String userPath = "/api/user";
  static const String avatarUploadPath = "/api/user/avatar";
  static const String passwordChangePath = "/api/password/change";
  static const String passwordResetPath = "/api/password/reset";
  
  // Endpoint berita
  static const String newsLatestPath = "/api/public/news";
  static const String newsDetailPath = "/api/public/news"; // + /{id}
  // Interaksi untuk POST (berita/event) via engagement
  static const String engagementPostsPrefix = "/api/engagement/posts"; // /{id}/view, /{id}/comments, /{id}/counts
  
  // Endpoint untuk galeri
  static const String galleryPath = "/api/public/galleries";
  static const String galleryDetailPath = "/api/public/galleries"; // ID akan ditambahkan di service
  // Interaksi galeri via engagement
  static const String engagementGalleriesPrefix = "/api/engagement/galleries"; // /{id}/view, /{id}/comments, /{id}/counts, /{id}/like

  // Endpoint untuk event
  static const String eventsPath = "/api/public/events";
  static const String eventsUpcomingPath = "/api/public/events/upcoming";
  static const String eventDetailPath = "/api/public/events"; // ID akan ditambahkan di service
  // Interaksi event ikut posts engagement
  
  // Endpoint guru
  static const String teachersPath = "/api/public/teachers";
}
