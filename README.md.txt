#  Radar de Santé Financière des PME Françaises

##  Description du Projet

**Projet académique ENSAE - BigData & Cloud Computing**

Plateforme d'intelligence financière pour l'analyse de la santé des entreprises publiques françaises, destinée aux investisseurs et établissements bancaires. Le système analyse 2 millions d'entreprises issues de la base INPI pour fournir un scoring de santé financière basé sur le modèle Conan-Holder (1979) qui a été adapté à la réalité de nos données.

### Objectif
Identifier rapidement les entreprises financièrement saines vs celles à risque à travers un dashboard interactif en 5 pages.

---

##  Architecture Technique

- **Data Warehouse** : Google Cloud BigQuery
- **Visualisation** : Looker / Google Data Studio  
- **Data Processing** : Python (Google Colab)
- **Sources de données** : 
  - INPI (6,2M ratios financiers)
  - INSEE SIRENE (enrichissement entreprises/secteurs) Stocker dans le cloud storage

---

##  Méthodologie de Scoring

### 4 Piliers d'Analyse

| Pilier | Poids | KPIs Clés |
|--------|-------|-----------|
| **Profitabilité** | 25% | Marge EBE, Marge nette, CAF/CA |
| **Solvabilité** | 30% | Taux endettement, Autonomie financière, Capacité remboursement |
| **Liquidité** | 25% | Ratio liquidité, Poids BFR/CA |
| **Efficacité** | 20% | Rotation stocks, Crédit clients/fournisseurs |

### Catégories de Santé
| Score global | Catégorie | Interprétation                                                                            |
| ------------ | --------- | ----------------------------------------------------------------------------------------- |
| ≥ **80**     | Excellent | Entreprise très solide, maîtrise durable de sa structure financière et de sa performance. |
| ≥ **65**     | Bon       | Bonne situation financière, risques maîtrisés.                                            |
| ≥ **50**     | Moyen     | Situation intermédiaire ; performance acceptable mais perfectible.                        |
| ≥ **30**     | Fragile   | Vulnérabilités financières significatives nécessitant une attention particulière.         |
| < **30**     | Critique  | Situation financière sévère ; risque élevé.                                               |

---

## Dashboard (5 Pages)

1. **Vue d'ensemble** : Distribution santé financière par taille/région
**Analyse détaillée** : Deep dive sur les 4 piliers
2. PILIER PROFITABILITE
3. PILIER SOLVABILITEEFFICACITE 
4. PILIER 
3. **Scoring** : Algorithme de notation + entreprises à surveiller

---

##  Liens Utiles

-  **Dashboard Looker** : [https://lookerstudio.google.com/u/0/reporting/35ba7802-fe50-4b9a-967c-58587059a44f/page/p_xchwhuowyd?s=muw6u4T22_8](#)
-  **Présentation Canva** : [https://www.canva.com/design/DAG7J29-b_s/LvCqEJVzNuA_QTM8BEqDqA/edit?utm_content=DAG7J29-b_s&utm_campaign=designshare&utm_medium=link2&utm_source=sharebutton](#)
-  **Dataset BigQuery** : https://console.cloud.google.com/bigquery?ws=!1m5!1m4!4m3!1smon-projet-netflix-123456!2sfinancial_data!3sentreprises_publiques_final

---

##  Équipe

- ATISSO Kossivi Moise
- GUEYE Aïssatou
- KASSI MAMADOU Maxwell 

---


---

##  Installation & Utilisation

### Prérequis
```bash
- Compte Google Cloud Platform
- Accès BigQuery
- Looker/Data Studio
```

### Configuration
```bash
# 1. Cloner le repository
git clone [URL_REPO]


```

---

##  License

Projet académique - ENSAE 2024/2025