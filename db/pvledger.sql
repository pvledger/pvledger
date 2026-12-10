--
-- File generated with Letos v4.0.4 on Mon Nov 23 09:33:43 2026
--
-- Text encoding used: UTF-8
--
PRAGMA foreign_keys = off;
BEGIN TRANSACTION;

-- Table: pvl_account_history_current
CREATE TABLE IF NOT EXISTS "pvl_account_history_current" (id INTEGER PRIMARY KEY AUTOINCREMENT, id_account INTEGER REFERENCES pvl_accounts_current (id) NOT NULL, date INTEGER NOT NULL, amount REAL NOT NULL);

-- Table: pvl_account_history_savings
CREATE TABLE IF NOT EXISTS pvl_account_history_savings (id INTEGER PRIMARY KEY AUTOINCREMENT, id_account INTEGER REFERENCES pvl_accounts_savings (id) NOT NULL, date INTEGER NOT NULL, amount REAL NOT NULL);

-- Table: pvl_accounts_credit
CREATE TABLE IF NOT EXISTS "pvl_accounts_credit" (id INTEGER PRIMARY KEY AUTOINCREMENT, id_bank INTEGER REFERENCES pvl_banks (id) NOT NULL, id_user INTEGER REFERENCES pvl_users (id) NOT NULL, name TEXT NOT NULL, description TEXT, interest REAL, billing_date INTEGER, amount REAL, id_current_account INTEGER REFERENCES pvl_accounts_current (id) NOT NULL, id_currency INTEGER REFERENCES pvl_currencies (id) NOT NULL);

-- Table: pvl_accounts_current
CREATE TABLE IF NOT EXISTS "pvl_accounts_current" (id INTEGER PRIMARY KEY AUTOINCREMENT, id_bank INTEGER REFERENCES pvl_banks (id) NOT NULL, name TEXT NOT NULL, amount REAL, description TEXT, id_user INTEGER REFERENCES pvl_users (id) NOT NULL, id_currency INTEGER REFERENCES pvl_currencies (id) NOT NULL);

-- Table: pvl_accounts_savings
CREATE TABLE IF NOT EXISTS "pvl_accounts_savings" (id INTEGER PRIMARY KEY AUTOINCREMENT, id_bank INTEGER REFERENCES pvl_banks (id) NOT NULL, interest REAL, billing_date INTEGER, name TEXT NOT NULL, description TEXT, id_user INTEGER REFERENCES pvl_users (id) NOT NULL, amount REAL, id_currency INTEGER REFERENCES pvl_currencies (id) NOT NULL);

-- Table: pvl_banks
CREATE TABLE IF NOT EXISTS "pvl_banks" (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, description TEXT, id_countries INTEGER REFERENCES pvl_countries (id) NOT NULL);

-- Table: pvl_countries
CREATE TABLE IF NOT EXISTS "pvl_countries" (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, iso TEXT NOT NULL);
INSERT INTO pvl_countries (id, name, iso) VALUES (1, 'Andorra', 'AD');
INSERT INTO pvl_countries (id, name, iso) VALUES (2, 'الإمارات العربية المتحدة', 'AE');
INSERT INTO pvl_countries (id, name, iso) VALUES (3, 'افغانستان', 'AF');
INSERT INTO pvl_countries (id, name, iso) VALUES (4, 'Antigua and Barbuda', 'AG');
INSERT INTO pvl_countries (id, name, iso) VALUES (5, 'Anguilla', 'AI');
INSERT INTO pvl_countries (id, name, iso) VALUES (6, 'Shqipëri', 'AL');
INSERT INTO pvl_countries (id, name, iso) VALUES (7, 'Հայաստան', 'AM');
INSERT INTO pvl_countries (id, name, iso) VALUES (8, 'Angola', 'AO');
INSERT INTO pvl_countries (id, name, iso) VALUES (9, 'Antarctica', 'AQ');
INSERT INTO pvl_countries (id, name, iso) VALUES (10, 'Argentina', 'AR');
INSERT INTO pvl_countries (id, name, iso) VALUES (11, 'American Samoa', 'AS');
INSERT INTO pvl_countries (id, name, iso) VALUES (12, 'Österreich', 'AT');
INSERT INTO pvl_countries (id, name, iso) VALUES (13, 'Australia', 'AU');
INSERT INTO pvl_countries (id, name, iso) VALUES (14, 'Aruba', 'AW');
INSERT INTO pvl_countries (id, name, iso) VALUES (15, 'Åland', 'AX');
INSERT INTO pvl_countries (id, name, iso) VALUES (16, 'Azərbaycan', 'AZ');
INSERT INTO pvl_countries (id, name, iso) VALUES (17, 'Bosna i Hercegovina', 'BA');
INSERT INTO pvl_countries (id, name, iso) VALUES (18, 'Barbados', 'BB');
INSERT INTO pvl_countries (id, name, iso) VALUES (19, 'বাংলাদেশ', 'BD');
INSERT INTO pvl_countries (id, name, iso) VALUES (20, 'België', 'BE');
INSERT INTO pvl_countries (id, name, iso) VALUES (21, 'Burkina Faso', 'BF');
INSERT INTO pvl_countries (id, name, iso) VALUES (22, 'България', 'BG');
INSERT INTO pvl_countries (id, name, iso) VALUES (23, 'البحرين', 'BH');
INSERT INTO pvl_countries (id, name, iso) VALUES (24, 'Uburundi', 'BI');
INSERT INTO pvl_countries (id, name, iso) VALUES (25, 'Bénin', 'BJ');
INSERT INTO pvl_countries (id, name, iso) VALUES (26, 'Saint-Barthélemy', 'BL');
INSERT INTO pvl_countries (id, name, iso) VALUES (27, 'Bermuda', 'BM');
INSERT INTO pvl_countries (id, name, iso) VALUES (28, 'Brunei', 'BN');
INSERT INTO pvl_countries (id, name, iso) VALUES (29, 'Bolivia', 'BO');
INSERT INTO pvl_countries (id, name, iso) VALUES (30, 'Caribisch Nederland', 'BQ');
INSERT INTO pvl_countries (id, name, iso) VALUES (31, 'Brasil', 'BR');
INSERT INTO pvl_countries (id, name, iso) VALUES (32, 'Bahamas', 'BS');
INSERT INTO pvl_countries (id, name, iso) VALUES (33, 'འབྲུག', 'BT');
INSERT INTO pvl_countries (id, name, iso) VALUES (34, 'Bouvetøya', 'BV');
INSERT INTO pvl_countries (id, name, iso) VALUES (35, 'Botswana', 'BW');
INSERT INTO pvl_countries (id, name, iso) VALUES (36, 'Беларусь', 'BY');
INSERT INTO pvl_countries (id, name, iso) VALUES (37, 'Belize', 'BZ');
INSERT INTO pvl_countries (id, name, iso) VALUES (38, 'Canada', 'CA');
INSERT INTO pvl_countries (id, name, iso) VALUES (39, 'Cocos (Keeling) Islands', 'CC');
INSERT INTO pvl_countries (id, name, iso) VALUES (40, 'Congo-Kinshasa', 'CD');
INSERT INTO pvl_countries (id, name, iso) VALUES (41, 'Ködörösêse tî Bêafrîka', 'CF');
INSERT INTO pvl_countries (id, name, iso) VALUES (42, 'Congo-Brazzaville', 'CG');
INSERT INTO pvl_countries (id, name, iso) VALUES (43, 'Schweiz', 'CH');
INSERT INTO pvl_countries (id, name, iso) VALUES (44, 'Côte d’Ivoire', 'CI');
INSERT INTO pvl_countries (id, name, iso) VALUES (45, 'Cook Islands', 'CK');
INSERT INTO pvl_countries (id, name, iso) VALUES (46, 'Chile', 'CL');
INSERT INTO pvl_countries (id, name, iso) VALUES (47, 'Cameroun', 'CM');
INSERT INTO pvl_countries (id, name, iso) VALUES (48, '中国', 'CN');
INSERT INTO pvl_countries (id, name, iso) VALUES (49, 'Colombia', 'CO');
INSERT INTO pvl_countries (id, name, iso) VALUES (50, 'Costa Rica', 'CR');
INSERT INTO pvl_countries (id, name, iso) VALUES (51, 'Cuba', 'CU');
INSERT INTO pvl_countries (id, name, iso) VALUES (52, 'Cabo Verde', 'CV');
INSERT INTO pvl_countries (id, name, iso) VALUES (53, 'Kòrsou', 'CW');
INSERT INTO pvl_countries (id, name, iso) VALUES (54, 'Christmas Island', 'CX');
INSERT INTO pvl_countries (id, name, iso) VALUES (55, 'Κύπρος', 'CY');
INSERT INTO pvl_countries (id, name, iso) VALUES (56, 'Česko', 'CZ');
INSERT INTO pvl_countries (id, name, iso) VALUES (57, 'Deutschland', 'DE');
INSERT INTO pvl_countries (id, name, iso) VALUES (58, 'Djibouti', 'DJ');
INSERT INTO pvl_countries (id, name, iso) VALUES (59, 'Danmark', 'DK');
INSERT INTO pvl_countries (id, name, iso) VALUES (60, 'Dominica', 'DM');
INSERT INTO pvl_countries (id, name, iso) VALUES (61, 'República Dominicana', 'DO');
INSERT INTO pvl_countries (id, name, iso) VALUES (62, 'الجزائر', 'DZ');
INSERT INTO pvl_countries (id, name, iso) VALUES (63, 'Ecuador', 'EC');
INSERT INTO pvl_countries (id, name, iso) VALUES (64, 'Eesti', 'EE');
INSERT INTO pvl_countries (id, name, iso) VALUES (65, 'مصر', 'EG');
INSERT INTO pvl_countries (id, name, iso) VALUES (66, 'الصحراء الغربية', 'EH');
INSERT INTO pvl_countries (id, name, iso) VALUES (67, 'ኤርትራ', 'ER');
INSERT INTO pvl_countries (id, name, iso) VALUES (68, 'España', 'ES');
INSERT INTO pvl_countries (id, name, iso) VALUES (69, 'ኢትዮጵያ', 'ET');
INSERT INTO pvl_countries (id, name, iso) VALUES (70, 'Suomi', 'FI');
INSERT INTO pvl_countries (id, name, iso) VALUES (71, 'Fiji', 'FJ');
INSERT INTO pvl_countries (id, name, iso) VALUES (72, 'Falkland Islands', 'FK');
INSERT INTO pvl_countries (id, name, iso) VALUES (73, 'Micronesia', 'FM');
INSERT INTO pvl_countries (id, name, iso) VALUES (74, 'Føroyar', 'FO');
INSERT INTO pvl_countries (id, name, iso) VALUES (75, 'France', 'FR');
INSERT INTO pvl_countries (id, name, iso) VALUES (76, 'Gabon', 'GA');
INSERT INTO pvl_countries (id, name, iso) VALUES (77, 'United Kingdom', 'GB');
INSERT INTO pvl_countries (id, name, iso) VALUES (78, 'Grenada', 'GD');
INSERT INTO pvl_countries (id, name, iso) VALUES (79, 'საქართველო', 'GE');
INSERT INTO pvl_countries (id, name, iso) VALUES (80, 'Guyane française', 'GF');
INSERT INTO pvl_countries (id, name, iso) VALUES (81, 'Guernsey', 'GG');
INSERT INTO pvl_countries (id, name, iso) VALUES (82, 'Ghana', 'GH');
INSERT INTO pvl_countries (id, name, iso) VALUES (83, 'Gibraltar', 'GI');
INSERT INTO pvl_countries (id, name, iso) VALUES (84, 'Kalaallit Nunaat', 'GL');
INSERT INTO pvl_countries (id, name, iso) VALUES (85, 'Gambia', 'GM');
INSERT INTO pvl_countries (id, name, iso) VALUES (86, 'Guinée', 'GN');
INSERT INTO pvl_countries (id, name, iso) VALUES (87, 'Guadeloupe', 'GP');
INSERT INTO pvl_countries (id, name, iso) VALUES (88, 'Guinea Ecuatorial', 'GQ');
INSERT INTO pvl_countries (id, name, iso) VALUES (89, 'Ελλάδα', 'GR');
INSERT INTO pvl_countries (id, name, iso) VALUES (90, 'South Georgia & South Sandwich Islands', 'GS');
INSERT INTO pvl_countries (id, name, iso) VALUES (91, 'Guatemala', 'GT');
INSERT INTO pvl_countries (id, name, iso) VALUES (92, 'Guam', 'GU');
INSERT INTO pvl_countries (id, name, iso) VALUES (93, 'Guiné-Bissau', 'GW');
INSERT INTO pvl_countries (id, name, iso) VALUES (94, 'Guyana', 'GY');
INSERT INTO pvl_countries (id, name, iso) VALUES (95, '香港', 'HK');
INSERT INTO pvl_countries (id, name, iso) VALUES (96, 'Heard & McDonald Islands', 'HM');
INSERT INTO pvl_countries (id, name, iso) VALUES (97, 'Honduras', 'HN');
INSERT INTO pvl_countries (id, name, iso) VALUES (98, 'Hrvatska', 'HR');
INSERT INTO pvl_countries (id, name, iso) VALUES (99, 'Haïti', 'HT');
INSERT INTO pvl_countries (id, name, iso) VALUES (100, 'Magyarország', 'HU');
INSERT INTO pvl_countries (id, name, iso) VALUES (101, 'Indonesia', 'ID');
INSERT INTO pvl_countries (id, name, iso) VALUES (102, 'Éire', 'IE');
INSERT INTO pvl_countries (id, name, iso) VALUES (103, 'ישראל', 'IL');
INSERT INTO pvl_countries (id, name, iso) VALUES (104, 'Isle of Man', 'IM');
INSERT INTO pvl_countries (id, name, iso) VALUES (105, 'भारत', 'IN');
INSERT INTO pvl_countries (id, name, iso) VALUES (106, 'British Indian Ocean Territory', 'IO');
INSERT INTO pvl_countries (id, name, iso) VALUES (107, 'العراق', 'IQ');
INSERT INTO pvl_countries (id, name, iso) VALUES (108, 'ایران', 'IR');
INSERT INTO pvl_countries (id, name, iso) VALUES (109, 'Ísland', 'IS');
INSERT INTO pvl_countries (id, name, iso) VALUES (110, 'Italia', 'IT');
INSERT INTO pvl_countries (id, name, iso) VALUES (111, 'Jersey', 'JE');
INSERT INTO pvl_countries (id, name, iso) VALUES (112, 'Jamaica', 'JM');
INSERT INTO pvl_countries (id, name, iso) VALUES (113, 'الأردن', 'JO');
INSERT INTO pvl_countries (id, name, iso) VALUES (114, '日本', 'JP');
INSERT INTO pvl_countries (id, name, iso) VALUES (115, 'Kenya', 'KE');
INSERT INTO pvl_countries (id, name, iso) VALUES (116, 'Кыргызстан', 'KG');
INSERT INTO pvl_countries (id, name, iso) VALUES (117, 'កម្ពុជា', 'KH');
INSERT INTO pvl_countries (id, name, iso) VALUES (118, 'Kiribati', 'KI');
INSERT INTO pvl_countries (id, name, iso) VALUES (119, 'جزر القمر', 'KM');
INSERT INTO pvl_countries (id, name, iso) VALUES (120, 'St. Kitts & Nevis', 'KN');
INSERT INTO pvl_countries (id, name, iso) VALUES (121, '조선', 'KP');
INSERT INTO pvl_countries (id, name, iso) VALUES (122, '대한민국', 'KR');
INSERT INTO pvl_countries (id, name, iso) VALUES (123, 'الكويت', 'KW');
INSERT INTO pvl_countries (id, name, iso) VALUES (124, 'Cayman Islands', 'KY');
INSERT INTO pvl_countries (id, name, iso) VALUES (125, 'Қазақстан', 'KZ');
INSERT INTO pvl_countries (id, name, iso) VALUES (126, 'ລາວ', 'LA');
INSERT INTO pvl_countries (id, name, iso) VALUES (127, 'لبنان', 'LB');
INSERT INTO pvl_countries (id, name, iso) VALUES (128, 'St. Lucia', 'LC');
INSERT INTO pvl_countries (id, name, iso) VALUES (129, 'Liechtenstein', 'LI');
INSERT INTO pvl_countries (id, name, iso) VALUES (130, 'ශ්‍රී ලංකාව', 'LK');
INSERT INTO pvl_countries (id, name, iso) VALUES (131, 'Liberia', 'LR');
INSERT INTO pvl_countries (id, name, iso) VALUES (132, 'Lesotho', 'LS');
INSERT INTO pvl_countries (id, name, iso) VALUES (133, 'Lietuva', 'LT');
INSERT INTO pvl_countries (id, name, iso) VALUES (134, 'Lëtzebuerg', 'LU');
INSERT INTO pvl_countries (id, name, iso) VALUES (135, 'Latvija', 'LV');
INSERT INTO pvl_countries (id, name, iso) VALUES (136, 'ليبيا', 'LY');
INSERT INTO pvl_countries (id, name, iso) VALUES (137, 'المغرب', 'MA');
INSERT INTO pvl_countries (id, name, iso) VALUES (138, 'Monaco', 'MC');
INSERT INTO pvl_countries (id, name, iso) VALUES (139, 'Republica Moldova', 'MD');
INSERT INTO pvl_countries (id, name, iso) VALUES (140, 'Crna Gora', 'ME');
INSERT INTO pvl_countries (id, name, iso) VALUES (141, 'Saint-Martin', 'MF');
INSERT INTO pvl_countries (id, name, iso) VALUES (142, 'Madagasikara', 'MG');
INSERT INTO pvl_countries (id, name, iso) VALUES (143, 'Marshall Islands', 'MH');
INSERT INTO pvl_countries (id, name, iso) VALUES (144, 'Северна Македонија', 'MK');
INSERT INTO pvl_countries (id, name, iso) VALUES (145, 'Mali', 'ML');
INSERT INTO pvl_countries (id, name, iso) VALUES (146, 'မြန်မာ', 'MM');
INSERT INTO pvl_countries (id, name, iso) VALUES (147, 'Монгол', 'MN');
INSERT INTO pvl_countries (id, name, iso) VALUES (148, '澳門', 'MO');
INSERT INTO pvl_countries (id, name, iso) VALUES (149, 'Northern Mariana Islands', 'MP');
INSERT INTO pvl_countries (id, name, iso) VALUES (150, 'Martinique', 'MQ');
INSERT INTO pvl_countries (id, name, iso) VALUES (151, 'موريتانيا', 'MR');
INSERT INTO pvl_countries (id, name, iso) VALUES (152, 'Montserrat', 'MS');
INSERT INTO pvl_countries (id, name, iso) VALUES (153, 'Malta', 'MT');
INSERT INTO pvl_countries (id, name, iso) VALUES (154, 'Maurice', 'MU');
INSERT INTO pvl_countries (id, name, iso) VALUES (155, 'ދިވެހި ރާއްޖެ', 'MV');
INSERT INTO pvl_countries (id, name, iso) VALUES (156, 'Malawi', 'MW');
INSERT INTO pvl_countries (id, name, iso) VALUES (157, 'México', 'MX');
INSERT INTO pvl_countries (id, name, iso) VALUES (158, 'Malaysia', 'MY');
INSERT INTO pvl_countries (id, name, iso) VALUES (159, 'Moçambique', 'MZ');
INSERT INTO pvl_countries (id, name, iso) VALUES (160, 'Namibia', 'NA');
INSERT INTO pvl_countries (id, name, iso) VALUES (161, 'Nouvelle-Calédonie', 'NC');
INSERT INTO pvl_countries (id, name, iso) VALUES (162, 'Niger', 'NE');
INSERT INTO pvl_countries (id, name, iso) VALUES (163, 'Norfolk Island', 'NF');
INSERT INTO pvl_countries (id, name, iso) VALUES (164, 'Nigeria', 'NG');
INSERT INTO pvl_countries (id, name, iso) VALUES (165, 'Nicaragua', 'NI');
INSERT INTO pvl_countries (id, name, iso) VALUES (166, 'Nederland', 'NL');
INSERT INTO pvl_countries (id, name, iso) VALUES (167, 'Norge', 'NO');
INSERT INTO pvl_countries (id, name, iso) VALUES (168, 'नेपाल', 'NP');
INSERT INTO pvl_countries (id, name, iso) VALUES (169, 'Nauru', 'NR');
INSERT INTO pvl_countries (id, name, iso) VALUES (170, 'Niue', 'NU');
INSERT INTO pvl_countries (id, name, iso) VALUES (171, 'Aotearoa', 'NZ');
INSERT INTO pvl_countries (id, name, iso) VALUES (172, 'عُمان', 'OM');
INSERT INTO pvl_countries (id, name, iso) VALUES (173, 'Panamá', 'PA');
INSERT INTO pvl_countries (id, name, iso) VALUES (174, 'Perú', 'PE');
INSERT INTO pvl_countries (id, name, iso) VALUES (175, 'Polynésie française', 'PF');
INSERT INTO pvl_countries (id, name, iso) VALUES (176, 'Papua Niugini', 'PG');
INSERT INTO pvl_countries (id, name, iso) VALUES (177, 'Pilipinas', 'PH');
INSERT INTO pvl_countries (id, name, iso) VALUES (178, 'پاکستان', 'PK');
INSERT INTO pvl_countries (id, name, iso) VALUES (179, 'Polska', 'PL');
INSERT INTO pvl_countries (id, name, iso) VALUES (180, 'Saint-Pierre-et-Miquelon', 'PM');
INSERT INTO pvl_countries (id, name, iso) VALUES (181, 'Pitcairn Islands', 'PN');
INSERT INTO pvl_countries (id, name, iso) VALUES (182, 'Puerto Rico', 'PR');
INSERT INTO pvl_countries (id, name, iso) VALUES (183, 'فلسطين', 'PS');
INSERT INTO pvl_countries (id, name, iso) VALUES (184, 'Portugal', 'PT');
INSERT INTO pvl_countries (id, name, iso) VALUES (185, 'Belau', 'PW');
INSERT INTO pvl_countries (id, name, iso) VALUES (186, 'Paraguai', 'PY');
INSERT INTO pvl_countries (id, name, iso) VALUES (187, 'قطر', 'QA');
INSERT INTO pvl_countries (id, name, iso) VALUES (188, 'La Réunion', 'RE');
INSERT INTO pvl_countries (id, name, iso) VALUES (189, 'România', 'RO');
INSERT INTO pvl_countries (id, name, iso) VALUES (190, 'Србија', 'RS');
INSERT INTO pvl_countries (id, name, iso) VALUES (191, 'Россия', 'RU');
INSERT INTO pvl_countries (id, name, iso) VALUES (192, 'U Rwanda', 'RW');
INSERT INTO pvl_countries (id, name, iso) VALUES (193, 'المملكة العربية السعودية', 'SA');
INSERT INTO pvl_countries (id, name, iso) VALUES (194, 'Solomon Islands', 'SB');
INSERT INTO pvl_countries (id, name, iso) VALUES (195, 'Seychelles', 'SC');
INSERT INTO pvl_countries (id, name, iso) VALUES (196, 'السودان', 'SD');
INSERT INTO pvl_countries (id, name, iso) VALUES (197, 'Sverige', 'SE');
INSERT INTO pvl_countries (id, name, iso) VALUES (198, 'Singapore', 'SG');
INSERT INTO pvl_countries (id, name, iso) VALUES (199, 'St. Helena', 'SH');
INSERT INTO pvl_countries (id, name, iso) VALUES (200, 'Slovenija', 'SI');
INSERT INTO pvl_countries (id, name, iso) VALUES (201, 'Svalbard og Jan Mayen', 'SJ');
INSERT INTO pvl_countries (id, name, iso) VALUES (202, 'Slovensko', 'SK');
INSERT INTO pvl_countries (id, name, iso) VALUES (203, 'Sierra Leone', 'SL');
INSERT INTO pvl_countries (id, name, iso) VALUES (204, 'San Marino', 'SM');
INSERT INTO pvl_countries (id, name, iso) VALUES (205, 'Senegaal', 'SN');
INSERT INTO pvl_countries (id, name, iso) VALUES (206, 'Soomaaliya', 'SO');
INSERT INTO pvl_countries (id, name, iso) VALUES (207, 'Suriname', 'SR');
INSERT INTO pvl_countries (id, name, iso) VALUES (208, 'South Sudan', 'SS');
INSERT INTO pvl_countries (id, name, iso) VALUES (209, 'São Tomé e Príncipe', 'ST');
INSERT INTO pvl_countries (id, name, iso) VALUES (210, 'El Salvador', 'SV');
INSERT INTO pvl_countries (id, name, iso) VALUES (211, 'Sint Maarten', 'SX');
INSERT INTO pvl_countries (id, name, iso) VALUES (212, 'سوريا', 'SY');
INSERT INTO pvl_countries (id, name, iso) VALUES (213, 'Eswatini', 'SZ');
INSERT INTO pvl_countries (id, name, iso) VALUES (214, 'Turks & Caicos Islands', 'TC');
INSERT INTO pvl_countries (id, name, iso) VALUES (215, 'تشاد', 'TD');
INSERT INTO pvl_countries (id, name, iso) VALUES (216, 'Terres australes françaises', 'TF');
INSERT INTO pvl_countries (id, name, iso) VALUES (217, 'Togo', 'TG');
INSERT INTO pvl_countries (id, name, iso) VALUES (218, 'ไทย', 'TH');
INSERT INTO pvl_countries (id, name, iso) VALUES (219, 'Тоҷикистон', 'TJ');
INSERT INTO pvl_countries (id, name, iso) VALUES (220, 'Tokelau', 'TK');
INSERT INTO pvl_countries (id, name, iso) VALUES (221, 'Timor-Leste', 'TL');
INSERT INTO pvl_countries (id, name, iso) VALUES (222, 'Türkmenistan', 'TM');
INSERT INTO pvl_countries (id, name, iso) VALUES (223, 'تونس', 'TN');
INSERT INTO pvl_countries (id, name, iso) VALUES (224, 'Tonga', 'TO');
INSERT INTO pvl_countries (id, name, iso) VALUES (225, 'Türkiye', 'TR');
INSERT INTO pvl_countries (id, name, iso) VALUES (226, 'Trinidad & Tobago', 'TT');
INSERT INTO pvl_countries (id, name, iso) VALUES (227, 'Tuvalu', 'TV');
INSERT INTO pvl_countries (id, name, iso) VALUES (228, '台灣', 'TW');
INSERT INTO pvl_countries (id, name, iso) VALUES (229, 'Tanzania', 'TZ');
INSERT INTO pvl_countries (id, name, iso) VALUES (230, 'Україна', 'UA');
INSERT INTO pvl_countries (id, name, iso) VALUES (231, 'Uganda', 'UG');
INSERT INTO pvl_countries (id, name, iso) VALUES (232, 'U.S. Outlying Islands', 'UM');
INSERT INTO pvl_countries (id, name, iso) VALUES (233, 'United States', 'US');
INSERT INTO pvl_countries (id, name, iso) VALUES (234, 'Uruguay', 'UY');
INSERT INTO pvl_countries (id, name, iso) VALUES (235, 'Oʻzbekiston', 'UZ');
INSERT INTO pvl_countries (id, name, iso) VALUES (236, 'Città del Vaticano', 'VA');
INSERT INTO pvl_countries (id, name, iso) VALUES (237, 'St. Vincent & Grenadines', 'VC');
INSERT INTO pvl_countries (id, name, iso) VALUES (238, 'Venezuela', 'VE');
INSERT INTO pvl_countries (id, name, iso) VALUES (239, 'British Virgin Islands', 'VG');
INSERT INTO pvl_countries (id, name, iso) VALUES (240, 'U.S. Virgin Islands', 'VI');
INSERT INTO pvl_countries (id, name, iso) VALUES (241, 'Việt Nam', 'VN');
INSERT INTO pvl_countries (id, name, iso) VALUES (242, 'Vanuatu', 'VU');
INSERT INTO pvl_countries (id, name, iso) VALUES (243, 'Wallis-et-Futuna', 'WF');
INSERT INTO pvl_countries (id, name, iso) VALUES (244, 'Samoa', 'WS');
INSERT INTO pvl_countries (id, name, iso) VALUES (245, 'اليمن', 'YE');
INSERT INTO pvl_countries (id, name, iso) VALUES (246, 'Mayotte', 'YT');
INSERT INTO pvl_countries (id, name, iso) VALUES (247, 'South Africa', 'ZA');
INSERT INTO pvl_countries (id, name, iso) VALUES (248, 'Zambia', 'ZM');
INSERT INTO pvl_countries (id, name, iso) VALUES (249, 'Zimbabwe', 'ZW');

-- Table: pvl_currencies
CREATE TABLE IF NOT EXISTS "pvl_currencies" (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, description TEXT, iso TEXT);
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (1, 'درهم إماراتي', NULL, 'AED');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (2, 'افغانی', NULL, 'AFN');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (3, 'Leku shqiptar', NULL, 'ALL');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (4, 'հայկական դրամ', NULL, 'AMD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (5, 'kwanza angolano', NULL, 'AOA');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (6, 'peso argentino', NULL, 'ARS');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (7, 'Australian Dollar', NULL, 'AUD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (8, 'Arubaanse gulden', NULL, 'AWG');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (9, 'Azərbaycan Manatı', NULL, 'AZN');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (10, 'Bosanskohercegovačka konvertibilna marka', NULL, 'BAM');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (11, 'Barbadian Dollar', NULL, 'BBD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (12, 'টাকা', NULL, 'BDT');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (13, 'دينار بحريني', NULL, 'BHD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (14, 'franc burundais', NULL, 'BIF');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (15, 'Bermudian Dollar', NULL, 'BMD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (16, 'Dolar Brunei', NULL, 'BND');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (17, 'boliviano', NULL, 'BOB');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (18, 'mvdol', NULL, 'BOV');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (19, 'Real brasileiro', NULL, 'BRL');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (20, 'Bahamian Dollar', NULL, 'BSD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (21, 'དངུལ་ཀྲམ', NULL, 'BTN');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (22, 'Botswanan Pula', NULL, 'BWP');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (23, 'беларускі рубель', NULL, 'BYN');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (24, 'Belize Dollar', NULL, 'BZD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (25, 'Canadian Dollar', NULL, 'CAD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (26, 'franc congolais', NULL, 'CDF');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (27, 'WIR-Euro', NULL, 'CHE');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (28, 'Schweizer Franken', NULL, 'CHF');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (29, 'WIR-Franken', NULL, 'CHW');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (30, 'unidad de fomento', NULL, 'CLF');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (31, 'Peso chileno', NULL, 'CLP');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (32, '人民币', NULL, 'CNY');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (33, 'peso colombiano', NULL, 'COP');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (34, 'unidad de valor real', NULL, 'COU');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (35, 'colón costarricense', NULL, 'CRC');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (36, 'peso cubano', NULL, 'CUP');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (37, 'escudo cabo-verdiano', NULL, 'CVE');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (38, 'česká koruna', NULL, 'CZK');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (39, 'franc djiboutien', NULL, 'DJF');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (40, 'dansk krone', NULL, 'DKK');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (41, 'peso dominicano', NULL, 'DOP');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (42, 'دينار جزائري', NULL, 'DZD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (43, 'جنيه مصري', NULL, 'EGP');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (44, 'ኤርትራዊ ናቕፋ', NULL, 'ERN');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (45, 'የኢትዮጵያ ብር', NULL, 'ETB');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (46, 'euro', NULL, 'EUR');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (47, 'Fijian Dollar', NULL, 'FJD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (48, 'Falkland Islands Pound', NULL, 'FKP');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (49, 'British Pound', NULL, 'GBP');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (50, 'ქართული ლარი', NULL, 'GEL');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (51, 'Ghanaian Cedi', NULL, 'GHS');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (52, 'Gibraltar Pound', NULL, 'GIP');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (53, 'Gambian Dalasi', NULL, 'GMD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (54, 'franc guinéen', NULL, 'GNF');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (55, 'quetzal', NULL, 'GTQ');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (56, 'Guyanaese Dollar', NULL, 'GYD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (57, '港元', NULL, 'HKD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (58, 'lempira hondureño', NULL, 'HNL');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (59, 'gourde haïtienne', NULL, 'HTG');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (60, 'magyar forint', NULL, 'HUF');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (61, 'Rupiah Indonesia', NULL, 'IDR');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (62, 'שקל חדש', NULL, 'ILS');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (63, 'भारतीय रुपया', NULL, 'INR');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (64, 'دينار عراقي', NULL, 'IQD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (65, 'ریال ایران', NULL, 'IRR');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (66, 'íslensk króna', NULL, 'ISK');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (67, 'Jamaican Dollar', NULL, 'JMD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (68, 'دينار أردني', NULL, 'JOD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (69, '日本円', NULL, 'JPY');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (70, 'Shilingi ya Kenya', NULL, 'KES');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (71, 'Кыргызстан сому', NULL, 'KGS');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (72, 'រៀល​កម្ពុជា', NULL, 'KHR');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (73, 'franc comorien', NULL, 'KMF');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (74, '조선 민주주의 인민 공화국 원', NULL, 'KPW');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (75, '대한민국 원', NULL, 'KRW');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (76, 'دينار كويتي', NULL, 'KWD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (77, 'Cayman Islands Dollar', NULL, 'KYD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (78, 'Қазақстан теңгесі', NULL, 'KZT');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (79, 'ລາວ ກີບ', NULL, 'LAK');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (80, 'ليرة لبنانية', NULL, 'LBP');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (81, 'ශ්‍රී ලංකා රුපියල', NULL, 'LKR');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (82, 'Liberian Dollar', NULL, 'LRD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (83, 'loti', NULL, 'LSL');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (84, 'دينار ليبي', NULL, 'LYD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (85, 'درهم مغربي', NULL, 'MAD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (86, 'leu moldovenesc', NULL, 'MDL');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (87, 'Ariary', NULL, 'MGA');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (88, 'Македонски денар', NULL, 'MKD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (89, 'မြန်မာ ကျပ်', NULL, 'MMK');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (90, 'Монгол төгрөг', NULL, 'MNT');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (91, '澳門元', NULL, 'MOP');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (92, 'أوقية موريتانية', NULL, 'MRU');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (93, 'Mauritian Rupee', NULL, 'MUR');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (94, 'ރުފިޔާ', NULL, 'MVR');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (95, 'Malawian Kwacha', NULL, 'MWK');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (96, 'peso mexicano', NULL, 'MXN');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (97, 'unidad de inversión (UDI)', NULL, 'MXV');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (98, 'Ringgit Malaysia', NULL, 'MYR');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (99, 'metical moçambicano', NULL, 'MZN');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (100, 'Namibian Dollar', NULL, 'NAD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (101, 'Nigerian Naira', NULL, 'NGN');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (102, 'córdoba nicaragüense', NULL, 'NIO');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (103, 'norske kroner', NULL, 'NOK');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (104, 'नेपाली रूपैयाँ', NULL, 'NPR');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (105, 'New Zealand Dollar', NULL, 'NZD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (106, 'ريال عماني', NULL, 'OMR');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (107, 'balboa panameño', NULL, 'PAB');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (108, 'sol peruano', NULL, 'PEN');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (109, 'Papua New Guinean Kina', NULL, 'PGK');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (110, 'Piso ng Pilipinas', NULL, 'PHP');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (111, 'پاکستانی روپیہ', NULL, 'PKR');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (112, 'złoty polski', NULL, 'PLN');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (113, 'guaraní paraguayo', NULL, 'PYG');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (114, 'ريال قطري', NULL, 'QAR');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (115, 'leu românesc', NULL, 'RON');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (116, 'српски динар', NULL, 'RSD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (117, 'российский рубль', NULL, 'RUB');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (118, 'ifaranga ry’u Rwanda', NULL, 'RWF');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (119, 'ريال سعودي', NULL, 'SAR');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (120, 'Solomon Islands Dollar', NULL, 'SBD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (121, 'Seychellois Rupee', NULL, 'SCR');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (122, 'جنيه سوداني', NULL, 'SDG');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (123, 'svensk krona', NULL, 'SEK');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (124, 'Singapore Dollar', NULL, 'SGD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (125, 'St Helena Pound', NULL, 'SHP');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (126, 'Sierra Leonean Leone', NULL, 'SLE');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (127, 'Shilingka Soomaaliya', NULL, 'SOS');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (128, 'Surinaamse dollar', NULL, 'SRD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (129, 'South Sudanese Pound', NULL, 'SSP');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (130, 'dobra de São Tomé e Príncipe', NULL, 'STN');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (131, 'colón salvadoreño', NULL, 'SVC');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (132, 'ليرة سورية', NULL, 'SYP');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (133, 'lilangeni', NULL, 'SZL');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (134, 'บาท', NULL, 'THB');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (135, 'Сомонии Тоҷикистон', NULL, 'TJS');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (136, 'Türkmen manady', NULL, 'TMT');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (137, 'دينار تونسي', NULL, 'TND');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (138, 'Paʻanga fakatonga', NULL, 'TOP');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (139, 'Türk lirası', NULL, 'TRY');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (140, 'Trinidad & Tobago Dollar', NULL, 'TTD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (141, '新台幣', NULL, 'TWD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (142, 'Shilingi ya Tanzania', NULL, 'TZS');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (143, 'українська гривня', NULL, 'UAH');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (144, 'Ugandan Shilling', NULL, 'UGX');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (145, 'US Dollar', NULL, 'USD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (146, 'US Dollar (next day)', NULL, 'USN');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (147, 'peso en unidades indexadas (UI)', NULL, 'UYI');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (148, 'peso uruguayo', NULL, 'UYU');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (149, 'unidad previsional', NULL, 'UYW');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (150, 'O‘zbekiston so‘mi', NULL, 'UZS');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (151, 'bolívar soberano', NULL, 'VED');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (152, 'bolívar soberano', NULL, 'VES');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (153, 'đồng Việt Nam', NULL, 'VND');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (154, 'Vanuatu Vatu', NULL, 'VUV');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (155, 'tālā', NULL, 'WST');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (156, 'دينار حسابي عربي', NULL, 'XAD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (157, 'franc CFA (BEAC)', NULL, 'XAF');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (158, 'Silver', NULL, 'XAG');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (159, 'Gold', NULL, 'XAU');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (160, 'Bond Markets Unit European Composite Unit (EURCO)', NULL, 'XBA');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (161, 'Bond Markets Unit European Monetary Unit (E.M.U.-6)', NULL, 'XBB');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (162, 'Bond Markets Unit European Unit of Account 9 (E.U.A.-9)', NULL, 'XBC');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (163, 'Bond Markets Unit European Unit of Account 17 (E.U.A.-17)', NULL, 'XBD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (164, 'East Caribbean Dollar', NULL, 'XCD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (165, 'Caribische gulden', NULL, 'XCG');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (166, 'Special Drawing Rights', NULL, 'XDR');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (167, 'franc CFA (BCEAO)', NULL, 'XOF');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (168, 'Palladium', NULL, 'XPD');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (169, 'franc CFP', NULL, 'XPF');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (170, 'Platinum', NULL, 'XPT');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (171, 'sucre', NULL, 'XSU');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (172, 'Testing currency code', NULL, 'XTS');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (173, 'African Development Bank unit of account', NULL, 'XUA');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (174, 'No currency', NULL, 'XXX');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (175, 'ريال يمني', NULL, 'YER');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (176, 'South African Rand', NULL, 'ZAR');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (177, 'Zambian Kwacha', NULL, 'ZMW');
INSERT INTO pvl_currencies (id, name, description, iso) VALUES (178, 'Zimbabwe Gold', NULL, 'ZWG');

-- Table: pvl_debts
CREATE TABLE IF NOT EXISTS "pvl_debts" (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, amount REAL, description TEXT, id_account INTEGER REFERENCES pvl_accounts_current (id) NOT NULL, date INTEGER);

-- Table: pvl_expenses
CREATE TABLE IF NOT EXISTS "pvl_expenses" (id INTEGER PRIMARY KEY AUTOINCREMENT, id_account INTEGER REFERENCES pvl_accounts_current (id) NOT NULL, amount REAL, name TEXT NOT NULL, date INTEGER, description TEXT, id_category INTEGER REFERENCES pvl_expenses_categories (id) NOT NULL, id_currency INTEGER REFERENCES pvl_currencies (id) NOT NULL);

-- Table: pvl_expenses_categories
CREATE TABLE IF NOT EXISTS "pvl_expenses_categories" (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, description TEXT);

-- Table: pvl_expenses_planned
CREATE TABLE IF NOT EXISTS "pvl_expenses_planned" (id INTEGER PRIMARY KEY AUTOINCREMENT, id_account INTEGER REFERENCES pvl_accounts_current (id) NOT NULL, amount REAL, name TEXT NOT NULL, description TEXT, date INTEGER, status INTEGER, id_currency INTEGER REFERENCES pvl_currencies (id) NOT NULL, id_category INTEGER REFERENCES pvl_expenses_categories (id) NOT NULL);

-- Table: pvl_expenses_recurring
CREATE TABLE IF NOT EXISTS "pvl_expenses_recurring" (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, description TEXT, id_category INTEGER REFERENCES pvl_expenses_categories (id) NOT NULL, id_account INTEGER REFERENCES pvl_accounts_current (id) NOT NULL, amount REAL, date INTEGER, period_months INTEGER NOT NULL DEFAULT 12 CHECK (period_months IN (1, 3, 6, 12)));

-- Table: pvl_income
CREATE TABLE IF NOT EXISTS pvl_income (id INTEGER PRIMARY KEY AUTOINCREMENT, id_account INTEGER REFERENCES pvl_accounts_current (id) NOT NULL, amount REAL NOT NULL, name TEXT NOT NULL, description TEXT, date INTEGER NOT NULL, id_category INTEGER REFERENCES pvl_income_categories (id));

-- Table: pvl_income_categories
CREATE TABLE IF NOT EXISTS pvl_income_categories (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, description TEXT);

-- Table: pvl_income_planned
CREATE TABLE IF NOT EXISTS pvl_income_planned (id INTEGER PRIMARY KEY AUTOINCREMENT, id_account INTEGER REFERENCES pvl_accounts_current (id) NOT NULL, name TEXT NOT NULL, amount REAL NOT NULL, status INTEGER NOT NULL, description TEXT, date INTEGER NOT NULL, id_category INTEGER REFERENCES pvl_income_categories (id));

-- Table: pvl_plugins
CREATE TABLE IF NOT EXISTS pvl_plugins (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, enabled INTEGER, path TEXT);

-- Table: pvl_settings
CREATE TABLE IF NOT EXISTS "pvl_settings" (id INTEGER PRIMARY KEY, db_version TEXT, instance_name TEXT, lang TEXT, default_currency INTEGER REFERENCES pvl_currencies (id), demo_mode INTEGER, theme TEXT);

-- Table: pvl_taxes
CREATE TABLE IF NOT EXISTS "pvl_taxes" (id INTEGER PRIMARY KEY AUTOINCREMENT, id_account INTEGER REFERENCES pvl_accounts_current (id) NOT NULL, name TEXT, amount REAL, description TEXT, date INTEGER);

-- Table: pvl_user_roles
CREATE TABLE IF NOT EXISTS "pvl_user_roles" (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, description TEXT);
INSERT INTO pvl_user_roles (id, name, description) VALUES (1, 'Administrator', '');
INSERT INTO pvl_user_roles (id, name, description) VALUES (2, 'Read/Write', NULL);
INSERT INTO pvl_user_roles (id, name, description) VALUES (3, 'Viewer', NULL);

-- Table: pvl_users
CREATE TABLE IF NOT EXISTS "pvl_users" (id INTEGER PRIMARY KEY AUTOINCREMENT, username TEXT UNIQUE, firstname TEXT, lastname TEXT, displayname TEXT, is_admin INTEGER, password TEXT, id_role INTEGER REFERENCES pvl_user_roles (id) NOT NULL);

-- Index: ux_pvl_currencies_iso
CREATE UNIQUE INDEX IF NOT EXISTS ux_pvl_currencies_iso
    ON pvl_currencies (iso);

-- Capture the resulting balance at write time, including changes made by a posting.
CREATE TRIGGER pvl_current_balance_history AFTER UPDATE OF amount ON pvl_accounts_current
WHEN NEW.amount IS NOT OLD.amount
BEGIN
    SELECT CASE WHEN NEW.amount IS NULL OR NEW.amount NOT BETWEEN -1.7976931348623157e308 AND 1.7976931348623157e308
        THEN RAISE(ABORT, 'invalid_balance') END;
    INSERT INTO pvl_account_history_current (id_account, date, amount)
        VALUES (NEW.id, CAST(strftime('%s', 'now') AS INTEGER), NEW.amount);
END;

CREATE TRIGGER pvl_savings_balance_history AFTER UPDATE OF amount ON pvl_accounts_savings
WHEN NEW.amount IS NOT OLD.amount
BEGIN
    SELECT CASE WHEN NEW.amount IS NULL OR NEW.amount NOT BETWEEN -1.7976931348623157e308 AND 1.7976931348623157e308
        THEN RAISE(ABORT, 'invalid_balance') END;
    INSERT INTO pvl_account_history_savings (id_account, date, amount)
        VALUES (NEW.id, CAST(strftime('%s', 'now') AS INTEGER), NEW.amount);
END;

CREATE TRIGGER pvl_post_expense AFTER INSERT ON pvl_expenses
BEGIN
    SELECT CASE WHEN typeof(NEW.amount) != 'real' THEN RAISE(ABORT, 'posting_amount_required') END;
    SELECT CASE WHEN id_currency != NEW.id_currency THEN RAISE(ABORT, 'posting_currency_mismatch')
                WHEN amount IS NULL THEN RAISE(ABORT, 'opening_balance_required') END
        FROM pvl_accounts_current WHERE id = NEW.id_account;
    UPDATE pvl_accounts_current SET amount = amount - NEW.amount WHERE id = NEW.id_account;
END;

CREATE TRIGGER pvl_post_income AFTER INSERT ON pvl_income
BEGIN
    SELECT CASE WHEN typeof(NEW.amount) != 'real' THEN RAISE(ABORT, 'posting_amount_required') END;
    SELECT CASE WHEN amount IS NULL THEN RAISE(ABORT, 'opening_balance_required') END
        FROM pvl_accounts_current WHERE id = NEW.id_account;
    UPDATE pvl_accounts_current SET amount = amount + NEW.amount WHERE id = NEW.id_account;
END;

COMMIT TRANSACTION;
PRAGMA foreign_keys = on;
