"""
Import comprehensive Indian food nutrition database into AaharAI
Covers: IFCT 2017 raw ingredients + common Indian cooked dishes
All nutrition values are per 100g (unless serving_size_g is specified)
"""
import asyncio
import os
import sys
import numpy as np

# Add parent to path
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

# ============================================================
# COMPREHENSIVE INDIAN FOOD DATABASE
# Sources: IFCT 2017 (NIN Hyderabad), INDB, Nutritionix, USDA
# All values per 100g unless noted
# Format: (name, display_name, category, serving_size_g,
#          calories, protein, carbs, fat, fiber, sugar)
# ============================================================

INDIAN_FOODS = [
    # ========== CEREALS & GRAINS ==========
    ("rice_white_cooked", "Rice, White (Cooked)", "Grain", 100, 130, 2.7, 28, 0.3, 0.4, 0),
    ("rice_brown_cooked", "Rice, Brown (Cooked)", "Grain", 100, 112, 2.3, 24, 0.8, 1.8, 0),
    ("rice_basmati_cooked", "Basmati Rice (Cooked)", "Grain", 100, 121, 3.5, 25.2, 0.4, 0.6, 0),
    ("wheat_flour_atta", "Wheat Flour (Atta)", "Grain", 100, 341, 12.1, 72, 1.7, 11.4, 0.4),
    ("wheat_flour_maida", "Maida (Refined Flour)", "Grain", 100, 348, 11, 73.9, 0.8, 2.7, 0.2),
    ("bajra_pearl_millet", "Bajra (Pearl Millet)", "Grain", 100, 363, 11.6, 67, 5, 11.5, 0),
    ("jowar_sorghum", "Jowar (Sorghum)", "Grain", 100, 349, 10.4, 73, 1.9, 10.2, 0),
    ("ragi_finger_millet", "Ragi (Finger Millet)", "Grain", 100, 336, 7.7, 72, 1.5, 11.2, 0),
    ("oats_cooked", "Oats (Cooked)", "Grain", 100, 68, 2.5, 12, 1.4, 1.7, 0),
    ("poha_flattened_rice", "Poha (Flattened Rice)", "Grain", 100, 346, 6.6, 77, 1.2, 2.4, 0),
    ("semolina_suji", "Suji (Semolina)", "Grain", 100, 348, 10.3, 73, 0.8, 3.9, 0),
    ("vermicelli_sevai", "Vermicelli (Sevai)", "Grain", 100, 351, 11.4, 73, 1, 2, 0),
    ("besan_gram_flour", "Besan (Gram Flour)", "Grain", 100, 387, 22.5, 58, 5.2, 10.8, 0),
    ("rice_flour", "Rice Flour", "Grain", 100, 362, 5.9, 80, 0.5, 2.4, 0),
    ("corn_flour_makki_atta", "Makki ka Atta (Corn Flour)", "Grain", 100, 361, 8.9, 72, 3.6, 7.3, 0),

    # ========== BREADS & ROTIS ==========
    ("chapati_roti", "Chapati / Roti", "Grain", 40, 120, 3.9, 18.3, 3.7, 2.1, 0.5),
    ("paratha_plain", "Paratha (Plain)", "Grain", 60, 210, 4.5, 27, 9.2, 1.8, 0.5),
    ("paratha_aloo", "Aloo Paratha", "Grain", 80, 235, 5.2, 30, 10.5, 2.2, 0.7),
    ("naan_plain", "Naan (Plain)", "Grain", 90, 262, 8.7, 45, 5.1, 1.7, 3),
    ("naan_butter", "Butter Naan", "Grain", 90, 310, 8, 42, 12, 1.4, 3.2),
    ("naan_garlic", "Garlic Naan", "Grain", 90, 295, 8.3, 44, 9.5, 1.6, 2.8),
    ("puri", "Puri", "Grain", 25, 101, 2, 11, 5.5, 0.5, 0.2),
    ("bhatura", "Bhatura", "Grain", 80, 315, 6.5, 38, 14, 1.2, 2),
    ("kulcha", "Kulcha", "Grain", 80, 270, 7, 40, 8, 1.5, 2.5),
    ("rumali_roti", "Rumali Roti", "Grain", 40, 100, 3.2, 17, 2.5, 0.8, 0.3),
    ("thepla_methi", "Methi Thepla", "Grain", 45, 145, 4.2, 19, 6, 2.5, 0.8),
    ("bajra_roti", "Bajra Roti", "Grain", 50, 135, 4.5, 22, 3.2, 3, 0),
    ("jowar_roti", "Jowar Roti", "Grain", 50, 130, 4, 23, 2.5, 3.2, 0),
    ("makki_ki_roti", "Makki ki Roti", "Grain", 60, 150, 3.8, 26, 3, 3.5, 0),
    ("missi_roti", "Missi Roti", "Grain", 50, 158, 6.2, 21, 5, 3.5, 0.5),
    ("laccha_paratha", "Laccha Paratha", "Grain", 70, 280, 5, 32, 14, 1.5, 1),
    ("tandoori_roti", "Tandoori Roti", "Grain", 50, 130, 4.5, 22, 2.5, 2.8, 0.5),

    # ========== DALS & LENTILS ==========
    ("dal_toor_cooked", "Toor Dal (Cooked)", "Protein", 100, 128, 8, 18, 1.5, 3, 0),
    ("dal_moong_cooked", "Moong Dal (Cooked)", "Protein", 100, 106, 7.7, 15, 0.5, 3.5, 0),
    ("dal_chana_cooked", "Chana Dal (Cooked)", "Protein", 100, 140, 8.5, 20, 2.1, 5, 0),
    ("dal_masoor_cooked", "Masoor Dal (Cooked)", "Protein", 100, 116, 9, 16, 0.4, 3.8, 0),
    ("dal_urad_cooked", "Urad Dal (Cooked)", "Protein", 100, 118, 8, 16, 1.2, 4.3, 0),
    ("dal_fry", "Dal Fry", "Protein", 100, 115, 6, 13, 4, 3.2, 0.5),
    ("dal_tadka", "Dal Tadka", "Protein", 100, 120, 6.5, 14, 4.5, 3, 0.5),
    ("dal_makhani", "Dal Makhani", "Protein", 100, 150, 6, 12, 8, 3, 1),
    ("sambhar", "Sambhar", "Protein", 100, 85, 4.5, 10, 2.5, 2.5, 1.5),
    ("rasam", "Rasam", "Protein", 100, 35, 1.2, 5, 1, 0.5, 0.5),
    ("rajma_cooked", "Rajma (Cooked)", "Protein", 100, 127, 8.7, 18, 0.5, 6.4, 0.3),
    ("chole_chickpea_curry", "Chole / Chana Masala", "Protein", 100, 150, 7, 18, 5, 5, 2),
    ("lobiya_curry", "Lobiya (Black-Eyed Pea Curry)", "Protein", 100, 116, 7.7, 15.5, 0.5, 5.4, 0),
    ("kadhi_besan", "Kadhi (Besan)", "Protein", 100, 80, 3, 7, 4.5, 0.8, 1),
    ("panchmel_dal", "Panchmel Dal", "Protein", 100, 130, 7, 16, 3.5, 3.5, 0.5),

    # ========== VEGETABLE CURRIES ==========
    ("aloo_gobi", "Aloo Gobi", "Vegetable", 100, 95, 2.5, 12, 4, 2.5, 1),
    ("aloo_matar", "Aloo Matar", "Vegetable", 100, 110, 3, 14, 4, 3, 1.5),
    ("aloo_jeera", "Aloo Jeera", "Vegetable", 100, 115, 2, 15, 5, 1.8, 0.5),
    ("bhindi_masala", "Bhindi Masala (Okra)", "Vegetable", 100, 85, 2.5, 8, 5, 3.2, 1),
    ("baingan_bharta", "Baingan Bharta", "Vegetable", 100, 80, 2, 7, 5, 3, 1.5),
    ("palak_paneer", "Palak Paneer", "Vegetable", 100, 140, 7, 5, 10, 2, 0.8),
    ("matar_paneer", "Matar Paneer", "Vegetable", 100, 145, 7, 8, 9, 2, 1.5),
    ("shahi_paneer", "Shahi Paneer", "Vegetable", 100, 165, 7, 6, 12, 0.5, 1.5),
    ("paneer_butter_masala", "Paneer Butter Masala", "Vegetable", 100, 175, 7, 7, 13, 0.5, 2),
    ("paneer_tikka_masala", "Paneer Tikka Masala", "Vegetable", 100, 160, 8, 8, 11, 1, 2),
    ("kadai_paneer", "Kadai Paneer", "Vegetable", 100, 155, 7.5, 6, 11, 1, 1.5),
    ("malai_kofta", "Malai Kofta", "Vegetable", 100, 180, 5, 10, 13, 1, 2),
    ("dum_aloo", "Dum Aloo", "Vegetable", 100, 135, 3, 16, 6.5, 2, 1.5),
    ("chana_saag", "Chana Saag", "Vegetable", 100, 120, 6, 12, 5, 4, 1),
    ("mixed_veg_curry", "Mixed Vegetable Curry", "Vegetable", 100, 85, 2.5, 10, 4, 3, 1.5),
    ("lauki_curry", "Lauki (Bottle Gourd) Curry", "Vegetable", 100, 55, 1.5, 6, 3, 1.5, 1.5),
    ("tinda_masala", "Tinda Masala", "Vegetable", 100, 65, 1.5, 7, 3.5, 1.8, 1),
    ("karela_fry", "Karela Fry (Bitter Gourd)", "Vegetable", 100, 90, 2.5, 8, 5.5, 3, 1),
    ("bharwa_bhindi", "Bharwa Bhindi (Stuffed Okra)", "Vegetable", 100, 120, 3, 10, 7, 4, 1),
    ("gobi_manchurian", "Gobi Manchurian", "Vegetable", 100, 165, 3, 18, 9, 2, 4),
    ("veg_jalfrezi", "Vegetable Jalfrezi", "Vegetable", 100, 80, 2.5, 8, 4.5, 2.5, 2),
    ("bhujia_aloo", "Aloo Bhujia", "Vegetable", 100, 130, 2, 15, 7, 2, 0.5),
    ("methi_aloo", "Methi Aloo", "Vegetable", 100, 115, 3, 14, 5, 3, 0.5),
    ("sarson_ka_saag", "Sarson Ka Saag", "Vegetable", 100, 95, 3.5, 6, 6.5, 3, 0.5),
    ("navratan_korma", "Navratan Korma", "Vegetable", 100, 155, 4, 12, 10, 2, 3),
    ("veg_kolhapuri", "Vegetable Kolhapuri", "Vegetable", 100, 100, 3, 9, 6, 2.5, 2),
    ("undhiyu", "Undhiyu", "Vegetable", 100, 125, 4, 14, 6, 4, 2),
    ("aviyal", "Aviyal", "Vegetable", 100, 90, 2.5, 8, 5.5, 3, 1),
    ("poriyal", "Poriyal (Beans)", "Vegetable", 100, 70, 2, 8, 3.5, 3, 1.5),
    ("kootu", "Kootu", "Vegetable", 100, 95, 4, 10, 4, 3.5, 1),

    # ========== RICE DISHES ==========
    ("biryani_veg", "Vegetable Biryani", "Grain", 100, 150, 3.5, 22, 5, 1, 1),
    ("biryani_chicken", "Chicken Biryani", "Grain", 100, 175, 8, 20, 6.5, 0.8, 0.5),
    ("biryani_mutton", "Mutton Biryani", "Grain", 100, 195, 9, 19, 8.5, 0.5, 0.5),
    ("biryani_egg", "Egg Biryani", "Grain", 100, 165, 7, 21, 5.5, 0.5, 0.5),
    ("pulao_veg", "Vegetable Pulao", "Grain", 100, 140, 3, 21, 4.5, 1, 0.5),
    ("jeera_rice", "Jeera Rice", "Grain", 100, 145, 3, 23, 4, 0.5, 0),
    ("lemon_rice", "Lemon Rice", "Grain", 100, 155, 3, 24, 5, 0.5, 0.5),
    ("curd_rice", "Curd Rice", "Grain", 100, 130, 3.5, 20, 3.5, 0.3, 1.5),
    ("tamarind_rice", "Tamarind Rice (Puliyogare)", "Grain", 100, 160, 3, 25, 5, 0.5, 2),
    ("khichdi", "Khichdi", "Grain", 100, 120, 4, 18, 3, 1.5, 0.5),
    ("pongal", "Pongal (Ven Pongal)", "Grain", 100, 135, 3.5, 18, 5, 1, 0.5),
    ("veg_fried_rice", "Vegetable Fried Rice", "Grain", 100, 165, 4, 22, 6.5, 1, 1),

    # ========== NON-VEG CURRIES ==========
    ("chicken_curry", "Chicken Curry", "Protein", 100, 155, 14, 4, 9, 1, 1),
    ("chicken_tikka", "Chicken Tikka", "Protein", 100, 148, 22, 4, 5, 0.5, 1),
    ("chicken_tandoori", "Tandoori Chicken", "Protein", 100, 140, 20, 3, 5.5, 0.5, 0.5),
    ("butter_chicken", "Butter Chicken", "Protein", 100, 175, 14, 6, 11, 0.5, 2.5),
    ("chicken_tikka_masala", "Chicken Tikka Masala", "Protein", 100, 165, 15, 8, 8, 1, 2),
    ("chicken_korma", "Chicken Korma", "Protein", 100, 170, 13, 6, 11, 0.5, 2),
    ("chicken_vindaloo", "Chicken Vindaloo", "Protein", 100, 140, 14, 5, 7, 1, 1.5),
    ("chicken_chettinad", "Chicken Chettinad", "Protein", 100, 155, 16, 4, 8, 1, 1),
    ("chicken_65", "Chicken 65", "Protein", 100, 200, 17, 10, 10, 1, 2),
    ("egg_curry", "Egg Curry", "Protein", 100, 140, 9, 5, 9, 0.5, 1.5),
    ("egg_bhurji", "Egg Bhurji", "Protein", 100, 160, 11, 3, 11, 0.5, 0.5),
    ("omelette", "Omelette (Masala)", "Protein", 100, 170, 12, 2, 13, 0.5, 0.5),
    ("mutton_curry", "Mutton Curry", "Protein", 100, 190, 16, 4, 12, 0.5, 1),
    ("mutton_rogan_josh", "Mutton Rogan Josh", "Protein", 100, 180, 15, 5, 11, 1, 1.5),
    ("keema_matar", "Keema Matar", "Protein", 100, 175, 14, 6, 11, 1.5, 1),
    ("fish_curry", "Fish Curry", "Protein", 100, 120, 14, 4, 5.5, 0.5, 1),
    ("fish_fry", "Fish Fry (Tawa)", "Protein", 100, 185, 18, 8, 9, 0.5, 0.5),
    ("prawn_curry", "Prawn Curry", "Protein", 100, 115, 14, 5, 4.5, 0.5, 1.5),
    ("prawn_masala", "Prawn Masala", "Protein", 100, 130, 15, 5, 5.5, 1, 1.5),

    # ========== SNACKS & STREET FOOD ==========
    ("samosa_veg", "Samosa (Vegetable)", "Snack", 60, 262, 4.5, 30, 14, 2, 1),
    ("samosa_chicken", "Samosa (Chicken)", "Snack", 60, 275, 8, 28, 14.5, 1.5, 0.5),
    ("kachori", "Kachori", "Snack", 50, 300, 6, 32, 16, 2, 1),
    ("pakora_onion", "Onion Pakora", "Snack", 100, 250, 5, 25, 14, 2, 2),
    ("pakora_paneer", "Paneer Pakora", "Snack", 100, 275, 8, 22, 17, 1, 1),
    ("vada_medu", "Medu Vada", "Snack", 50, 290, 11, 28, 15, 4, 1),
    ("vada_pav", "Vada Pav", "Snack", 120, 205, 5, 28, 8, 2, 2),
    ("pav_bhaji", "Pav Bhaji", "Snack", 100, 190, 4.5, 24, 8, 2.5, 3),
    ("chole_bhature", "Chole Bhature (per serving)", "Snack", 250, 220, 7, 28, 9, 4, 2),
    ("dosa_plain", "Dosa (Plain)", "Grain", 80, 120, 3, 22, 2, 0.5, 0.5),
    ("dosa_masala", "Masala Dosa", "Grain", 150, 165, 4, 28, 4, 1, 1),
    ("uttapam", "Uttapam", "Grain", 100, 150, 4, 25, 3.5, 1.5, 1),
    ("idli", "Idli", "Grain", 40, 78, 2, 15, 0.4, 0.5, 0.3),
    ("upma", "Upma", "Grain", 100, 140, 3.5, 20, 5, 1.5, 0.5),
    ("poha_cooked", "Poha (Cooked)", "Grain", 100, 130, 3, 21, 3.5, 1, 1),
    ("aloo_tikki", "Aloo Tikki", "Snack", 60, 180, 3, 22, 9, 2, 1),
    ("bhel_puri", "Bhel Puri", "Snack", 100, 155, 4, 24, 5, 3, 3),
    ("sev_puri", "Sev Puri", "Snack", 100, 200, 4, 26, 9, 2, 3),
    ("pani_puri_golgappa", "Pani Puri / Golgappa (6 pcs)", "Snack", 80, 150, 3, 24, 5, 1.5, 2),
    ("dhokla", "Dhokla", "Snack", 100, 160, 6, 22, 5, 2, 4),
    ("khandvi", "Khandvi", "Snack", 100, 145, 5, 18, 6, 1, 1),
    ("dabeli", "Dabeli", "Snack", 120, 185, 4, 28, 6, 2.5, 3),
    ("misal_pav", "Misal Pav", "Snack", 100, 175, 7, 22, 6, 4, 2),
    ("aloo_chaat", "Aloo Chaat", "Snack", 100, 145, 3, 20, 6, 2, 3),

    # ========== SOUTH INDIAN ==========
    ("appam", "Appam", "Grain", 60, 120, 2.5, 22, 2, 0.5, 2),
    ("puttu", "Puttu", "Grain", 100, 165, 3, 30, 3.5, 2, 1),
    ("idiyappam", "Idiyappam (String Hoppers)", "Grain", 60, 110, 2, 22, 1, 0.8, 0),
    ("ada_payasam", "Ada Payasam", "Dessert", 100, 180, 3, 30, 6, 0.5, 18),
    ("avial_kerala", "Aviyal (Kerala)", "Vegetable", 100, 90, 2.5, 8, 5.5, 3, 1),
    ("thoran", "Thoran (Cabbage/Beans)", "Vegetable", 100, 75, 2, 8, 4, 3, 1),
    ("olan", "Olan", "Vegetable", 100, 85, 2, 10, 4, 2, 2),
    ("rasam_pepper", "Pepper Rasam", "Vegetable", 100, 32, 1, 5, 0.8, 0.5, 0.5),

    # ========== SWEETS & DESSERTS ==========
    ("gulab_jamun", "Gulab Jamun (1 piece)", "Dessert", 40, 175, 2.5, 28, 6, 0.2, 20),
    ("jalebi", "Jalebi (2 pieces)", "Dessert", 60, 300, 2, 45, 12, 0, 35),
    ("rasgulla", "Rasgulla (1 piece)", "Dessert", 50, 130, 4, 24, 1.5, 0, 18),
    ("rasmalai", "Rasmalai (1 piece)", "Dessert", 80, 195, 6, 22, 9, 0, 16),
    ("kheer_rice", "Rice Kheer", "Dessert", 100, 140, 3.5, 20, 5, 0.2, 14),
    ("gajar_ka_halwa", "Gajar Ka Halwa", "Dessert", 100, 185, 3, 25, 8, 1.5, 18),
    ("suji_halwa", "Suji Halwa", "Dessert", 100, 200, 3, 28, 9, 0.5, 16),
    ("moong_dal_halwa", "Moong Dal Halwa", "Dessert", 100, 250, 5, 30, 12, 1, 20),
    ("barfi_plain", "Barfi (Plain)", "Dessert", 30, 320, 6, 42, 14, 0.5, 30),
    ("ladoo_besan", "Besan Ladoo (1 piece)", "Dessert", 30, 170, 3, 18, 10, 1, 10),
    ("ladoo_motichoor", "Motichoor Ladoo (1 piece)", "Dessert", 35, 180, 3, 25, 8, 0, 15),
    ("mysore_pak", "Mysore Pak", "Dessert", 30, 210, 3, 22, 13, 0.5, 14),
    ("payasam", "Payasam / Kheer", "Dessert", 100, 145, 3.5, 22, 5, 0.2, 15),
    ("shrikhand", "Shrikhand", "Dessert", 100, 190, 5, 28, 7, 0, 22),
    ("kulfi", "Kulfi (1 stick)", "Dessert", 70, 160, 4, 18, 8, 0, 14),
    ("rabri", "Rabri", "Dessert", 100, 200, 5, 22, 10, 0, 18),

    # ========== DAIRY ==========
    ("paneer", "Paneer", "Dairy", 100, 265, 18, 1.2, 21, 0, 0),
    ("curd_dahi", "Curd / Dahi", "Dairy", 100, 60, 3.1, 4.7, 3.3, 0, 4.7),
    ("buttermilk_chaas", "Chaas (Buttermilk)", "Dairy", 100, 25, 1.5, 2.5, 0.8, 0, 2),
    ("lassi_sweet", "Sweet Lassi", "Dairy", 100, 85, 2.8, 13, 2.5, 0, 11),
    ("lassi_salted", "Salted Lassi", "Dairy", 100, 40, 2.5, 3, 1.5, 0, 2.5),
    ("raita_boondi", "Boondi Raita", "Dairy", 100, 85, 3, 8, 4.5, 0.5, 3),
    ("raita_cucumber", "Cucumber Raita", "Dairy", 100, 55, 2.5, 5, 2.5, 0.5, 3),
    ("ghee", "Ghee (Clarified Butter)", "Fat", 100, 900, 0, 0, 100, 0, 0),
    ("butter", "Butter", "Fat", 100, 717, 0.8, 0.1, 81, 0, 0),
    ("milk_whole", "Milk (Whole, Cow)", "Dairy", 100, 67, 3.2, 4.8, 3.7, 0, 4.8),
    ("milk_buffalo", "Milk (Buffalo)", "Dairy", 100, 97, 3.7, 5.2, 6.5, 0, 5.2),
    ("milk_toned", "Toned Milk", "Dairy", 100, 50, 3, 4.8, 1.5, 0, 4.8),

    # ========== CHUTNEYS & PICKLES ==========
    ("coconut_chutney", "Coconut Chutney", "Condiment", 100, 95, 2, 5, 7.5, 3, 2),
    ("mint_chutney", "Mint Chutney (Pudina)", "Condiment", 100, 30, 1.5, 4, 1, 2, 1),
    ("tamarind_chutney", "Tamarind Chutney", "Condiment", 100, 120, 0.5, 28, 0.5, 2, 22),
    ("mango_pickle_achar", "Mango Pickle (Achar)", "Condiment", 100, 180, 1, 12, 14, 2, 5),
    ("tomato_chutney", "Tomato Chutney", "Condiment", 100, 70, 1.5, 10, 3, 1.5, 5),

    # ========== BEVERAGES ==========
    ("chai_milk_tea", "Chai (Milk Tea)", "Beverage", 150, 50, 1.5, 6, 2, 0, 5),
    ("masala_chai", "Masala Chai", "Beverage", 150, 55, 1.5, 7, 2, 0, 5.5),
    ("filter_coffee", "Filter Coffee (South Indian)", "Beverage", 150, 60, 2, 7, 2.5, 0, 6),
    ("nimbu_pani", "Nimbu Pani (Lemon Water)", "Beverage", 200, 30, 0, 7, 0, 0, 6),
    ("mango_lassi", "Mango Lassi", "Beverage", 200, 110, 3, 18, 3, 0.5, 15),
    ("badam_milk", "Badam Milk", "Beverage", 200, 120, 4, 14, 5.5, 0.5, 10),
    ("thandai", "Thandai", "Beverage", 200, 140, 4, 18, 6, 0.5, 14),
    ("jal_jeera", "Jal Jeera", "Beverage", 200, 20, 0.5, 4, 0.2, 0.5, 2),

    # ========== FRUITS (Common Indian) ==========
    ("mango", "Mango", "Fruit", 100, 60, 0.8, 15, 0.4, 1.6, 14),
    ("banana", "Banana", "Fruit", 100, 89, 1.1, 23, 0.3, 2.6, 12),
    ("papaya", "Papaya", "Fruit", 100, 43, 0.5, 11, 0.3, 1.7, 8),
    ("guava", "Guava", "Fruit", 100, 68, 2.6, 14, 1, 5.4, 9),
    ("pomegranate", "Pomegranate", "Fruit", 100, 83, 1.7, 19, 1.2, 4, 14),
    ("chikoo_sapodilla", "Chikoo (Sapodilla)", "Fruit", 100, 83, 0.4, 20, 1.1, 5.3, 18),
    ("watermelon", "Watermelon", "Fruit", 100, 30, 0.6, 8, 0.2, 0.4, 6),
    ("jackfruit", "Jackfruit", "Fruit", 100, 95, 1.7, 23, 0.6, 1.5, 19),
    ("custard_apple", "Custard Apple (Sitaphal)", "Fruit", 100, 101, 1.7, 25, 0.6, 2.4, 18),
    ("coconut_fresh", "Fresh Coconut", "Fruit", 100, 354, 3.3, 15, 33, 9, 6),

    # ========== VEGETABLES (Raw) ==========
    ("potato", "Potato", "Vegetable", 100, 77, 2, 17, 0.1, 2.2, 0.8),
    ("onion", "Onion", "Vegetable", 100, 40, 1.1, 9.3, 0.1, 1.7, 4.2),
    ("tomato", "Tomato", "Vegetable", 100, 18, 0.9, 3.9, 0.2, 1.2, 2.6),
    ("spinach_palak", "Spinach (Palak)", "Vegetable", 100, 23, 2.9, 3.6, 0.4, 2.2, 0.4),
    ("brinjal_baingan", "Brinjal (Baingan)", "Vegetable", 100, 25, 1, 6, 0.2, 3.4, 3.2),
    ("cauliflower_gobi", "Cauliflower (Gobi)", "Vegetable", 100, 25, 1.9, 5, 0.3, 2, 1.9),
    ("cabbage", "Cabbage", "Vegetable", 100, 25, 1.3, 5.8, 0.1, 2.5, 3.2),
    ("capsicum", "Capsicum (Bell Pepper)", "Vegetable", 100, 20, 0.9, 4.6, 0.2, 1.7, 2.4),
    ("ladies_finger_bhindi", "Ladies Finger (Bhindi/Okra)", "Vegetable", 100, 33, 1.9, 7, 0.2, 3.2, 1.5),
    ("bottle_gourd_lauki", "Bottle Gourd (Lauki)", "Vegetable", 100, 15, 0.6, 3.4, 0.1, 0.5, 2),
    ("bitter_gourd_karela", "Bitter Gourd (Karela)", "Vegetable", 100, 17, 1, 3.7, 0.2, 2.8, 1.5),
    ("drumstick_moringa", "Drumstick (Moringa)", "Vegetable", 100, 37, 2.1, 8.3, 0.2, 3.2, 0),
    ("green_peas", "Green Peas (Matar)", "Vegetable", 100, 81, 5.4, 14, 0.4, 5.7, 5.7),
    ("ridge_gourd_turai", "Ridge Gourd (Turai)", "Vegetable", 100, 18, 1.2, 3.4, 0.2, 1.2, 2),
    ("ash_gourd_petha", "Ash Gourd (Petha)", "Vegetable", 100, 10, 0.3, 2.4, 0.1, 0.5, 1.5),

    # ========== NUTS & DRY FRUITS ==========
    ("almonds_badam", "Almonds (Badam)", "Nut", 100, 576, 21, 22, 49, 12.5, 4),
    ("cashew_kaju", "Cashew (Kaju)", "Nut", 100, 553, 18, 30, 44, 3.3, 6),
    ("peanuts_moongfali", "Peanuts (Moongfali)", "Nut", 100, 567, 26, 16, 49, 8.5, 4),
    ("walnuts_akhrot", "Walnuts (Akhrot)", "Nut", 100, 654, 15, 14, 65, 6.7, 2.6),
    ("pistachios_pista", "Pistachios (Pista)", "Nut", 100, 562, 20, 28, 45, 10, 8),
    ("raisins_kishmish", "Raisins (Kishmish)", "Fruit", 100, 299, 3.1, 79, 0.5, 3.7, 59),
    ("dates_khajoor", "Dates (Khajoor)", "Fruit", 100, 282, 2.5, 75, 0.4, 8, 63),
    ("dried_figs_anjeer", "Dried Figs (Anjeer)", "Fruit", 100, 249, 3.3, 64, 0.9, 9.8, 48),

    # ========== SPECIAL INDIAN DISHES ==========
    ("dahi_vada", "Dahi Vada", "Snack", 100, 145, 5, 18, 5.5, 2, 3),
    ("chaat_papdi", "Papdi Chaat", "Snack", 100, 180, 4, 25, 7, 2, 4),
    ("ragda_pattice", "Ragda Pattice", "Snack", 100, 160, 5, 22, 6, 3, 2),
    ("pav_bhaji_combo", "Pav Bhaji (with Pav)", "Snack", 100, 190, 5, 25, 8, 2.5, 3),
    ("egg_roll", "Egg Roll (Kolkata)", "Snack", 120, 220, 9, 25, 9, 1.5, 2),
    ("chicken_roll_kathi", "Kathi Roll (Chicken)", "Snack", 120, 235, 12, 24, 10, 1, 1.5),
    ("hakka_noodles", "Hakka Noodles", "Grain", 100, 160, 4, 24, 5, 1, 1.5),
    ("chow_mein", "Chow Mein", "Grain", 100, 170, 5, 22, 7, 1.5, 2),
    ("instant_noodles_maggi", "Maggi Noodles (Cooked)", "Grain", 100, 140, 3.5, 19, 5.5, 1, 0.5),
    ("ramen_bowl", "Ramen Bowl", "Grain", 100, 92, 5, 13, 2, 0.5, 1),

    # ========== SPICES & SEASONINGS (per 100g) ==========
    ("turmeric_haldi", "Turmeric (Haldi)", "Spice", 100, 312, 10, 69, 3.3, 22.7, 3.2),
    ("cumin_jeera", "Cumin (Jeera)", "Spice", 100, 375, 18, 44, 22, 10.5, 2.3),
    ("coriander_dhania", "Coriander Seeds (Dhania)", "Spice", 100, 298, 12, 55, 18, 42, 0),
    ("garam_masala", "Garam Masala", "Spice", 100, 350, 12, 45, 15, 15, 2),
    ("red_chili_powder", "Red Chili Powder", "Spice", 100, 282, 12, 50, 6, 34, 8),

    # ========== ADDITIONAL POPULAR DISHES ==========
    ("pani_puri_water", "Pani Puri Water (Jaljeera)", "Condiment", 100, 8, 0.2, 2, 0, 0.5, 1),
    ("tomato_soup", "Tomato Soup", "Vegetable", 100, 45, 1, 7, 1.5, 1, 4),
    ("manchow_soup", "Manchow Soup", "Vegetable", 100, 55, 2, 8, 2, 0.5, 1.5),
    ("sweet_corn_soup", "Sweet Corn Soup", "Vegetable", 100, 50, 2, 9, 1, 1, 2),
    ("thai_curry_green", "Thai Green Curry", "Protein", 100, 120, 8, 6, 8, 1, 2),
    ("schezwan_sauce", "Schezwan Sauce", "Condiment", 100, 150, 2, 20, 7, 2, 12),
]


async def import_indian_foods():
    """Import Indian food database into PostgreSQL"""
    import asyncpg
    from dotenv import load_dotenv

    load_dotenv()

    # Connect
    pool = await asyncpg.create_pool(
        host=os.getenv("DB_HOST", "localhost"),
        port=int(os.getenv("DB_PORT", 5432)),
        user=os.getenv("DB_USER", "postgres"),
        password=os.getenv("DB_PASSWORD"),
        database=os.getenv("DB_DATABASE", "calorie_tracker"),
    )

    print(f"🍛 Importing {len(INDIAN_FOODS)} Indian foods...")

    imported = 0
    skipped = 0

    async with pool.acquire() as conn:
        for food in INDIAN_FOODS:
            name, display_name, category, serving_g, cal, prot, carb, fat, fiber, sugar = food

            # Check if already exists
            existing = await conn.fetchval(
                "SELECT id FROM FoodItems WHERE name = $1 OR display_name = $2",
                name, display_name
            )
            if existing:
                skipped += 1
                continue

            # Insert food item
            food_id = await conn.fetchval("""
                INSERT INTO FoodItems (name, display_name, food_category, data_source, serving_size)
                VALUES ($1, $2, $3, 'IFCT-IndianDB', $4)
                RETURNING id
            """, name, display_name, category, f"{serving_g}g")

            # Insert nutrition values (per serving_size_g)
            nutrients = [
                (1, cal),    # Calories
                (2, prot),   # Protein
                (3, carb),   # Carbohydrates
                (4, fat),    # Fat
                (5, fiber),  # Fiber
                (6, sugar),  # Sugar
            ]
            for nutrient_id, amount in nutrients:
                if amount > 0:
                    await conn.execute("""
                        INSERT INTO FoodNutrientValues (food_item_id, nutrient_id, amount, per_amount_g, data_source)
                        VALUES ($1, $2, $3, $4, 'IFCT-IndianDB')
                        ON CONFLICT DO NOTHING
                    """, food_id, nutrient_id, amount, serving_g)

            imported += 1

    print(f"✅ Imported {imported} Indian foods, skipped {skipped} (already exist)")
    print(f"📊 Total foods in database: {imported + skipped}")

    # Generate embeddings for new foods
    print("🔮 Generating embeddings for Indian foods...")
    await generate_embeddings_for_new_foods(pool)

    await pool.close()


async def generate_embeddings_for_new_foods(pool):
    """Generate text embeddings for foods without embeddings"""
    import google.generativeai as genai

    genai.configure(api_key=os.getenv("GOOGLE_API_KEY"))

    async with pool.acquire() as conn:
        # Find foods without embeddings
        rows = await conn.fetch("""
            SELECT fi.id, fi.name, fi.display_name, fi.food_category
            FROM FoodItems fi
            WHERE fi.name_embedding IS NULL
        """)

        if not rows:
            print("   All foods already have embeddings")
            return

        print(f"   Generating embeddings for {len(rows)} foods...")
        count = 0

        for row in rows:
            text = f"{row['display_name']} {row['food_category']} {row['name']}"
            try:
                result = genai.embed_content(
                    model="models/text-embedding-004",
                    content=text,
                )
                embedding = result['embedding']
                vec = np.array(embedding, dtype=np.float32)

                await conn.execute(
                    "UPDATE FoodItems SET name_embedding = $1 WHERE id = $2",
                    vec, row['id']
                )
                count += 1
                if count % 50 == 0:
                    print(f"   ... {count}/{len(rows)}")
            except Exception as e:
                print(f"   ⚠️ Embedding error for {row['display_name']}: {e}")
                continue

        print(f"   ✅ Generated {count} embeddings")


if __name__ == "__main__":
    asyncio.run(import_indian_foods())
