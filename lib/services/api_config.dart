/// Dominio principal
const String apiDomain = "https://losjardinesdesanjuan.com";

/// Carpeta donde están tus APIs
/// --> /public_html/tienda/api/
const String apiFolder = "/tienda/api";

/// URL base final
String get apiBaseUrl => "$apiDomain$apiFolder";

/// Construye rutas dinámicas fácilmente:
String apiUrl(String script) => "$apiBaseUrl/$script";


// ---------------------------------------------
// ENDPOINTS PRINCIPALES (ADMIN + TIENDA)
// ---------------------------------------------
class ApiRoutes {
  // ---------- AUTH ----------
  static String get login => apiUrl('login.php');

  // ---------- PRODUCTOS ----------
  static String get productsList => apiUrl('products_list.php');             // Admin
  static String get publicProducts => apiUrl('public_products_list.php');   // Usuario
  static String get productSave => apiUrl('product_save.php');
  static String get productDelete => apiUrl('product_delete.php');

  // ---------- CUPONES ----------
  static String get couponCreate => apiUrl('coupon_create.php');            // Admin
  static String get activeCoupon => apiUrl('active_coupon.php');            // Usuario

  // ---------- PEDIDOS ----------
  static String get ordersList => apiUrl('orders_list.php');                // Admin
  static String get orderUpdateStatus => apiUrl('order_update_status.php');
  static String get orderCreate => apiUrl('order_create.php');              // Usuario

  // ---------- CLIENTES ----------
  static String get customersList => apiUrl('customers_list.php');

  // ---------- DASHBOARD ----------
  static String get dashboardStats => apiUrl('dashboard_stats.php');

  // ---------- REPORTES ----------
  static String get reportsSummary => apiUrl('reports_summary.php');
}
