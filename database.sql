-- ============================================================================
-- HỆ THỐNG ĐÁNH GIÁ & TÌM KIẾM TRỌ CHO SINH VIÊN (STUDENT HOUSING FINDER)
-- Đề tài 20 - Đồ án nhóm PHP & MySQL
-- Chuẩn hóa: utf8mb4_unicode_ci | Engine: InnoDB
-- ============================================================================

CREATE DATABASE IF NOT EXISTS `student_housing_finder`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE `student_housing_finder`;

-- ----------------------------------------------------------------------------
-- 1. Bảng người dùng (Sinh viên, Chủ trọ, Quản trị viên)
-- ----------------------------------------------------------------------------
CREATE TABLE `users` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `full_name` VARCHAR(100) NOT NULL,
  `email` VARCHAR(120) NOT NULL,
  `password_hash` VARCHAR(255) NOT NULL,
  `phone` VARCHAR(15) DEFAULT NULL COMMENT 'Bắt buộc nhập khi đăng ký Chủ trọ',
  `role` ENUM('student', 'landlord', 'admin') NOT NULL DEFAULT 'student',
  `avatar` VARCHAR(255) DEFAULT NULL,
  `is_verified_landlord` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1: Chủ trọ đã xác minh uy tín',
  `status` ENUM('active', 'locked') NOT NULL DEFAULT 'active',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_users_email` (`email`),
  KEY `idx_users_role_status` (`role`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 2. Bảng danh mục trường đại học / cao đẳng (mốc tọa độ tính bán kính)
-- ----------------------------------------------------------------------------
CREATE TABLE `universities` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` VARCHAR(150) NOT NULL,
  `short_name` VARCHAR(30) DEFAULT NULL,
  `address` VARCHAR(255) NOT NULL,
  `district` VARCHAR(80) NOT NULL,
  `city` VARCHAR(80) NOT NULL,
  `latitude` DECIMAL(10,8) NOT NULL,
  `longitude` DECIMAL(11,8) NOT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_universities_city_district` (`city`, `district`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 3. Bảng hồ sơ xác minh danh tính chủ trọ
-- ----------------------------------------------------------------------------
CREATE TABLE `landlord_verifications` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `landlord_id` INT UNSIGNED NOT NULL,
  `id_card_number` VARCHAR(20) NOT NULL,
  `id_card_front` VARCHAR(255) NOT NULL,
  `id_card_back` VARCHAR(255) NOT NULL,
  `ownership_doc` VARCHAR(255) DEFAULT NULL COMMENT 'Giấy tờ nhà / hợp đồng cho thuê',
  `status` ENUM('pending', 'approved', 'rejected') NOT NULL DEFAULT 'pending',
  `admin_note` TEXT DEFAULT NULL,
  `reviewed_by` INT UNSIGNED DEFAULT NULL,
  `reviewed_at` DATETIME DEFAULT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_verif_landlord` (`landlord_id`),
  KEY `idx_verif_status` (`status`),
  CONSTRAINT `fk_verif_landlord` FOREIGN KEY (`landlord_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_verif_reviewer` FOREIGN KEY (`reviewed_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 4. Bảng tin đăng phòng trọ / khu nhà trọ
-- ----------------------------------------------------------------------------
CREATE TABLE `listings` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `landlord_id` INT UNSIGNED NOT NULL,
  `title` VARCHAR(200) NOT NULL,
  `description` TEXT NOT NULL,
  `room_type` ENUM('phong_tro', 'chung_cu_mini', 'o_ghep', 'nha_nguyen_can') NOT NULL DEFAULT 'phong_tro',
  `price` DECIMAL(12,0) NOT NULL COMMENT 'Giá thuê VNĐ/tháng',
  `deposit` DECIMAL(12,0) NOT NULL DEFAULT 0,
  `area` DECIMAL(6,2) NOT NULL COMMENT 'Diện tích (m2)',
  `max_occupants` TINYINT UNSIGNED NOT NULL DEFAULT 2,
  `electricity_price` DECIMAL(10,0) NOT NULL DEFAULT 3500,
  `water_price` DECIMAL(10,0) NOT NULL DEFAULT 20000,
  `address` VARCHAR(255) NOT NULL,
  `ward` VARCHAR(80) DEFAULT NULL,
  `district` VARCHAR(80) NOT NULL,
  `city` VARCHAR(80) NOT NULL,
  `latitude` DECIMAL(10,8) NOT NULL,
  `longitude` DECIMAL(11,8) NOT NULL,
  `availability_status` ENUM('available', 'rented', 'hidden') NOT NULL DEFAULT 'available',
  `approval_status` ENUM('pending', 'approved', 'rejected') NOT NULL DEFAULT 'pending',
  `view_count` INT UNSIGNED NOT NULL DEFAULT 0,
  `avg_rating` DECIMAL(3,2) NOT NULL DEFAULT 0.00,
  `review_count` INT UNSIGNED NOT NULL DEFAULT 0,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_listings_landlord` (`landlord_id`),
  KEY `idx_listings_geo` (`latitude`, `longitude`),
  KEY `idx_listings_filter` (`approval_status`, `availability_status`, `price`),
  CONSTRAINT `fk_listings_landlord` FOREIGN KEY (`landlord_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 5. Bảng hình ảnh phòng trọ (1-N với listings)
-- ----------------------------------------------------------------------------
CREATE TABLE `listing_images` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `listing_id` INT UNSIGNED NOT NULL,
  `image_url` VARCHAR(255) NOT NULL,
  `is_primary` TINYINT(1) NOT NULL DEFAULT 0,
  `sort_order` TINYINT UNSIGNED NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  KEY `idx_images_listing` (`listing_id`),
  CONSTRAINT `fk_images_listing` FOREIGN KEY (`listing_id`) REFERENCES `listings` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 6. Bảng danh mục tiện ích (Ban công, Giờ tự do, Máy lạnh, Wifi...)
-- ----------------------------------------------------------------------------
CREATE TABLE `amenities` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` VARCHAR(80) NOT NULL,
  `icon` VARCHAR(60) DEFAULT NULL,
  `category` ENUM('noi_that', 'tien_ich', 'quy_dinh') NOT NULL DEFAULT 'tien_ich',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_amenities_name` (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 7. Bảng trung gian phòng trọ - tiện ích (N-N)
-- ----------------------------------------------------------------------------
CREATE TABLE `listing_amenities` (
  `listing_id` INT UNSIGNED NOT NULL,
  `amenity_id` INT UNSIGNED NOT NULL,
  PRIMARY KEY (`listing_id`, `amenity_id`),
  KEY `idx_la_amenity` (`amenity_id`),
  CONSTRAINT `fk_la_listing` FOREIGN KEY (`listing_id`) REFERENCES `listings` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_la_amenity` FOREIGN KEY (`amenity_id`) REFERENCES `amenities` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 8. Bảng đánh giá thực tế từ sinh viên đã/đang ở
-- ----------------------------------------------------------------------------
CREATE TABLE `reviews` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `listing_id` INT UNSIGNED NOT NULL,
  `student_id` INT UNSIGNED NOT NULL,
  `rating_overall` TINYINT UNSIGNED NOT NULL CHECK (`rating_overall` BETWEEN 1 AND 5),
  `rating_location` TINYINT UNSIGNED NOT NULL CHECK (`rating_location` BETWEEN 1 AND 5),
  `rating_cleanliness` TINYINT UNSIGNED NOT NULL CHECK (`rating_cleanliness` BETWEEN 1 AND 5),
  `rating_landlord` TINYINT UNSIGNED NOT NULL CHECK (`rating_landlord` BETWEEN 1 AND 5),
  `comment` TEXT NOT NULL,
  `lived_duration` VARCHAR(50) DEFAULT NULL COMMENT 'Thời gian đã ở thực tế',
  `proof_image` VARCHAR(255) DEFAULT NULL COMMENT 'Ảnh thực tế phòng / minh chứng đã ở (tùy chọn)',
  `landlord_reply` TEXT DEFAULT NULL,
  `replied_at` DATETIME DEFAULT NULL,
  `status` ENUM('visible', 'hidden') NOT NULL DEFAULT 'visible',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_reviews_student_listing` (`listing_id`, `student_id`),
  KEY `idx_reviews_student` (`student_id`),
  CONSTRAINT `fk_reviews_listing` FOREIGN KEY (`listing_id`) REFERENCES `listings` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_reviews_student` FOREIGN KEY (`student_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 9. Bảng danh sách phòng trọ yêu thích / so sánh của sinh viên
-- ----------------------------------------------------------------------------
CREATE TABLE `favorites` (
  `student_id` INT UNSIGNED NOT NULL,
  `listing_id` INT UNSIGNED NOT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`student_id`, `listing_id`),
  KEY `idx_fav_listing` (`listing_id`),
  CONSTRAINT `fk_fav_student` FOREIGN KEY (`student_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_fav_listing` FOREIGN KEY (`listing_id`) REFERENCES `listings` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 10. Bảng hồ sơ tìm người ở ghép (Roommate Matching)
-- ----------------------------------------------------------------------------
CREATE TABLE `roommate_profiles` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `student_id` INT UNSIGNED NOT NULL,
  `target_university_id` INT UNSIGNED DEFAULT NULL,
  `gender` ENUM('male', 'female', 'other') NOT NULL,
  `preferred_gender` ENUM('any', 'male', 'female') NOT NULL DEFAULT 'any',
  `budget_min` DECIMAL(12,0) NOT NULL,
  `budget_max` DECIMAL(12,0) NOT NULL,
  `sleep_schedule` ENUM('early', 'flexible', 'night_owl') NOT NULL DEFAULT 'flexible',
  `cleanliness_level` TINYINT UNSIGNED NOT NULL DEFAULT 3 CHECK (`cleanliness_level` BETWEEN 1 AND 5),
  `smoking` TINYINT(1) NOT NULL DEFAULT 0,
  `pets` TINYINT(1) NOT NULL DEFAULT 0,
  `guest_policy` ENUM('no_guests', 'occasional', 'frequent') NOT NULL DEFAULT 'occasional',
  `study_habit` ENUM('quiet', 'music_ok', 'group_study') NOT NULL DEFAULT 'quiet',
  `move_in_date` DATE DEFAULT NULL,
  `contact_info` VARCHAR(100) NOT NULL COMMENT 'SĐT hoặc Zalo — chỉ hiển thị khi roommate_requests.status = accepted',
  `bio` TEXT DEFAULT NULL,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_rm_student` (`student_id`),
  KEY `idx_rm_search` (`is_active`, `target_university_id`, `budget_min`, `budget_max`),
  CONSTRAINT `fk_rm_student` FOREIGN KEY (`student_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_rm_university` FOREIGN KEY (`target_university_id`) REFERENCES `universities` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 11. Bảng yêu cầu kết nối ở ghép giữa các sinh viên
-- ----------------------------------------------------------------------------
CREATE TABLE `roommate_requests` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `sender_id` INT UNSIGNED NOT NULL,
  `receiver_id` INT UNSIGNED NOT NULL,
  `compatibility_score` TINYINT UNSIGNED NOT NULL DEFAULT 0,
  `message` TEXT DEFAULT NULL,
  `status` ENUM('pending', 'accepted', 'rejected', 'cancelled') NOT NULL DEFAULT 'pending',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_req_sender` (`sender_id`),
  KEY `idx_req_receiver` (`receiver_id`, `status`),
  CONSTRAINT `fk_req_sender` FOREIGN KEY (`sender_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_req_receiver` FOREIGN KEY (`receiver_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 12. Bảng báo cáo vi phạm (Tin ảo / Review không đúng sự thật)
-- ----------------------------------------------------------------------------
CREATE TABLE `reports` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `reporter_id` INT UNSIGNED NOT NULL,
  `target_type` ENUM('listing', 'review') NOT NULL,
  `target_id` INT UNSIGNED NOT NULL,
  `reason` VARCHAR(150) NOT NULL,
  `details` TEXT DEFAULT NULL,
  `status` ENUM('open', 'resolved', 'dismissed') NOT NULL DEFAULT 'open',
  `handled_by` INT UNSIGNED DEFAULT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `resolved_at` DATETIME DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_reports_status` (`status`, `target_type`),
  CONSTRAINT `fk_reports_reporter` FOREIGN KEY (`reporter_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_reports_handler` FOREIGN KEY (`handled_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- DỮ LIỆU MẪU KHỞI TẠO (SEED DATA) — MẬT KHẨU CHUNG TÀI KHOẢN TEST: 123456
-- ============================================================================

INSERT INTO `amenities` (`name`, `icon`, `category`) VALUES
('Máy lạnh', 'bi-snow', 'noi_that'),
('Có ban công', 'bi-sun', 'tien_ich'),
('Giờ giấc tự do', 'bi-clock', 'quy_dinh'),
('Không chung chủ', 'bi-key', 'quy_dinh'),
('Wifi tốc độ cao', 'bi-wifi', 'tien_ich'),
('Chỗ để xe miễn phí', 'bi-bicycle', 'tien_ich'),
('Máy giặt chung', 'bi-droplet', 'tien_ich'),
('Gác lửng', 'bi-layers', 'noi_that'),
('Tủ lạnh', 'bi-box', 'noi_that'),
('Camera an ninh', 'bi-camera-video', 'tien_ich');

INSERT INTO `universities` (`name`, `short_name`, `address`, `district`, `city`, `latitude`, `longitude`) VALUES
('Trường Cao đẳng Công nghệ Thủ Đức', 'TDC', '53 Võ Văn Ngân, P. Linh Chiểu', 'TP. Thủ Đức', 'TP.HCM', 10.85143200, 106.75806400),
('Trường Đại học Sư phạm Kỹ thuật TP.HCM', 'HCMUTE', '01 Võ Văn Ngân, P. Linh Chiểu', 'TP. Thủ Đức', 'TP.HCM', 10.85100000, 106.77190000),
('Trường Đại học Ngân hàng TP.HCM (Cơ sở Thủ Đức)', 'HUB', '56 Hoàng Diệu 2, P. Linh Chiểu', 'TP. Thủ Đức', 'TP.HCM', 10.85760000, 106.76160000),
('Trường Cao đẳng Xây dựng TP.HCM (Phân hiệu ĐH Xây dựng)', 'HCC', '190 Võ Văn Ngân, P. Bình Thọ', 'TP. Thủ Đức', 'TP.HCM', 10.85074000, 106.76415000),
('Đại học Công nghệ Thông tin ĐHQG-HCM', 'UIT', 'Khu phố 6, P. Linh Trung', 'TP. Thủ Đức', 'TP.HCM', 10.87000890, 106.80305410),
('Đại học Bách khoa TP.HCM', 'HCMUT', '268 Lý Thường Kiệt, P.14', 'Quận 10', 'TP.HCM', 10.77210950, 106.65789100);

-- 12 tài khoản quen thuộc của nhóm (Mật khẩu chung cho toàn bộ tài khoản test: 123456)
-- Hash bcrypt chuẩn PHP password_hash('123456', PASSWORD_BCRYPT):
-- $2y$10$Kv4t3E6rLogiNsrzpaQ1WOllX5YZgFreSlNYk3m7tgnF6JFbWYwUa
INSERT INTO `users` (`id`, `full_name`, `email`, `password_hash`, `phone`, `role`, `is_verified_landlord`, `status`) VALUES
(1,  'Quản Trị Viên',         'admin@studenthousing.vn',    '$2y$10$Kv4t3E6rLogiNsrzpaQ1WOllX5YZgFreSlNYk3m7tgnF6JFbWYwUa', '0901000001', 'admin',    0, 'active'),
(2,  'Nessie',                'hoainhannguyenle@gmail.com', '$2y$10$Kv4t3E6rLogiNsrzpaQ1WOllX5YZgFreSlNYk3m7tgnF6JFbWYwUa', '0902000002', 'student',  0, 'active'),
(3,  'Nhân',                  'nhan@gmail.com',             '$2y$10$Kv4t3E6rLogiNsrzpaQ1WOllX5YZgFreSlNYk3m7tgnF6JFbWYwUa', '0903000003', 'student',  0, 'active'),
(4,  'Quản Trị Viên',         'admin@gmail.com',            '$2y$10$Kv4t3E6rLogiNsrzpaQ1WOllX5YZgFreSlNYk3m7tgnF6JFbWYwUa', '0904000004', 'admin',    0, 'active'),
(5,  'Trần Văn Lâm',          'vanlam@gmail.com',           '$2y$10$Kv4t3E6rLogiNsrzpaQ1WOllX5YZgFreSlNYk3m7tgnF6JFbWYwUa', '0905111222', 'landlord', 1, 'active'),
(6,  'Chủ Trọ Test',          'chuotrotest@gmail.com',      '$2y$10$Kv4t3E6rLogiNsrzpaQ1WOllX5YZgFreSlNYk3m7tgnF6JFbWYwUa', '0906333444', 'landlord', 0, 'active'),
(7,  'Tra Ngo',               'tt@gmail.com',               '$2y$10$Kv4t3E6rLogiNsrzpaQ1WOllX5YZgFreSlNYk3m7tgnF6JFbWYwUa', '0907555666', 'student',  0, 'active'),
(8,  'Trần Văn Toàn',         'toan@gmail.com',             '$2y$10$Kv4t3E6rLogiNsrzpaQ1WOllX5YZgFreSlNYk3m7tgnF6JFbWYwUa', '0908777888', 'landlord', 1, 'active'),
(9,  'Trần Văn Hải',          'haitran@gmail.com',          '$2y$10$Kv4t3E6rLogiNsrzpaQ1WOllX5YZgFreSlNYk3m7tgnF6JFbWYwUa', '0909111333', 'student',  0, 'active'),
(10, 'Lê Hoàng',              'lehoang@gmail.com',          '$2y$10$Kv4t3E6rLogiNsrzpaQ1WOllX5YZgFreSlNYk3m7tgnF6JFbWYwUa', '0910222444', 'student',  0, 'active'),
(11, 'Thái Toàn',             't@mail.com',                 '$2y$10$Kv4t3E6rLogiNsrzpaQ1WOllX5YZgFreSlNYk3m7tgnF6JFbWYwUa', '0911333555', 'student',  0, 'active'),
(12, 'Đăng Khoa Đinh Nguyễn', '24211TT2434@tdc.edu.vn',     '$2y$10$Kv4t3E6rLogiNsrzpaQ1WOllX5YZgFreSlNYk3m7tgnF6JFbWYwUa', '0912444666', 'student',  0, 'active');

INSERT INTO `landlord_verifications` (`landlord_id`, `id_card_number`, `id_card_front`, `id_card_back`, `ownership_doc`, `status`, `admin_note`, `reviewed_by`, `reviewed_at`) VALUES
(5, '079090001234', 'uploads/kyc/sample_front_5.jpg', 'uploads/kyc/sample_back_5.jpg', 'uploads/kyc/sample_doc_5.jpg', 'approved', 'Đã đối chiếu CCCD và giấy tờ nhà hợp lệ', 1, NOW()),
(8, '079091009999', 'uploads/kyc/sample_front_8.jpg', 'uploads/kyc/sample_back_8.jpg', 'uploads/kyc/sample_doc_8.jpg', 'approved', 'Chủ trọ uy tín khu vực Hoàng Diệu 2', 4, NOW()),
(6, '079092005678', 'uploads/kyc/sample_front_6.jpg', 'uploads/kyc/sample_back_6.jpg', NULL, 'pending', NULL, NULL, NULL);

-- Phòng trọ mẫu quanh khu vực TDC, HCMUTE, HUB & Vincom Thủ Đức
INSERT INTO `listings` (`id`, `landlord_id`, `title`, `description`, `room_type`, `price`, `deposit`, `area`, `max_occupants`, `electricity_price`, `water_price`, `address`, `ward`, `district`, `city`, `latitude`, `longitude`, `availability_status`, `approval_status`, `avg_rating`, `review_count`) VALUES
(1, 5, 'Phòng trọ mới có ban công & máy lạnh cách TDC 400m', 'Phòng thoáng mát, có ban công phơi đồ riêng, khóa vân tay giờ tự do, đi bộ ra CĐ Công nghệ Thủ Đức chỉ 5 phút.', 'phong_tro', 2800000, 2800000, 22.00, 2, 3500, 20000, 'Hẻm 79 Võ Văn Ngân', 'P. Linh Chiểu', 'TP. Thủ Đức', 'TP.HCM', 10.85210000, 106.75950000, 'available', 'approved', 5.00, 1),
(2, 8, 'Chung cư mini full nội thất đường Hoàng Diệu 2 gần ĐH Ngân hàng', 'Trang bị sẵn máy lạnh, tủ lạnh, gác lửng gỗ, camera an ninh 24/7, gần HUB và trạm xe buýt.', 'chung_cu_mini', 3600000, 3600000, 26.50, 3, 3800, 25000, '102 Hoàng Diệu 2', 'P. Linh Chiểu', 'TP. Thủ Đức', 'TP.HCM', 10.85620000, 106.76280000, 'available', 'approved', 0.00, 0),
(3, 6, 'Phòng trọ giá rẻ sinh viên gần Vincom Thủ Đức & CĐ Xây dựng', 'Phòng sạch sẽ, không chung chủ, chỗ để xe miễn phí, phù hợp 1–2 sinh viên tiết kiệm chi phí.', 'phong_tro', 2100000, 2000000, 18.00, 2, 3500, 18000, '24 Đặng Văn Bi (gần Vincom Thủ Đức)', 'P. Bình Thọ', 'TP. Thủ Đức', 'TP.HCM', 10.84980000, 106.76520000, 'available', 'approved', 0.00, 0),
(4, 5, 'Phòng gác lửng rộng gần ngã tư Thủ Đức & ĐH SPKT', 'Gần ĐH Sư phạm Kỹ thuật và tuyến Metro số 1, thích hợp nhóm sinh viên 3 người.', 'phong_tro', 3200000, 3200000, 25.00, 3, 3500, 20000, '18 Lê Văn Chí', 'P. Linh Trung', 'TP. Thủ Đức', 'TP.HCM', 10.85280000, 106.77310000, 'available', 'pending', 0.00, 0);

INSERT INTO `listing_images` (`listing_id`, `image_url`, `is_primary`, `sort_order`) VALUES
(1, 'uploads/listings/sample_1.jpg', 1, 1),
(2, 'uploads/listings/sample_2.jpg', 1, 1),
(3, 'uploads/listings/sample_3.jpg', 1, 1),
(4, 'uploads/listings/sample_4.jpg', 1, 1);

INSERT INTO `listing_amenities` (`listing_id`, `amenity_id`) VALUES
(1, 1), (1, 2), (1, 3), (1, 4), (1, 5), (1, 10),
(2, 1), (2, 3), (2, 5), (2, 8), (2, 9), (2, 10),
(3, 3), (3, 4), (3, 5), (3, 6),
(4, 1), (4, 3), (4, 5), (4, 8);

INSERT INTO `reviews` (`listing_id`, `student_id`, `rating_overall`, `rating_location`, `rating_cleanliness`, `rating_landlord`, `comment`, `lived_duration`, `proof_image`, `status`) VALUES
(1, 12, 5, 5, 5, 5, 'Phòng rất mát, đi bộ sang trường TDC cực gần, chủ trọ hỗ trợ sửa bóng đèn nhanh.', '8 tháng', NULL, 'visible');

INSERT INTO `favorites` (`student_id`, `listing_id`) VALUES
(12, 1),
(2, 2);

INSERT INTO `roommate_profiles` (`student_id`, `target_university_id`, `gender`, `preferred_gender`, `budget_min`, `budget_max`, `sleep_schedule`, `cleanliness_level`, `smoking`, `pets`, `guest_policy`, `study_habit`, `contact_info`, `bio`, `is_active`) VALUES
(3, 1, 'male', 'male', 1200000, 1800000, 'early', 3, 0, 0, 'no_guests', 'quiet', 'Zalo: 0903000003', 'Sinh viên khu vực Thủ Đức, ngủ sớm, thích yên tĩnh để học tập.', 1),
(12, 1, 'male', 'male', 1200000, 1800000, 'early', 4, 0, 0, 'occasional', 'quiet', 'Zalo: 0912444666', 'Sinh viên TDC, không hút thuốc, thích yên tĩnh để học bài buổi tối.', 1),
(7, 2, 'female', 'female', 1500000, 2200000, 'flexible', 5, 0, 0, 'no_guests', 'quiet', 'Zalo: 0907555666', 'Tìm 1 bạn nữ ở ghép phòng gần Võ Văn Ngân, sạch sẽ gọn gàng.', 1),
(2, 3, 'female', 'any', 1400000, 2000000, 'flexible', 4, 0, 0, 'occasional', 'quiet', 'Zalo: 0902000002', 'Tìm bạn ở ghép gần Hoàng Diệu 2 / ĐH Ngân hàng, giờ giấc thoải mái.', 1);

INSERT INTO `roommate_requests` (`sender_id`, `receiver_id`, `compatibility_score`, `message`, `status`) VALUES
(3, 12, 90, 'Chào Khoa, mình cũng học gần Võ Văn Ngân và ngủ sớm, mình ghép phòng chung nhé!', 'pending');

-- ============================================================================
-- TRUY VẤN MẪU TÍNH BÁN KÍNH HAVERSINE AN TOÀN (CHỐNG LỖI DẤU PHẨY ĐỘNG ACOS)
-- Tìm phòng trọ đã duyệt, còn trống trong bán kính 3km quanh TDC (id = 1):
-- ============================================================================
/*
SELECT l.id, l.title, l.price, l.avg_rating, u.is_verified_landlord,
       (6371 * ACOS(LEAST(1.0, GREATEST(-1.0,
           COS(RADIANS(uni.latitude)) * COS(RADIANS(l.latitude)) *
           COS(RADIANS(l.longitude) - RADIANS(uni.longitude)) +
           SIN(RADIANS(uni.latitude)) * SIN(RADIANS(l.latitude))
       )))) AS distance_km
FROM listings l
JOIN users u ON l.landlord_id = u.id
JOIN universities uni ON uni.id = 1
WHERE l.approval_status = 'approved'
  AND l.availability_status = 'available'
HAVING distance_km <= 3.0
ORDER BY distance_km ASC, l.avg_rating DESC;
*/
