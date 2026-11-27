# (en wikipedia title, governorate id, category)
P = """
Egyptian Museum|cairo|museum
Cairo Citadel|cairo|historic
Khan el-Khalili|cairo|market
Al-Muizz Street|cairo|historic
Coptic Cairo|cairo|religious
Al-Azhar Mosque|cairo|religious
Mosque of Ibn Tulun|cairo|religious
Mosque-Madrasa of Sultan Hassan|cairo|religious
Hanging Church|cairo|religious
Cairo Tower|cairo|landmark
Al-Azhar Park|cairo|entertainment
Museum of Islamic Art, Cairo|cairo|museum
National Museum of Egyptian Civilization|cairo|museum
Baron Empain Palace|cairo|historic
Gayer-Anderson Museum|cairo|museum
Bab Zuweila|cairo|historic
Coptic Museum|cairo|museum
Cairo Opera House|cairo|culture
Al-Hakim Mosque|cairo|religious
Giza pyramid complex|giza|historic
Great Sphinx of Giza|giza|historic
Great Pyramid of Giza|giza|historic
Pyramid of Khafre|giza|historic
Grand Egyptian Museum|giza|museum
Saqqara|giza|historic
Pyramid of Djoser|giza|historic
Dahshur|giza|historic
Memphis, Egypt|giza|historic
Giza|giza|city
Bibliotheca Alexandrina|alexandria|culture
Citadel of Qaitbay|alexandria|historic
Montaza Palace|alexandria|historic
Pompey's Pillar|alexandria|historic
Kom el Dikka|alexandria|historic
Alexandria National Museum|alexandria|museum
Stanley Bridge|alexandria|landmark
Abu al-Abbas al-Mursi Mosque|alexandria|religious
Catacombs of Kom El Shoqafa|alexandria|historic
Lighthouse of Alexandria|alexandria|historic
Greco-Roman Museum|alexandria|museum
Royal Jewelry Museum|alexandria|museum
Alexandria|alexandria|city
Karnak|luxor|historic
Luxor Temple|luxor|historic
Valley of the Kings|luxor|historic
Mortuary Temple of Hatshepsut|luxor|historic
Colossi of Memnon|luxor|historic
Valley of the Queens|luxor|historic
Luxor Museum|luxor|museum
Ramesseum|luxor|historic
Medinet Habu (temple)|luxor|historic
Deir el-Medina|luxor|historic
KV62|luxor|historic
Luxor|luxor|city
Philae|aswan|historic
Abu Simbel temples|aswan|historic
Nubian Museum|aswan|museum
Aswan High Dam|aswan|landmark
Elephantine|aswan|historic
Unfinished obelisk|aswan|historic
Kom Ombo Temple|aswan|historic
Lake Nasser|aswan|nature
Kitchener's Island|aswan|nature
Mausoleum of Aga Khan|aswan|historic
Aswan|aswan|city
Dendera Temple complex|qena|historic
Qena|qena|city
Abydos, Egypt|sohag|historic
White Monastery|sohag|religious
Sohag|sohag|city
Asyut|asyut|city
Deir al-Muharraq|asyut|religious
Tuna el-Gebel|minya|historic
Beni Hasan|minya|historic
Amarna|minya|historic
Minya, Egypt|minya|city
Meidum|beni-suef|historic
Beni Suef|beni-suef|city
Wadi El Rayan|faiyum|nature
Lake Qarun|faiyum|nature
Wadi Al-Hitan|faiyum|nature
Karanis|faiyum|historic
Faiyum|faiyum|city
Hurghada|red-sea|resort
Marsa Alam|red-sea|resort
El Gouna|red-sea|resort
Saint Anthony's Monastery|red-sea|religious
Monastery of Saint Paul the Anchorite|red-sea|religious
Giftun Islands|red-sea|beach
Safaga|red-sea|resort
Sharm El Sheikh|south-sinai|resort
Dahab|south-sinai|resort
Ras Muhammad National Park|south-sinai|nature
Saint Catherine's Monastery|south-sinai|religious
Mount Sinai|south-sinai|religious
Blue Hole (Red Sea)|south-sinai|nature
Nuweiba|south-sinai|resort
Taba, Egypt|south-sinai|resort
Tiran Island|south-sinai|beach
El Arish|north-sinai|city
Pelusium|north-sinai|historic
Lake Bardawil|north-sinai|nature
White Desert National Park|new-valley|nature
Black Desert (Egypt)|new-valley|nature
Kharga Oasis|new-valley|nature
Dakhla Oasis|new-valley|nature
Farafra|new-valley|nature
Bagawat|new-valley|historic
Siwa Oasis|matrouh|nature
Mersa Matruh|matrouh|beach
El Alamein|matrouh|historic
Temple of the Oracle (Siwa)|matrouh|historic
Rosetta|beheira|historic
Wadi El Natrun|beheira|religious
Monastery of Saint Macarius the Great|beheira|religious
Damanhur|beheira|city
Lake Burullus|kafr-el-sheikh|nature
Sais, Egypt|kafr-el-sheikh|historic
Kafr El Sheikh|kafr-el-sheikh|city
Tanta|gharbia|city
Mosque of Sayyid al-Badawi|gharbia|religious
Shibin El Kom|monufia|city
Mansoura, Egypt|dakahlia|city
Damietta|damietta|city
Ras El Bar|damietta|beach
Port Said|port-said|city
Port Said Lighthouse|port-said|landmark
Suez Canal|port-said|landmark
Ismailia|ismailia|city
Lake Timsah|ismailia|nature
Suez|suez|city
Ain Sokhna|suez|resort
Tanis|sharqia|historic
Bubastis|sharqia|historic
Zagazig|sharqia|city
Banha|qalyubia|city
Delta Barrage|qalyubia|landmark
"""
PLACES=[tuple(l.split('|')) for l in P.strip().splitlines()]
