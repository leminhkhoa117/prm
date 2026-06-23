# BÁO CÁO PHÂN TÍCH DỰ ÁN LUXURA STORE (FLUTTER)
*Môn học: PRM393 – Mobile Application Development*

Dự án **Luxura Store** là một ứng dụng di động thương mại điện tử cao cấp (Premium Luxury Store) được xây dựng bằng framework Flutter. Dự án được thiết kế chuẩn chỉnh để đáp ứng đầy đủ 10 yêu cầu chấm điểm của môn PRM393.

---

## 1. Kiến Trúc Kỹ Thuật (Technical Architecture)

### 1.1. Công nghệ & Thư viện sử dụng
Dự án được xây dựng dựa trên các công nghệ cốt lõi sau:
*   **Ngôn ngữ & Framework:** Dart & Flutter (SDK `^3.12.0`).
*   **State Management (Quản lý trạng thái):** Sử dụng thư viện `provider` kết hợp với `ChangeNotifierProxyProvider` để quản lý các trạng thái toàn cục và truyền dữ liệu định danh người dùng (User Session) tự động vào các ViewModel khác.
*   **Cơ sở dữ liệu (Database):**
    *   **SQLite (`sqflite`):** Sử dụng làm cơ sở dữ liệu quan hệ cục bộ cho thiết bị di động (Android & iOS) để lưu trữ tài khoản, giỏ hàng, đơn hàng, tin nhắn và thông báo.
    *   **SharedPreferences:** Sử dụng để lưu trữ phiên làm việc (session) đăng nhập cục bộ (Email, Password, trạng thái đăng nhập) và làm cơ chế **fallback database** (lưu trữ dạng JSON chuỗi) khi chạy ứng dụng trên Web hoặc Windows Desktop (những nền tảng không hỗ trợ `sqflite` mặc định).
*   **Bản đồ địa lý (Map):** Sử dụng `flutter_map` (OpenStreetMap) kết hợp với `latlong2` để ghim và điều hướng các chi nhánh cửa hàng mà không cần phụ thuộc vào Google Maps API trả phí.
*   **Thanh toán điện tử:** Tích hợp trực tiếp cổng thanh toán trực tuyến **PayOS** thông qua API và dịch vụ mã hóa chữ ký số.
*   **Mã hóa & Định dạng:**
    *   `crypto`: Sử dụng HMAC-SHA256 để ký chữ ký bảo mật cho các giao dịch PayOS.
    *   `intl`: Định dạng tiền tệ VND (`vi_VN`) và ngày tháng năm.
    *   `http`: Gửi và nhận các HTTP Request tới cổng thanh toán PayOS.
    *   `url_launcher`: Điều hướng mở liên kết thanh toán bên ngoài trình duyệt web hoặc app ngân hàng.

### 1.2. Mô hình kiến trúc phần mềm (Architecture Pattern)
Ứng dụng áp dụng mô hình **MVVM (Model - View - ViewModel)** để tách biệt rõ ràng giữa giao diện, logic xử lý dữ liệu và cấu trúc dữ liệu:
*   **Model:** Định nghĩa các lớp cấu trúc dữ liệu như `User`, `Product`, `CartItem`, `OrderModel`, `AppNotification`, `ChatMessage`, `StoreLocation`.
*   **View:** Các màn hình hiển thị trực quan (UI) nằm trong thư mục `lib/views/`. View chỉ lắng nghe sự thay đổi của ViewModel và vẽ lại giao diện tương ứng, hoàn toàn không xử lý logic nghiệp vụ.
*   **ViewModel (trong `lib/viewmodels/`):** Đóng vai trò cầu nối, chứa logic nghiệp vụ (business logic) và gọi Database/Services. Kế thừa `ChangeNotifier` để thông báo cho View vẽ lại khi dữ liệu thay đổi.

---

## 2. Thiết Kế Cơ Sở Dữ Liệu & Lưu Trữ (Database & Storage)

### 2.1. Giải pháp lưu trữ đa nền tảng (Cross-platform Database Helper)
Để chạy tốt trên cả Android, iOS, Windows và Web, file [database_helper.dart](file:///c:/Users/ADMIN/StudioProjects/prm/lib/database/database_helper.dart) triển khai một cơ chế lưu trữ thông minh:
*   **Mobile (Android & iOS):** Khởi tạo một file cơ sở dữ liệu SQLite tên `luxura.db`.
*   **Web & Desktop:** Tự động chuyển hướng (fallback) lưu trữ dữ liệu vào một bộ nhớ tạm (`_fallbackDb` dưới dạng Map). Bộ nhớ này được lưu trữ bền vững (persist) xuống bộ nhớ đệm thiết bị thông qua `SharedPreferences` dưới dạng chuỗi JSON mã hóa với các khóa: `db_users`, `db_cart_items`, `db_orders`, `db_notifications`, `db_messages`.

### 2.2. Sơ đồ các bảng dữ liệu (Database Schema)
Cơ sở dữ liệu cục bộ gồm có 5 bảng chính:

1.  **Bảng `users` (Quản lý người dùng):**
    *   `id`: `INTEGER PRIMARY KEY AUTOINCREMENT`
    *   `name`: `TEXT` (Họ tên)
    *   `email`: `TEXT UNIQUE` (Tài khoản email đăng nhập, duy nhất)
    *   `password`: `TEXT` (Mật khẩu)

2.  **Bảng `cart_items` (Quản lý giỏ hàng tạm thời):**
    *   `id`: `INTEGER PRIMARY KEY AUTOINCREMENT`
    *   `userId`: `INTEGER` (Liên kết với `users.id`)
    *   `productId`: `INTEGER` (Mã sản phẩm)
    *   `quantity`: `INTEGER` (Số lượng đặt)

3.  **Bảng `orders` (Quản lý đơn hàng đã đặt):**
    *   `id`: `TEXT PRIMARY KEY` (Mã đơn hàng dạng `ORD-[timestamp]`)
    *   `userId`: `INTEGER` (Liên kết với `users.id`)
    *   `date`: `TEXT` (Thời gian đặt hàng)
    *   `status`: `TEXT` (Trạng thái đơn hàng, mặc định là "Đang xử lý")
    *   `total`: `REAL` (Tổng tiền đơn hàng sau khi tính thuế và mã giảm giá)
    *   `shippingAddress`: `TEXT` (Địa chỉ giao hàng)
    *   `itemNames`: `TEXT` (Danh sách các tên sản phẩm và số lượng tương ứng, lưu dưới dạng chuỗi)

4.  **Bảng `notifications` (Quản lý thông báo người dùng):**
    *   `id`: `TEXT PRIMARY KEY` (Mã thông báo dạng `NTF-[timestamp]`)
    *   `userId`: `INTEGER` (Liên kết với `users.id`)
    *   `title`: `TEXT` (Tiêu đề thông báo)
    *   `body`: `TEXT` (Nội dung chi tiết thông báo)
    *   `timestamp`: `TEXT` (Thời gian phát thông báo)
    *   `isRead`: `INTEGER` (Trạng thái đọc: `0` là chưa đọc, `1` là đã đọc)

5.  **Bảng `messages` (Quản lý tin nhắn hỗ trợ chat):**
    *   `id`: `TEXT PRIMARY KEY` (Mã tin nhắn dạng `MSG-[timestamp]`)
    *   `userId`: `INTEGER` (Liên kết với `users.id`)
    *   `text`: `TEXT` (Nội dung tin nhắn)
    *   `timestamp`: `TEXT` (Thời điểm gửi tin nhắn)
    *   `isMe`: `INTEGER` (Trạng thái người gửi: `1` là tin nhắn của người dùng gửi đi, `0` là tin nhắn phản hồi của Bot hỗ trợ)

---

## 3. Các Chức Năng Chính Của Ứng Dụng (Functional Analysis)

### 3.1. Xác thực & Quản lý phiên (Authentication & Session)
*   **Màn hình:** `views/auth/login_screen.dart` & `views/auth/register_screen.dart`.
*   **Logic xử lý:** [auth_viewmodel.dart](file:///c:/Users/ADMIN/StudioProjects/prm/lib/viewmodels/auth_viewmodel.dart).
*   **Chức năng:**
    *   Đăng ký tài khoản mới: Kiểm tra tính hợp lệ của email (regex), chống trùng lặp email thông qua khóa `UNIQUE` trong DB.
    *   Đăng nhập tài khoản: Xác thực thông tin người dùng từ cơ sở dữ liệu.
    *   Tự động đăng nhập: Lưu trữ thông tin đăng nhập vào `SharedPreferences`. Khi ứng dụng mở lên, [auth_viewmodel.dart](file:///c:/Users/ADMIN/StudioProjects/prm/lib/viewmodels/auth_viewmodel.dart) tự động đọc bộ nhớ đệm và khôi phục phiên hoạt động mà không bắt người dùng đăng nhập lại.
    *   Đăng xuất: Xóa toàn bộ dữ liệu phiên đăng nhập đã lưu trong `SharedPreferences`.

### 3.2. Cửa hàng & Danh sách sản phẩm (Shop & Product Catalog)
*   **Màn hình:** `views/products/product_list_screen.dart`.
*   **Logic xử lý:** [product_viewmodel.dart](file:///c:/Users/ADMIN/StudioProjects/prm/lib/viewmodels/product_viewmodel.dart).
*   **Chức năng:**
    *   Hiển thị danh sách sản phẩm thời thượng cao cấp với thông tin tên, ảnh đại diện, giá tiền và điểm đánh giá sao trung bình.
    *   **Tìm kiếm:** Tìm kiếm tức thời theo tên hoặc mô tả sản phẩm (không phân biệt hoa thường).
    *   **Lọc sản phẩm:** Lọc sản phẩm theo danh mục tương ứng (Điện thoại, Laptop, Âm thanh, Thiết bị đeo, Phụ kiện, Màn hình, Nhà thông minh).
    *   **Sắp xếp:** Sắp xếp sản phẩm theo: Đánh giá cao nhất (Popularity), Giá tăng dần (PriceLowToHigh), Giá giảm dần (PriceHighToLow).

### 3.3. Chi tiết sản phẩm & Đánh giá (Product Detail & Reviews)
*   **Màn hình:** `views/products/product_detail_screen.dart`.
*   **Chức năng:**
    *   Hiển thị thông tin mô tả chi tiết của sản phẩm.
    *   Xem danh sách các đánh giá của khách hàng khác (bao gồm tên người đánh giá, số sao, nội dung nhận xét và ngày đánh giá).
    *   Điều chỉnh số lượng và thêm nhanh sản phẩm vào giỏ hàng trực tiếp từ màn hình chi tiết.

### 3.4. Giỏ hàng & Mã giảm giá (Shopping Cart & Coupon Management)
*   **Màn hình:** `views/cart/cart_screen.dart`.
*   **Logic xử lý:** [cart_viewmodel.dart](file:///c:/Users/ADMIN/StudioProjects/prm/lib/viewmodels/cart_viewmodel.dart).
*   **Chức năng:**
    *   Thêm/Bớt số lượng sản phẩm trong giỏ hàng, xóa sản phẩm khỏi giỏ hàng.
    *   Tự động tính toán các chi phí chi tiết:
        *   `Subtotal` (Tạm tính) = Tổng giá trị các mặt hàng.
        *   `Discount` (Giảm giá) = Tạm tính * Phần trăm giảm giá của mã khuyến mãi.
        *   `VAT Tax` (Thuế VAT) = 10% tính trên tổng tiền sau khi đã giảm giá.
        *   `Shipping Fee` (Phí vận chuyển) = Miễn phí (0đ).
        *   `Total` (Tổng thanh toán) = Tạm tính - Giảm giá + Thuế VAT.
    *   Áp dụng mã giảm giá (Promo Codes):
        *   Mã `WELCOME10`: Giảm 10% tổng đơn hàng.
        *   Mã `SUPERDEAL20`: Giảm 20% tổng đơn hàng.

### 3.5. Quy trình thanh toán trực tuyến qua cổng PayOS (PayOS Checkout Process)
Đây là tính năng kỹ thuật nâng cao vượt trội, được triển khai hoàn chỉnh tại [checkout_screen.dart](file:///c:/Users/ADMIN/StudioProjects/prm/lib/views/checkout/checkout_screen.dart) và [payos_service.dart](file:///c:/Users/ADMIN/StudioProjects/prm/lib/services/payos_service.dart).

*   **Tạo yêu cầu thanh toán:**
    *   Tạo ra một `orderCode` ngẫu nhiên duy nhất (sử dụng thời gian epoch tính bằng giây).
    *   Tạo chữ ký bảo mật `signature` (HMAC-SHA256) từ payload được sắp xếp theo bảng chữ cái chứa các tham số: `amount`, `cancelUrl`, `description`, `orderCode`, `returnUrl`.
    *   Gửi API Request lên merchant gateway của PayOS (`/v2/payment-requests`) kèm headers chứa `x-client-id` và `x-api-key`.
*   **Hiển thị mã QR VietQR trong ứng dụng (In-App QR Dialog):**
    *   Hiển thị mã QR ngân hàng chuẩn VietQR động dựa trên chuỗi dữ liệu mã hóa từ PayOS bằng API QRServer.
    *   Tự động dịch mã BIN ngân hàng thành tên ngân hàng hiển thị trực quan (như Vietcombank, MBBank, VietinBank...).
    *   Cung cấp tính năng sao chép nhanh Số tài khoản ngân hàng và Nội dung chuyển khoản.
*   **Thăm dò trạng thái thanh toán tự động (Polling):**
    *   Sử dụng một `Timer.periodic` chạy nền mỗi **3 giây** để liên tục thăm dò (gọi API `/v2/payment-requests/{orderCode}`) để kiểm tra xem khách hàng đã chuyển tiền thành công chưa.
    *   Khi trạng thái trả về là `PAID`, dialog sẽ tự động đóng lại, tiền hành hoàn tất lưu đơn hàng vào DB cục bộ, xóa giỏ hàng và bắn thông báo chúc mừng thành công.
*   **Thanh toán thay thế:** Cho phép khách hàng click mở liên kết thanh toán bên ngoài trình duyệt web (`checkoutUrl`) thông qua `url_launcher`.

### 3.6. Chatbot hỗ trợ tự động (Auto-reply Support Chatbot)
*   **Màn hình:** `views/chat/chat_screen.dart`.
*   **Logic xử lý:** [chat_viewmodel.dart](file:///c:/Users/ADMIN/StudioProjects/prm/lib/viewmodels/chat_viewmodel.dart).
*   **Chức năng:**
    *   Cho phép người dùng gửi tin nhắn và nhận phản hồi trực quan ngay lập tức từ trợ lý ảo Luxura.
    *   Hệ thống mô phỏng hiệu ứng gõ chữ (typing indicator) trong vòng 1 giây để tăng trải nghiệm thực tế.
    *   **Công cụ phân tích từ khóa thông minh (Keyword-based Router) để phản hồi tự động:**
        *   *Vận chuyển:* Trả lời về chính sách ship hàng, chi phí và thời gian giao nhận.
        *   *Đổi trả:* Hướng dẫn đổi trả hàng nguyên vẹn trong 30 ngày.
        *   *Giờ mở cửa:* Cung cấp thông tin giờ làm việc showroom (9:00 - 21:00) và điều hướng tới tab chi nhánh.
        *   *Bảo hành:* Cung cấp thời hạn bảo hành 12 tháng điện tử, 6 tháng phụ kiện.
        *   *Khuyến mãi:* Nhắc người dùng hai mã giảm giá có sẵn `WELCOME10` và `SUPERDEAL20`.
    *   Lưu trữ lịch sử hội thoại đầy đủ vào cơ sở dữ liệu.
    *   Hỗ trợ chức năng Xóa lịch sử trò chuyện.

### 3.7. Bản đồ vị trí chi nhánh showroom (Store Location Map)
*   **Màn hình:** `views/map/map_screen.dart`.
*   **Logic xử lý:** [map_viewmodel.dart](file:///c:/Users/ADMIN/StudioProjects/prm/lib/viewmodels/map_viewmodel.dart).
*   **Chức năng:**
    *   Tích hợp bản đồ OpenStreetMap bằng `flutter_map` mượt mà, hiển thị ghim (Markers) của các showroom Luxura tại Đà Nẵng.
    *   Danh sách 4 chi nhánh chính ở Đà Nẵng:
        1.  *Showroom Luxura FPT Đà Nẵng* (Tòa nhà FPT Complex, Ngũ Hành Sơn).
        2.  *Showroom Luxura Bạch Đằng* (150 Bạch Đằng, Hải Châu).
        3.  *Cửa hàng Luxura Võ Nguyên Giáp* (258 Võ Nguyên Giáp, Sơn Trà).
        4.  *Cửa hàng Luxura Nguyễn Văn Linh* (320 Nguyễn Văn Linh, Thanh Khê).
    *   Khi người dùng click chọn một chi nhánh từ danh sách hoặc click vào Marker ghim trên bản đồ, camera bản đồ sẽ tự động di chuyển mượt mà tới tọa độ (Latitude, Longitude) của chi nhánh đó, đồng thời hiển thị thẻ chi tiết chứa thông tin liên hệ (Địa chỉ cụ thể, số điện thoại hotline, giờ hoạt động).

### 3.8. Hệ thống thông báo (Notification Center)
*   **Màn hình:** `views/notifications/notifications_screen.dart`.
*   **Logic xử lý:** [notification_viewmodel.dart](file:///c:/Users/ADMIN/StudioProjects/prm/lib/viewmodels/notification_viewmodel.dart).
*   **Chức năng:**
    *   Hiển thị danh sách các thông báo cá nhân hóa (được sắp xếp theo thời gian mới nhất lên đầu).
    *   Có huy hiệu số lượng thông báo chưa đọc (Badge) trên thanh Bottom Navigation Bar.
    *   Hỗ trợ tính năng: Đánh dấu một thông báo là đã đọc, Đánh dấu tất cả là đã đọc, và Xóa sạch hộp thư thông báo.
    *   Khi người dùng mới đăng ký tài khoản, hệ thống tự động gieo hạt (seed) 2 thông báo tặng mã giảm giá. Khi người dùng đặt hàng thành công qua PayOS, một thông báo tự động xác nhận đơn hàng kèm tổng tiền sẽ được gửi tới người dùng.

### 3.9. Cài đặt & Thông tin cá nhân (Profile & Settings)
*   **Màn hình:** Tích hợp trong `views/dashboard/dashboard_screen.dart` (tab Cài đặt).
*   **Chức năng:**
    *   Hiển thị Avatar đại diện và thông tin Họ tên, Email của tài khoản người dùng đang đăng nhập.
    *   Cung cấp các lựa chọn quản lý tài khoản giả lập (Chỉnh sửa hồ sơ, Thiết lập bảo mật).
    *   Hiển thị cài đặt ngôn ngữ mặc định (Tiếng Việt) và công tắc gạt bật/tắt Chế độ tối (Dark Mode).
    *   Nút Đăng xuất tài khoản an toàn.

---

## 4. Giao Diện & Thiết Kế Mỹ Thuật (UI Theme & Aesthetics)

Ứng dụng được thiết kế theo trường phái **Dark Mode cao cấp (Ultra-premium Dark Theme)** với độ hoàn thiện thẩm mỹ cao:
*   **Bảng màu thương hiệu (Brand Palette):**
    *   `darkBg` (`#0F0C20`): Màu tím than cực tối, tạo chiều sâu nghệ thuật và tiết kiệm pin cho màn hình OLED.
    *   `darkSurface` (`#1B1736`): Màu tím đậm hơn, dùng cho các thẻ Card, Form trường dữ liệu và Bottom Bar để tạo sự phân cấp giao diện (Visual Hierarchy).
    *   `primaryNeon` (`#7F56D9`): Màu tím neon rực rỡ đại diện cho sự sang trọng, hiện đại.
    *   `secondaryTeal` (`#14B8A6`): Màu xanh ngọc lục bảo tươi mát dùng cho các thông tin thành công, tiền tệ, các chỉ báo tích cực.
    *   `accentRose` (`#F43F5E`): Màu hồng đỏ dùng làm điểm nhấn cho các nút hủy giao dịch hoặc thông tin lỗi.
*   **Font chữ:** Sử dụng font chữ không chân **Inter** thanh lịch, hiện đại và cực kỳ dễ đọc trên màn hình di động.
*   **Hiệu ứng:** Sử dụng viền neon mờ (boxShadow), các đường phân tách mảnh và hiệu ứng chuyển đổi mượt mà giữa các tab.

---

## 5. Cơ Chế Kiểm Thử (Testing Setup)

Ứng dụng đáp ứng yêu cầu kiểm thử phần mềm nghiêm ngặt của môn học bằng việc cài đặt sẵn 2 bộ kiểm thử tự động:

### 5.1. Unit Test (Kiểm thử đơn vị - `test/cart_unit_test.dart`)
*   **Mục tiêu kiểm thử:** Xác thực logic nghiệp vụ tính toán tiền nong của `CartViewModel`.
*   **Các kịch bản kiểm thử:**
    *   Khởi tạo giỏ hàng trống, tổng tiền bằng 0.
    *   Thêm sản phẩm thành công cập nhật số lượng và tính toán chính xác giá tạm tính `subtotal`.
    *   Áp dụng mã giảm giá chính xác (mã không lệ thì không giảm giá, mã `WELCOME10` giảm đúng 10% số tiền).
    *   Xóa sạch giỏ hàng hoạt động chính xác đưa các chỉ số về 0.

### 5.2. Widget Test (Kiểm thử giao diện - `test/login_widget_test.dart`)
*   **Mục tiêu kiểm thử:** Xác thực hành vi hiển thị và validate dữ liệu đầu vào của màn hình Đăng nhập (`LoginScreen`).
*   **Các kịch bản kiểm thử:**
    *   Kiểm tra sự xuất hiện đầy đủ của các widget cốt lõi: trường nhập Email (có Key `emailField`), trường nhập Password (có Key `passwordField`), nút Đăng nhập (có Key `loginButton`) và logo tên ứng dụng `L U X U R A`.
    *   Kiểm tra tính năng validate dữ liệu bỏ trống: Khi bấm Đăng nhập mà không điền thông tin, hệ thống phải hiển thị đúng các lỗi cảnh báo `Email is required` và `Password is required`.
    *   Kiểm tra tính năng validate sai định dạng Email: Khi nhập email thiếu ký tự `@` (ví dụ: `bademailinput`), giao diện phải đưa ra cảnh báo `Please enter a valid email`.
