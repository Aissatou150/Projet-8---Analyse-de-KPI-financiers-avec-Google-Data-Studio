
-- ENTRAÎNEMENT DU MODÈLE BOOSTED_TREE AVEC PONDÉRATION AUTOMATIQUE
-------------------------------------------------------------------
CREATE OR REPLACE MODEL `mon-projet-netflix-123456.financial_data.modele_scoring_pme_v1`
OPTIONS(
  model_type='BOOSTED_TREE_CLASSIFIER',
  input_label_cols=['categorie_sante'],
  AUTO_CLASS_WEIGHTS=TRUE,
  data_split_method='AUTO_SPLIT'
) AS
SELECT
  -- Sélection des KPIs bruts comme FEATURES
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
  
  categorie_sante -- La variable à prédire
FROM
  `mon-projet-netflix-123456.financial_data.entreprises_scores_train2`
WHERE
  -- Entraînement sur 2005 à 2023. Les données de 2024 et 2025 sont réservées pour le test final.
  date_cloture_exercice < '2024-01-01'


-- 1. ÉVALUATION DE LA PERFORMANCE GLOBALE ET PAR CLASSE
-------------------------------------------------------
SELECT
  *
FROM
  ML.EVALUATE(MODEL `mon-projet-netflix-123456.financial_data.modele_scoring_pme_v1`)


-- 2. IMPORTANCE DES FACTEURS (Quels KPIs sont les plus prédictifs ?)
--------------------------------------------------------------------
SELECT
    *
FROM
    ML.FEATURE_IMPORTANCE(MODEL `mon-projet-netflix-123456.financial_data.modele_scoring_pme_v1`)


-- ÉTAPE 1 : SCORING DES NOUVELLES DONNÉES (> 2024-01-01)
---------------------------------------------------------
CREATE OR REPLACE TABLE `mon-projet-netflix-123456.financial_data.entreprises_predictions_futur` AS
SELECT
  t1.siren,
  t1.denomination, -- Ajout de la dénomination pour la démo
  t1.date_cloture_exercice,
  t1.categorie_sante AS categorie_sante_reelle, -- Score manuel (pour comparaison)
  predicted_categorie_sante AS categorie_sante_predite, -- Score prédit par le ML
  
  -- Utile pour l'analyse : donne la probabilité que le modèle soit sûr de lui
  predicted_categorie_sante_probs 
  
FROM
  ML.PREDICT(MODEL `mon-projet-netflix-123456.financial_data.modele_scoring_pme_v1`,
    (
      SELECT
        -- Il est CRUCIAL de sélectionner EXACTEMENT les 12 mêmes FEATURES que pour l'entraînement !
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
        
        -- Sélectionnez également la clé de jointure pour relier les prédictions
        siren, 
        date_cloture_exercice 
      FROM
        `mon-projet-netflix-123456.financial_data.entreprises_scores_train`
      WHERE
        -- Sélectionne uniquement les données qui n'ont PAS été utilisées pour l'entraînement (le futur)
        date_cloture_exercice >= '2024-01-01'
    )
  ) AS t2 -- La table de prédictions du modèle
JOIN
  `mon-projet-netflix-123456.financial_data.entreprises_scores_train` AS t1 -- La table source pour récupérer les infos
ON 
  t1.siren = t2.siren 
  AND t1.date_cloture_exercice = t2.date_cloture_exercice