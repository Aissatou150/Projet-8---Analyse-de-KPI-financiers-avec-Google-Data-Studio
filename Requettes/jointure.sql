-- Créer une table externe où TOUT est en STRING
CREATE OR REPLACE EXTERNAL TABLE `mon-projet-netflix-123456.financial_data.sirene_external`
OPTIONS (
  format = 'CSV',
  uris = ['gs://mon-projet-netflix-temp/sirene/StockUniteLegale_utf8.csv'],
  skip_leading_rows = 1,
  allow_jagged_rows = TRUE,
  allow_quoted_newlines = TRUE
);

-- Ensuite créer la table filtrée directement
CREATE OR REPLACE TABLE `mon-projet-netflix-123456.financial_data.sirene_secteurs` AS
SELECT 
  s.siren,
  s.denominationUniteLegale AS denomination,
  s.activitePrincipaleUniteLegale AS secteur_naf
FROM `mon-projet-netflix-123456.financial_data.sirene_external` s
INNER JOIN (
  SELECT DISTINCT siren 
  FROM `mon-projet-netflix-123456.financial_data.ratios_inpi2`
) r ON s.siren = r.siren
WHERE s.denominationUniteLegale IS NOT NULL;

-- VÉRIFICATION 1 : Statistiques
SELECT 
  COUNT(*) as total_lignes,
  COUNT(DISTINCT siren) as siren_uniques,
  COUNTIF(denomination IS NOT NULL) as avec_denomination,
  COUNTIF(secteur_naf IS NOT NULL) as avec_secteur,
  COUNT(DISTINCT secteur_naf) as nb_secteurs_differents
FROM `mon-projet-netflix-123456.financial_data.sirene_secteurs`;

-- VÉRIFICATION 2 : Aperçu des données
SELECT 
  siren,
  denomination,
  secteur_naf
FROM `mon-projet-netflix-123456.financial_data.sirene_secteurs`
LIMIT 20;

-- Répartition par secteur (TOP 10)
SELECT 
  secteur_naf,
  COUNT(*) as nb_entreprises
FROM `mon-projet-netflix-123456.financial_data.sirene_secteurs`
WHERE secteur_naf IS NOT NULL
GROUP BY secteur_naf
ORDER BY nb_entreprises DESC;


-- Créer la table finale enrichie avec dénominations
CREATE OR REPLACE TABLE `mon-projet-netflix-123456.financial_data.entreprises_publiques_enrichies` AS
SELECT 
  r.*,
  s.denomination
FROM `mon-projet-netflix-123456.financial_data.entreprises_publiques_clean` r
LEFT JOIN `mon-projet-netflix-123456.financial_data.sirene_secteurs` s 
  ON r.siren = s.siren
WHERE r.confidentiality = 'Public';

-- Vérifier le résultat
SELECT 
  COUNT(*) as total,
  COUNTIF(denomination IS NOT NULL) as avec_nom,
  COUNTIF(denomination IS NULL) as sans_nom
FROM `mon-projet-netflix-123456.financial_data.entreprises_publiques_enrichies`;


-----------------------------------------------------------------------------
--                          Traitement 
-----------------------------------------------------------------------------

-- Suppression 

CREATE OR REPLACE TABLE `mon-projet-netflix-123456.financial_data.entreprises_publiques_enrichies` AS
SELECT 
  r.*,
  s.denomination
FROM `mon-projet-netflix-123456.financial_data.ratios_inpi2` r
LEFT JOIN `mon-projet-netflix-123456.financial_data.sirene_secteurs` s 
  ON r.siren = s.siren
WHERE r.confidentiality = 'Public'
  AND r.Ratio_de_vetuste IS NOT NULL
  AND r.Poids_BFR_exploitation_sur_CA IS NOT NULL
  AND r.Poids_BFR_exploitation_sur_CA_jours IS NOT NULL
  AND r.Rotation_des_stocks_jours IS NOT NULL
  AND r.Credit_clients_Jours IS NOT NULL
  AND r.CAF_sur_CA IS NOT NULL
  AND r.Marge_EBE IS NOT NULL
  AND r.Resultat_courant_avant_impots_sur_CA IS NOT NULL;


  -- VÉRIFICATION : Statistiques
SELECT 
  COUNT(*) as total_lignes,
  COUNT(DISTINCT siren) as siren_uniques,
  COUNTIF(denomination IS NOT NULL) as avec_denomination,
FROM `mon-projet-netflix-123456.financial_data.entreprises_publiques_enrichies`;


-- 1. Compter les NULL par colonne
-- Analyse complète des NULL pour toutes les variables
SELECT 
  COUNT(*) as total_lignes,
  
  -- Identification
  COUNTIF(siren IS NULL) as null_siren,
  COUNTIF(date_cloture_exercice IS NULL) as null_date,
  -- Données financières brutes
  COUNTIF(Chiffre_d_affaires IS NULL) as null_CA,
  COUNTIF(Marge_brute IS NULL) as null_marge_brute,
  COUNTIF(EBE IS NULL) as null_EBE,
  COUNTIF(EBIT IS NULL) as null_EBIT,
  COUNTIF(Resultat_net IS NULL) as null_resultat_net,
  -- Ratios de structure
  COUNTIF(Taux_d_endettement IS NULL) as null_endettement,
  COUNTIF(Ratio_de_liquidite IS NULL) as null_liquidite,
  COUNTIF(Ratio_de_vetuste IS NULL) as null_vetuste,
  COUNTIF(Autonomie_financiere IS NULL) as null_autonomie,
  -- Ratios d'exploitation
  COUNTIF(Poids_BFR_exploitation_sur_CA IS NULL) as null_BFR_CA,
  COUNTIF(Couverture_des_interets IS NULL) as null_couv_interets,
  COUNTIF(CAF_sur_CA IS NULL) as null_CAF_CA,
  COUNTIF(Capacite_de_remboursement IS NULL) as null_cap_remb,
  -- Ratios de rentabilité
  COUNTIF(Marge_EBE IS NULL) as null_marge_EBE,
  COUNTIF(Resultat_courant_avant_impots_sur_CA IS NULL) as null_RCAI_CA,
  -- Ratios de rotation
  COUNTIF(Poids_BFR_exploitation_sur_CA_jours IS NULL) as null_BFR_jours,
  COUNTIF(Rotation_des_stocks_jours IS NULL) as null_rotation_stocks,
  COUNTIF(Credit_clients_Jours IS NULL) as null_credit_clients,
  COUNTIF(Credit_fournisseurs_Jours IS NULL) as null_credit_fournisseurs,
  -- Métadonnées
  COUNTIF(type_bilan IS NULL) as null_type_bilan,
  COUNTIF(confidentiality IS NULL) as null_confidentialite

FROM `mon-projet-netflix-123456.financial_data.entreprises_publiques_enrichies`;


--  Imputation par la médiane desvaleurs manquantes 
CREATE OR REPLACE TABLE `mon-projet-netflix-123456.financial_data.entreprises_publiques_final` AS

WITH medianes AS (
  SELECT
    APPROX_QUANTILES(Taux_d_endettement, 2)[OFFSET(1)] as med_endettement,
    APPROX_QUANTILES(Ratio_de_liquidite, 2)[OFFSET(1)] as med_liquidite,
    APPROX_QUANTILES(Autonomie_financiere, 2)[OFFSET(1)] as med_autonomie,
    APPROX_QUANTILES(Couverture_des_interets, 2)[OFFSET(1)] as med_couv_interets,
    APPROX_QUANTILES(Capacite_de_remboursement, 2)[OFFSET(1)] as med_cap_remb,
    APPROX_QUANTILES(Credit_fournisseurs_Jours, 2)[OFFSET(1)] as med_credit_fourn
  FROM `mon-projet-netflix-123456.financial_data.entreprises_publiques_enrichies`
)

SELECT 
  e.siren,
  e.denomination,
  e.date_cloture_exercice,
  e.Chiffre_d_affaires,
  e.Marge_brute,
  e.EBE,
  e.EBIT,
  e.Resultat_net,
  
  IFNULL(e.Taux_d_endettement, m.med_endettement) as Taux_d_endettement,
  IFNULL(e.Ratio_de_liquidite, m.med_liquidite) as Ratio_de_liquidite,
  e.Ratio_de_vetuste,
  IFNULL(e.Autonomie_financiere, m.med_autonomie) as Autonomie_financiere,
  e.Poids_BFR_exploitation_sur_CA,
  IFNULL(e.Couverture_des_interets, m.med_couv_interets) as Couverture_des_interets,
  e.CAF_sur_CA,
  IFNULL(e.Capacite_de_remboursement, m.med_cap_remb) as Capacite_de_remboursement,
  e.Marge_EBE,
  e.Resultat_courant_avant_impots_sur_CA,
  e.Poids_BFR_exploitation_sur_CA_jours,
  e.Rotation_des_stocks_jours,
  e.Credit_clients_Jours,
  IFNULL(e.Credit_fournisseurs_Jours, m.med_credit_fourn) as Credit_fournisseurs_Jours,
  e.type_bilan,
  e.confidentiality

FROM `mon-projet-netflix-123456.financial_data.entreprises_publiques_enrichies` e
CROSS JOIN medianes m;


-- Vérification les NULL après imputation
SELECT 
  COUNT(*) as total_lignes,
  
  COUNTIF(siren IS NULL) as null_siren,
  COUNTIF(denomination IS NULL) as null_denomination,
  COUNTIF(Taux_d_endettement IS NULL) as null_endettement,
  COUNTIF(Ratio_de_liquidite IS NULL) as null_liquidite,
  COUNTIF(Ratio_de_vetuste IS NULL) as null_vetuste,
  COUNTIF(Autonomie_financiere IS NULL) as null_autonomie,
  COUNTIF(Couverture_des_interets IS NULL) as null_couv_interets,
  COUNTIF(Capacite_de_remboursement IS NULL) as null_cap_remb,
  COUNTIF(Credit_fournisseurs_Jours IS NULL) as null_credit_fourn,
  COUNTIF(CAF_sur_CA IS NULL) as null_CAF,
  COUNTIF(Marge_EBE IS NULL) as null_marge_EBE

FROM `mon-projet-netflix-123456.financial_data.entreprises_publiques_final`;

-- Remplacer par "Entreprise non identifiée" les null de denomination
UPDATE `mon-projet-netflix-123456.financial_data.entreprises_publiques_final`
SET denomination = 'Entreprise non identifiée'
WHERE denomination IS NULL;
-- Vérification 
SELECT 
  COUNT(*) as total,
  COUNTIF(denomination = 'Entreprise non identifiée') as non_identifiees,
  COUNTIF(denomination IS NULL) as encore_null
FROM `mon-projet-netflix-123456.financial_data.entreprises_publiques_final`;



