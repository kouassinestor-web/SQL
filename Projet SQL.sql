--3-Affichez par ordre décroissant d’ancienneté les salariés masculins dont le salaire ne>= 8000
SELECT
    EMPLOYEE_int AS "Numéro d'employé",
    FIRST_NAME + ' ' + LAST_NAME AS "Prénom et Nom de famille",
    -- Calcul de l'Âge en années : utilise DATEDIFF et ajuste si l'anniversaire n'est pas encore passé
    DATEDIFF(year, BIRTH_DATE, '2025-12-15') - 
    CASE 
        WHEN MONTH(BIRTH_DATE) > MONTH('2025-12-15') 
        OR (MONTH(BIRTH_DATE) = MONTH('2025-12-15') AND DAY(BIRTH_DATE) > DAY('2025-12-15'))
        THEN 1 
        ELSE 0 
    END AS "Âge (années)",
    -- Calcul de l'Ancienneté en jours : utilise DATEDIFF
    DATEDIFF(day, HIRE_DATE, '2025-12-15') AS "Ancienneté (jours)"
FROM
    EMPLOYEES
WHERE
    TITLE = 'Mr.'
    AND (SALARY + COALESCE(COMMISSION, 0)) >= 8000
ORDER BY
    "Ancienneté (jours)" DESC;

--4 Exposer les produits répondant aux critères suivants 
    SELECT
    PRODUCT_REF AS "Numéro de produit",
    PRODUCT_NAME AS "Nom du produit",
    SUPPLIER_int AS "Numéro de fournisseur",
    UNITS_ON_ORDER AS "Unités commandées",
    UNIT_PRICE AS "Prix unitaire"
FROM
    PRODUCTS
WHERE
    -- (C1) La quantité est emballée dans une ou plusieurs bouteilles
    QUANTITY LIKE '%bottle%' 
    
    -- (C2) Le troisième caractère du nom du produit est 't' ou 'T'
    -- Utilisation de SUBSTRING pour vérifier le troisième caractère
    AND PRODUCT_NAME LIKE '__[tT]%'
    
    -- (C3) Fourni par les fournisseurs 1, 2 ou 3
    AND SUPPLIER_int IN (1, 2, 3)
    
    -- (C4) Les prix unitaires varient de 70 à 200
    AND UNIT_PRICE BETWEEN 70 AND 200
    
    -- (C5) Les unités commandées sont spécifiées (non nulles)
    AND UNITS_ON_ORDER IS NOT NULL 
    AND UNITS_ON_ORDER > 0
ORDER BY
    PRODUCT_REF;

--5-Affichez les clients résidant dans la même région que le fournisseur 1
SELECT
    C.*
FROM
    CUSTOMERS C
WHERE
    C.COUNTRY = (
        SELECT COUNTRY
        FROM SUPPLIERS
        WHERE SUPPLIER_int = 1
    )
    AND C.CITY = (
        SELECT CITY
        FROM SUPPLIERS
        WHERE SUPPLIER_int = 1
    )
    AND RIGHT(C.POSTAL_CODE, 3) = (
        SELECT RIGHT(S.POSTAL_CODE, 3)
        FROM SUPPLIERS S
        WHERE SUPPLIER_int = 1
    );

--6 - Pour chaque numéro de commande entre 10998 et 11003, faites ce qui suit
SELECT
    OD.ORDER_int AS "Numéro de commande",
    -- Calcul du nouveau taux de remise basé sur le montant total avant remise
    CASE
        WHEN SUM(OD.UNIT_PRICE * OD.QUANTITY) BETWEEN 0 AND 2000 THEN '0 %'
        WHEN SUM(OD.UNIT_PRICE * OD.QUANTITY) BETWEEN 2001 AND 10000 THEN '5 %'
        WHEN SUM(OD.UNIT_PRICE * OD.QUANTITY) BETWEEN 10001 AND 40000 THEN '10 %'
        WHEN SUM(OD.UNIT_PRICE * OD.QUANTITY) BETWEEN 40001 AND 80000 THEN '15 %'
        ELSE '20 %'
    END AS "Nouveau taux d’actualisation",
     --Affichage de la note de demande de taux d'actualisation
    CASE
        WHEN OD.ORDER_int BETWEEN 10000 AND 10999 THEN 'appliquer ancien taux d’escompte'
        ELSE 'appliquer un nouveau taux d’actualisation'
    END AS "Note de demande de taux d’actualisation"
FROM
    ORDER_DETAILS OD
WHERE
    OD.ORDER_int BETWEEN 10998 AND 11003
GROUP BY
    OD.ORDER_int
ORDER BY
    OD.ORDER_int;

---7 Exposez les fournisseurs de produits de boissons
SELECT DISTINCT
    S.SUPPLIER_int AS "Numéro du fournisseur",
    S.COMPANY AS "Entreprise",
    S.ADDRESS AS "Adresse",
    S.PHONE AS "Numéro de téléphone"
FROM
    SUPPLIERS S
INNER JOIN
    PRODUCTS P ON S.SUPPLIER_int = P.SUPPLIER_int
INNER JOIN
    CATEGORIES C ON P.CATEGORY_CODE = C.CATEGORY_CODE
WHERE
    C.CATEGORY_NAME = 'Beverages'
ORDER BY
    S.SUPPLIER_int;

--8 Exposez des clients berlinois qui ont commandé au maximum 1 (0 ou 1) dessert.
SELECT
    C.CUSTOMER_CODE AS "Code Client"
FROM
    CUSTOMERS C
LEFT JOIN
    ORDERS O ON C.CUSTOMER_CODE = O.CUSTOMER_CODE
LEFT JOIN
    ORDER_DETAILS OD ON O.ORDER_int = OD.ORDER_int
LEFT JOIN
    PRODUCTS P ON OD.PRODUCT_REF = P.PRODUCT_REF
WHERE
    C.CITY = 'Berlin'
GROUP BY
    C.CUSTOMER_CODE
HAVING
    -- Compte le nombre de commandes de desserts (Category_Code 3)
    SUM(CASE WHEN P.CATEGORY_CODE = 3 THEN OD.QUANTITY ELSE 0 END) <= 1
ORDER BY
    C.CUSTOMER_CODE;


-- 9- Affichez les clients résidant en France et le nombre total de commandes passées chaque lundi d’avril 1998.
SELECT
    C.CUSTOMER_CODE AS "Numéro de client",
    C.COMPANY AS "Nom de l’entreprise",
    C.PHONE AS "Numéro de téléphone",
    -- COALESCE est nécessaire pour que les clients sans commande affichent 0.00
    COALESCE(SUM(OD.UNIT_PRICE * OD.QUANTITY * (1 - OD.DISCOUNT)), 0) AS "Montant total (€)",
    C.COUNTRY AS "Pays"
FROM
    CUSTOMERS C
LEFT JOIN
    ORDERS O ON C.CUSTOMER_CODE = O.CUSTOMER_CODE
LEFT JOIN
    ORDER_DETAILS OD ON O.ORDER_int = OD.ORDER_int
WHERE
    C.COUNTRY = 'France' -- Critère 1: Clients résidant en France
    AND (
        -- Critère 2: Commandes passées uniquement les lundis d'Avril 1998
        (
            -- Date dans la plage d'Avril 1998
            O.ORDER_DATE >= '1998-04-01' AND O.ORDER_DATE <= '1998-04-30'
            
            -- Vérifie si le jour est Lundi. DATENAME renvoie le nom du jour (par ex. 'Monday' ou 'Lundi' selon la langue)
            -- Pour être universel en SQL Server, utilisons la méthode de calcul du Lundi:
            AND (DATEPART(dw, O.ORDER_DATE) + @@DATEFIRST) % 7 = 2
            
            -- Alternativement, si la langue du serveur est connue (par ex. Français) :
            -- AND DATENAME(dw, O.ORDER_DATE) = 'Lundi'
        )
        OR O.ORDER_int IS NULL -- Conserve les clients français sans commande (LEFT JOIN)
    )
GROUP BY
    C.CUSTOMER_CODE, C.COMPANY, C.PHONE, C.COUNTRY
ORDER BY
    "Montant total (€)" DESC;

--10 - Afficher les clients qui ont commandé tous les produits.
SELECT
    C.CUSTOMER_CODE AS "Code Client",
    C.COMPANY AS "Nom de l’entreprise",
    C.PHONE AS "Numéro de téléphone"
FROM
    CUSTOMERS C
JOIN
    ORDERS O ON C.CUSTOMER_CODE = O.CUSTOMER_CODE
JOIN
    ORDER_DETAILS OD ON O.ORDER_int = OD.ORDER_int
GROUP BY
    C.CUSTOMER_CODE, C.COMPANY, C.PHONE
HAVING
    -- Le nombre de produits DISTINCTS commandés par le client
    COUNT(DISTINCT OD.PRODUCT_REF) = 
    (
        -- Sous-requête : le nombre total de produits dans la base de données
        SELECT COUNT(PRODUCT_REF) FROM PRODUCTS
    )
ORDER BY
    C.CUSTOMER_CODE;

--11-Affichez pour chaque client français le nombre de commandes qu’il a passées.
SELECT
    C.CUSTOMER_CODE AS "Code Client",
    COUNT(O.ORDER_int) AS "Nombre de commandes"
FROM
    CUSTOMERS C
-- Joindre les clients aux commandes
JOIN
    ORDERS O ON C.CUSTOMER_CODE = O.CUSTOMER_CODE
WHERE
    -- Filtrer uniquement les clients résidant en France
    C.COUNTRY = 'France'
GROUP BY
    C.CUSTOMER_CODE
ORDER BY
    "Nombre de commandes" DESC;

--12- Affichez le nombre de commandes passées en 1996, le nombre de commandes passées en 1997
SELECT
    -- Nombre total de commandes passées en 1996
    SUM(CASE WHEN YEAR(ORDER_DATE) = 1996 THEN 1 ELSE 0 END) AS "Commandes en 1996",
    
    -- Nombre total de commandes passées en 1997
    SUM(CASE WHEN YEAR(ORDER_DATE) = 1997 THEN 1 ELSE 0 END) AS "Commandes en 1997",
    
    -- Calcul de la différence (Commandes 1997 - Commandes 1996)
    SUM(CASE WHEN YEAR(ORDER_DATE) = 1997 THEN 1 ELSE 0 END) -
    SUM(CASE WHEN YEAR(ORDER_DATE) = 1996 THEN 1 ELSE 0 END) AS "Différence"
FROM
    ORDERS
WHERE
    -- On filtre uniquement sur les années 1996 et 1997 pour des raisons de performance
    YEAR(ORDER_DATE) IN (1996, 1997);