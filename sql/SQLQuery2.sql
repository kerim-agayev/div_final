-- Sorğu 1 — Kredit skoruna görə ümumi profil
-- Sual: Hər kredit skoru qrupunda neçə müştəri var və ortalama borcu nə qədərdir?


SELECT 
    Credit_Score,
    COUNT(*) AS musteri_sayi,
    ROUND(AVG(Outstanding_Debt), 2) AS ort_borc,
    ROUND(AVG(Annual_Income), 2) AS ort_gelir,
    ROUND(AVG(Delay_from_due_date), 2) AS ort_gecikmə
FROM train_6
GROUP BY Credit_Score
ORDER BY musteri_sayi DESC;
-- Şərh: Poor qrupundakı müştərilərin ortalama borcu Goodç Standard qrupuna nisbətən nə qədər yüksəkdir —

--Sorğu 2 — Peşəyə görə gecikmiş ödəniş
-- Sual: Hansı peşə sahibləri ödənişlərini daha çox gecikdirir?
SELECT 
    Occupation,
    COUNT(*) AS musteri_sayi,
    ROUND(AVG(Delay_from_due_date), 2) AS ort_gecikme_gun,
    ROUND(AVG(Num_of_Delayed_Payment), 2) AS ort_gecikmis_odenis_sayi
FROM train_6
WHERE Occupation != 'Unknown'
GROUP BY Occupation
HAVING COUNT(*) >= 5
ORDER BY ort_gecikme_gun DESC;
-- Şərh: Gecikmə günü ən yüksək peşə qrupları bankın kredit siyasətini dəyişdirməyi düşünəcəyi seqmentlərdir.


-- Sorğu 3 — Gəlir qrupuna görə risk seqmentasiyası 
-- Sual: Aşağı gəlirli müştərilər daha çox Poor kredit skoruna sahibdirmi?
SELECT 
    CASE 
        WHEN Annual_Income < 30000 THEN 'Aşağı Gəlir'
        WHEN Annual_Income < 80000 THEN 'Orta Gəlir'
        ELSE 'Yüksək Gəlir'
    END AS gelir_qrupu,
    Credit_Score,
    COUNT(*) AS sayi,
    ROUND(AVG(Outstanding_Debt), 2) AS ort_borc
FROM train_6
WHERE Annual_Income IS NOT NULL
GROUP BY 
    CASE 
        WHEN Annual_Income < 30000 THEN 'Aşağı Gəlir'
        WHEN Annual_Income < 80000 THEN 'Orta Gəlir'
        ELSE 'Yüksək Gəlir'
    END,
    Credit_Score
ORDER BY gelir_qrupu, sayi DESC;
-- Şərh: Gəlir ilə kredit riski arasındakı əlaqəni müəyyən edir. 
--Aşağı gəlir qrupunda Poor nisbəti yüksəkdirsə — bu müştərilərə daha ciddi kredit qiymətləndirməsi lazımdır.




-- Sorğu 4 — Çox kredit sorğusu edən müştərilər 
-- Sual: 5 və daha çox kredit sorğusu edən müştərilərin kredit profili necədir?
SELECT 
    Customer_ID,
    COUNT(*) AS ay_sayi,
    MAX(Num_Credit_Inquiries) AS max_sorgu,
    MAX(Credit_Score) AS kredit_skoru,
    ROUND(AVG(Outstanding_Debt), 2) AS ort_borc
FROM train_6
GROUP BY Customer_ID
HAVING MAX(Num_Credit_Inquiries) >= 5
ORDER BY max_sorgu DESC;
-- Şərh: Çox kredit sorğusu edən müştərilər maliyyə çətinliyi yaşaya bilər — bu siqnal banklar tərəfindən risk göstəricisi kimi istifadə edilir.




-- Sorğu 5 — Ortalama borcu aşan müştərilər 
-- Sual: Ümumi ortalama borcu aşan müştərilər kimdir və kredit skoru nədir?
SELECT 
    Customer_ID,
    Occupation,
    Credit_Score,
    ROUND(Outstanding_Debt, 2) AS borc,
    ROUND((SELECT AVG(Outstanding_Debt) FROM train_6), 2) AS umumi_ort_borc
FROM train_6
WHERE Outstanding_Debt > (
    SELECT AVG(Outstanding_Debt) FROM train_6
)
ORDER BY Outstanding_Debt DESC;
-- Şərh: Bu müştərilər portfelin yüksək risk hissəsini təşkil edir. Onların kredit skoru dağılımı bankın risk konsentrasiyasını göstərir.




-- Sorğu 6 — Ödəniş davranışına görə risk etiketi 
-- Sual: Müxtəlif ödəniş davranışlarının kredit riski ilə əlaqəsi nədir?
SELECT 
    Payment_Behaviour,
    CASE
        WHEN Payment_Behaviour LIKE 'High_spent%' THEN 'Yüksək Xərcləyən'
        WHEN Payment_Behaviour LIKE 'Low_spent%'  THEN 'Aşağı Xərcləyən'
        ELSE 'Naməlum'
    END AS xercləmə_tipi,
    Credit_Score,
    COUNT(*) AS sayi,
    ROUND(AVG(Outstanding_Debt), 2) AS ort_borc,
    ROUND(AVG(Delay_from_due_date), 2) AS ort_gecikme
FROM train_6
WHERE Payment_Behaviour IS NOT NULL
GROUP BY Payment_Behaviour, CASE
        WHEN Payment_Behaviour LIKE 'High_spent%' THEN 'Yüksək Xərcləyən'
        WHEN Payment_Behaviour LIKE 'Low_spent%'  THEN 'Aşağı Xərcləyən'
        ELSE 'Naməlum'
    END, Credit_Score  
ORDER BY ort_borc DESC;



-- Şərh: Low_spent_Small_value_payments davranışı — çox xərcləyib az ödəyən — Poor skoru ilə ən güclü əlaqəlidir.








-- Sorğu 7 — Aylar üzrə kredit skoru trendi
-- Sual: Yanvardan Avqusta kimi Poor kredit skoru olan müştərilərin sayı artıbmı?
SELECT 
    Month_Number,
    Month,
    COUNT(*) AS umumi_musteri,
    SUM(CASE WHEN Credit_Score = 'Poor'     THEN 1 ELSE 0 END) AS poor_sayi,
    SUM(CASE WHEN Credit_Score = 'Standard' THEN 1 ELSE 0 END) AS standard_sayi,
    SUM(CASE WHEN Credit_Score = 'Good'     THEN 1 ELSE 0 END) AS good_sayi,
    ROUND(
        100.0 * SUM(CASE WHEN Credit_Score = 'Poor' THEN 1 ELSE 0 END) / COUNT(*), 1
    ) AS poor_faizi
FROM train_6
GROUP BY Month_Number, Month
ORDER BY Month_Number;
-- Şərh: Poor faizinin aylara görə artması kredit riskinin pisləşdiyini göstərir — bu trend bankın erkən xəbərdarlıq sistemi üçün vacib siqnaldır.









-- Sorğu 8 — Kredit kartı sayı ilə faiz dərəcəsi əlaqəsi
-- Sual: Çox kredit kartı olan müştərilər daha yüksək faiz dərəcəsi ilə üzləşirmi?
SELECT 
    CASE
        WHEN Num_Credit_Card <= 2 THEN '1-2 kart'
        WHEN Num_Credit_Card <= 5 THEN '3-5 kart'
        ELSE '6+ kart'
    END AS kart_qrupu,
    COUNT(*) AS musteri_sayi,
    ROUND(AVG(Interest_Rate), 2) AS ort_faiz,
    ROUND(AVG(Outstanding_Debt), 2) AS ort_borc,
    ROUND(AVG(Credit_Utilization_Ratio), 2) AS ort_istifade_nisbeti
FROM train_6
GROUP BY 
    CASE
        WHEN Num_Credit_Card <= 2 THEN '1-2 kart'
        WHEN Num_Credit_Card <= 5 THEN '3-5 kart'
        ELSE '6+ kart'
    END
ORDER BY ort_faiz DESC;
-- Şərh: Kart sayı artdıqca faiz dərəcəsi yüksəlirsə — bu müştərilərin daha riskli profildə qiymətləndirildiyi deməkdir.

-- Sorğu 9 — Hər peşədə ən yüksək borcu olan müştəri 
-- Sual: Hər peşə qrupunun ən çox borcu olan müştərisi kimdir?
SELECT 
    cd.Customer_ID,
    cd.Occupation,
    cd.Credit_Score,
    cd.Outstanding_Debt,
    cd.Month
FROM train_6 cd
WHERE cd.Outstanding_Debt = (
    SELECT MAX(Outstanding_Debt)
    FROM train_6 cd2
    WHERE cd2.Occupation = cd.Occupation
)
ORDER BY cd.Outstanding_Debt DESC;
-- Şərh: Hər peşə qrupunun "ən riskli" müştərisi — bank bu profillərə fərdi kredit limiti tətbiq edə bilər.






-- Sorğu 10 — ABC Seqmenti — borc payına görə 
-- Sual: Müştərilərin neçə faizi ümumi borcun 70%-ni daşıyır? (ABC analizi)
WITH BorcSiralama AS (
    SELECT 
        Customer_ID,
        Credit_Score,
        ROUND(AVG(Outstanding_Debt), 2) AS ort_borc
    FROM train_6
    GROUP BY Customer_ID, Credit_Score
),
Kumulativ AS (
    SELECT 
        Customer_ID,
        Credit_Score,
        ort_borc,
        SUM(ort_borc) OVER (ORDER BY ort_borc DESC) AS kumulativ_borc,
        SUM(ort_borc) OVER () AS umumi_borc
    FROM BorcSiralama
)
SELECT 
    Customer_ID,
    Credit_Score,
    ort_borc,
    ROUND(100.0 * kumulativ_borc / umumi_borc, 2) AS kumulativ_faiz,
    CASE
        WHEN kumulativ_borc / umumi_borc <= 0.70 THEN 'A — Yüksək Risk'
        WHEN kumulativ_borc / umumi_borc <= 0.90 THEN 'B — Orta Risk'
        ELSE 'C — Aşağı Risk'
    END AS abc_seqmenti
FROM Kumulativ
ORDER BY ort_borc DESC;
-- Şərh: A seqmentindəki az sayda müştəri borcun böyük hissəsini daşıyır — banka ən çox diqqət bu qrupa verilməlidir.





-- Sorğu 11 — Hər müştərinin ən yüksək borc ayı 
-- Sual: Hər müştərinin hansı ayda borcu ən yüksək olub?
WITH SiralanmisData AS (
    SELECT 
        Customer_ID,
        Month,
        Outstanding_Debt,
        Credit_Score,
        ROW_NUMBER() OVER (
            PARTITION BY Customer_ID 
            ORDER BY Outstanding_Debt DESC
        ) AS sira
    FROM train_6
)
SELECT 
    Customer_ID,
    Month AS en_yuksk_borc_ayi,
    Outstanding_Debt,
    Credit_Score
FROM SiralanmisData
WHERE sira = 1
ORDER BY Outstanding_Debt DESC;
-- Şərh: Müştərinin ən ağır maliyyə yükü olan ayı müəyyən edir — bu sezon analizi üçün vacibdir.

-- Sorğu 12 — Hər peşədə kredit skoru payı 
-- Sual: Hər peşə daxilində Good/Standard/Poor payları nə qədərdir?
SELECT DISTINCT
    Occupation,
    Credit_Score,
    COUNT(*) OVER (PARTITION BY Occupation, Credit_Score) AS qrup_sayi,
    COUNT(*) OVER (PARTITION BY Occupation) AS pese_umumi,
    ROUND(
        100.0 * COUNT(*) OVER (PARTITION BY Occupation, Credit_Score) 
              / COUNT(*) OVER (PARTITION BY Occupation), 1
    ) AS faiz
FROM train_6
WHERE Occupation != 'Unknown'
ORDER BY Occupation, faiz DESC;
-- Şərh: Hər peşə üzrə Poor faizi 30%-i aşırsa — o peşə qrupu üçün kredit şərtlərinin yenidən nəzərdən keçirilməsi tövsiyə olunur.































































