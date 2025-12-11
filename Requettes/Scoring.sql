
-- ÉTAPE 1 : Création de la table de scoring (avec filtres assouplis et pondérations corrigées)
-----------------------------------------------------------------------------------------
CREATE OR REPLACE TABLE `mon-projet-netflix-123456.financial_data.entreprises_scores_train2` AS

WITH scores_piliers AS (
  SELECT 
    siren,
    denomination,
    date_cloture_exercice,

    -- ============================================
    -- NOUVEAU : AJOUT DES COLONNES DESCRIPTIVES POUR LOOKER STUDIO
    type_bilan,
    Marge_brute,
    EBE,
    EBIT,
    Poids_BFR_exploitation_sur_CA_jours,
    Couverture_des_interets,
    chiffre_d_affaires,
   
    
    -- ============================================
    -- FEATURES BRUTES (pour le ML)
    -- ============================================
    Marge_EBE,
    Marge_nette,
    CAF_sur_CA,
    Resultat_courant_avant_impots_sur_CA,
    Taux_d_endettement,
    Autonomie_financiere,
    Capacite_de_remboursement,
    Ratio_de_liquidite,
    Poids_BFR_exploitation_sur_CA,
    Rotation_des_stocks_jours,
    Credit_clients_Jours,
    Credit_fournisseurs_Jours,
    
    -- ============================================
    -- PILIER 1 : PROFITABILITÉ (25% du score final)
    -- Correction des pondérations internes (somme = 1)
    -- ============================================
    CAST(
      (
        -- Marge EBE (33%)
        CASE 
          WHEN Marge_EBE >= 65.03 THEN 100
          WHEN Marge_EBE >= 16.891 THEN 75 
          WHEN Marge_EBE >= 6.835 THEN 50
          WHEN Marge_EBE >= 1.377 THEN 25
          ELSE 10
        END * 0.33 +
        
        -- Marge Nette (33%)
        CASE 
          WHEN Marge_nette >= 40.43 THEN 100
          WHEN Marge_nette >= 10.42 THEN 75
          WHEN Marge_nette >= 3.69 THEN 50
          WHEN Marge_nette >= 0.26 THEN 25
          ELSE 10
        END * 0.33 +
        
        -- CAF sur CA (17%)
        CASE 
          WHEN CAF_sur_CA >= 57.37 THEN 100
          WHEN CAF_sur_CA >= 15.14 THEN 75
          WHEN CAF_sur_CA >= 6.13 THEN 50
          WHEN CAF_sur_CA >= 1.53 THEN 25
          ELSE 10
        END * 0.17 +
        
        -- Résultat courant / CA (17%)
        CASE 
          WHEN Resultat_courant_avant_impots_sur_CA >= 44.10 THEN 100
          WHEN Resultat_courant_avant_impots_sur_CA >= 12.06 THEN 75
          WHEN Resultat_courant_avant_impots_sur_CA >= 4.19 THEN 50
          WHEN Resultat_courant_avant_impots_sur_CA >= 0.08 THEN 25
          ELSE 10
        END * 0.17
      ) AS FLOAT64
    ) AS score_profitabilite,
    
    -- ============================================
    -- PILIER 2 : SOLVABILITÉ (30% du score final)
    -- Pas de correction, les poids sont corrects (0.4 + 0.4 + 0.2 = 1)
    -- ============================================
    CAST(
      (
        -- Autonomie financière (40%)
        CASE 
          WHEN Autonomie_financiere >= 89.23 THEN 100 
          WHEN Autonomie_financiere >= 61.11 THEN 75
          WHEN Autonomie_financiere >= 37.43 THEN 50
          WHEN Autonomie_financiere >= 15.70 THEN 25
          ELSE 10
        END * 0.4 +
        
        -- Taux d'endettement (40%) - INVERSÉ
        CASE 
          WHEN Taux_d_endettement <= 1.84 THEN 100
          WHEN Taux_d_endettement <= 22.38 THEN 75
          WHEN Taux_d_endettement <= 79.76 THEN 50
          WHEN Taux_d_endettement <= 281.49 THEN 25
          ELSE 10
        END * 0.4 +
        
        -- Capacité de remboursement (20%) - INVERSÉ
        CASE 
          WHEN Capacite_de_remboursement <= 0.72 THEN 100
          WHEN Capacite_de_remboursement <= 3.17 THEN 75
          WHEN Capacite_de_remboursement <= 15.39 THEN 50
          ELSE 25
        END * 0.2
      ) AS FLOAT64
    ) AS score_solvabilite,
    
    -- ============================================
    -- PILIER 3 : LIQUIDITÉ (25% du score final)
    -- Pas de correction, les poids sont corrects (0.6 + 0.4 = 1)
    -- ============================================
    CAST(
      (
        -- Ratio de liquidité (60%)
        CASE 
          WHEN Ratio_de_liquidite >= 9.43 THEN 100
          WHEN Ratio_de_liquidite >= 7.15 THEN 75
          WHEN Ratio_de_liquidite >= 4.31 THEN 50
          WHEN Ratio_de_liquidite >= 1.65 THEN 25
          ELSE 10
        END * 0.6 +
        
        -- BFR / CA (40%) - INVERSÉ
        CASE 
          WHEN Poids_BFR_exploitation_sur_CA <= -2.81 THEN 100
          WHEN Poids_BFR_exploitation_sur_CA <= 9.92 THEN 75
          WHEN Poids_BFR_exploitation_sur_CA <= 26.67 THEN 50
          WHEN Poids_BFR_exploitation_sur_CA <= 79.86 THEN 25
          ELSE 10
        END * 0.4
      ) AS FLOAT64
    ) AS score_liquidite,
    
    -- ============================================
    -- PILIER 4 : EFFICACITÉ (20% du score final)
    -- Pas de correction, les poids sont corrects (0.33 + 0.33 + 0.34 = 1)
    -- ============================================
    CAST(
      (
        -- Rotation des stocks (33%) - INVERSÉ
        CASE 
          WHEN Rotation_des_stocks_jours <= 1.25 THEN 100
          WHEN Rotation_des_stocks_jours <= 21.29 THEN 75
          WHEN Rotation_des_stocks_jours <= 108.61 THEN 50
          ELSE 25
        END * 0.33 +
        
        -- Crédit clients (33%) - INVERSÉ
        CASE 
          WHEN Credit_clients_Jours <= 1.45 THEN 100
          WHEN Credit_clients_Jours <= 29.87 THEN 75
          WHEN Credit_clients_Jours <= 69.15 THEN 50
          WHEN Credit_clients_Jours <= 170.38 THEN 25
          ELSE 10
        END * 0.33 +
        
        -- Crédit fournisseurs (34%) - Plus = mieux
        CASE 
          WHEN Credit_fournisseurs_Jours >= 181.47 THEN 100
          WHEN Credit_fournisseurs_Jours >= 75.10 THEN 75
          WHEN Credit_fournisseurs_Jours >= 42.95 THEN 50
          WHEN Credit_fournisseurs_Jours >= 21.18 THEN 25
          ELSE 10
        END * 0.34
      ) AS FLOAT64
    ) AS score_efficacite
    
  FROM `mon-projet-netflix-123456.financial_data.entreprises_publiques_final`
  
  -- ============================================
  -- FILTRES ASSOUPLIS (Pour ne pas perdre les données valides)
  -- Nous utilisons des bornes très larges pour ne retirer que l'impossible.
  -- ============================================
  WHERE 
    -- Marges : On garde la plupart des cas, même extrêmes
    Marge_EBE BETWEEN -1000 AND 2000
    AND Marge_nette BETWEEN -1000 AND 2000
    
    -- Endettement/Autonomie : On donne de la marge aux cas de fonds propres négatifs
    AND Taux_d_endettement BETWEEN -1000 AND 2000 
    AND Autonomie_financiere BETWEEN -200 AND 200 
    
    -- Liquidité : Assouplissement majeur pour ne pas exclure les cas extrêmes
    AND Ratio_de_liquidite BETWEEN 0 AND 1000 
    
    -- Cycles de gestion : 3 ans de cycle est une limite haute raisonnable
    AND Rotation_des_stocks_jours BETWEEN 0 AND 1095
    AND Credit_clients_Jours BETWEEN 0 AND 1095
    AND Credit_fournisseurs_Jours BETWEEN 0 AND 1095
    
    -- Exclure les lignes où un KPI critique est NULL (s'ils n'ont pas été imputés)
    AND Marge_EBE IS NOT NULL
    AND Taux_d_endettement IS NOT NULL
    AND Ratio_de_liquidite IS NOT NULL
    -- Ajoutez ici IS NOT NULL pour tous les KPIs utilisés
)

SELECT 
  *,
  -- ============================================
  -- SCORE FINAL (moyenne pondérée)
  -- ============================================
  (score_profitabilite * 0.25 + 
   score_solvabilite * 0.30 + 
   score_liquidite * 0.25 + 
   score_efficacite * 0.20) AS score_final,
  
  -- ============================================
  -- CATÉGORIE DE SANTÉ (variable cible pour ML - Multi-Classes)
  -- Les seuils sont basés sur le score final (0-100)
  -- ============================================
  CASE 
    WHEN (score_profitabilite * 0.25 + score_solvabilite * 0.30 + 
          score_liquidite * 0.25 + score_efficacite * 0.20) >= 80 THEN 'Excellent' -- Montée du seuil pour Excellent
    WHEN (score_profitabilite * 0.25 + score_solvabilite * 0.30 + 
          score_liquidite * 0.25 + score_efficacite * 0.20) >= 65 THEN 'Bon'      -- Montée du seuil pour Bon
    WHEN (score_profitabilite * 0.25 + score_solvabilite * 0.30 + 
          score_liquidite * 0.25 + score_efficacite * 0.20) >= 50 THEN 'Moyen'    -- Montée du seuil pour Moyen (Médiane)
    WHEN (score_profitabilite * 0.25 + score_solvabilite * 0.30 + 
          score_liquidite * 0.25 + score_efficacite * 0.20) >= 30 THEN 'Fragile'
    ELSE 'Critique'
  END AS categorie_sante

FROM scores_piliers;




-- VÉRIFICATION DE LA DISTRIBUTION DE LA VARIABLE CIBLE
------------------------------------------------------
SELECT 
  categorie_sante,
  COUNT(*) as nb_entreprises,
  ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) as pourcentage,
  ROUND(AVG(score_final), 2) as score_moyen
FROM `mon-projet-netflix-123456.financial_data.entreprises_scores_train2`
GROUP BY categorie_sante
ORDER BY score_moyen DESC;

--------- Ajout de année 
ALTER TABLE `mon-projet-netflix-123456.financial_data.entreprises_scores_train2`
ADD COLUMN annee_cloture INT64;

UPDATE `mon-projet-netflix-123456.financial_data.entreprises_scores_train2`
SET annee_cloture = CAST(SUBSTR(date_cloture_exercice, 1, 4) AS INT64)
WHERE TRUE;

-- verif 
SELECT 
  siren,
  denomination,
  chiffre_d_affaires,
  date_cloture_exercice
FROM `mon-projet-netflix-123456.financial_data.entreprises_scores_train2`
WHERE 
  chiffre_d_affaires > 100000000000  -- > 100 milliards
  OR chiffre_d_affaires <= 0
  OR chiffre_d_affaires IS NULL
ORDER BY chiffre_d_affaires DESC
LIMIT 1000;


