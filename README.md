# Lactate and WBC trajectory classifier

R Shiny research application for estimating five lactate and white blood cell trajectory class probabilities from 15 first-day ICU measurements. The interface is in Chinese and opens with a clearly labelled synthetic example.

## What the application does

- Uses the frozen 2026-11-27 probability random forest, with 1,000 trees, without retraining.
- Takes the first valid measurement in the interval from ICU admission to less than 24 hours.
- Displays five probabilities and the class with the largest probability.
- Requires complete inputs unless the user explicitly enables fixed development-cohort median imputation. Imputed fields and values are shown.
- Uses synthetic demonstration values. The application code does not save submitted inputs or include patient identifiers.

The probabilities describe membership in reference 0–72 hour trajectory classes. They are not mortality probabilities. The original study evaluated adult sepsis ICU stays with a complete reference trajectory; this application is a research tool.

## Input units

| Input | Unit |
| --- | --- |
| Age | years |
| Lactate | mmol/L |
| WBC | 10^9/L |
| Heart rate | beats/min |
| Mean arterial pressure | mmHg |
| Respiratory rate | breaths/min |
| SpO2 | % |
| Platelets | 10^9/L |
| Hemoglobin | g/dL |
| Total bilirubin | mg/dL |
| AST | U/L |
| Glucose | mg/dL |
| Potassium, chloride, bicarbonate | mmol/L |

The app does not automatically convert units.

## Run locally

The recorded R version is 4.4.1. Package versions are listed in `renv.lock`.

```r
install.packages("renv") # Only needed if renv is not already installed
renv::restore(prompt = FALSE)
shiny::runApp(".")
```

## Deploy from GitHub

GitHub stores the application source and model; this server-side R application needs a Shiny host. GitHub Pages alone does not run it.

In [Posit Connect Cloud](https://connect.posit.cloud/), select **Publish**, choose **Shiny for R**, select this repository and the `main` branch, and select **app.R** as the primary file. The repository includes the required `renv.lock`. Verify public access and test the synthetic example before sharing the resulting application URL. Free GitHub-based deployment requires a public repository. [Official deployment instructions](https://docs.posit.co/connect-cloud/user/publish/github.html).

For the built-in example, the displayed probabilities for classes 1–5 should be **38.11%, 16.12%, 3.62%, 40.39%, and 1.76%**, respectively, with class 4 selected.

## Model and validation

The original study reported patient-level out-of-fold macro AUC 0.848 and accuracy 58.4% for MIMIC-IV, and external macro AUC 0.871 and accuracy 57.6% for eICU. Local application inference matched the frozen full-development model for 4,100 MIMIC-IV stays and 927 eICU stays with a maximum absolute probability difference of zero. This software consistency check is not an additional clinical validation.

`model/classifier.rds` contains the prediction forest, 15 feature names and training medians, a field dictionary, schema/model versions, and a source-model checksum. Patient tables, training identifiers, SHAP background cases, individual OOB predictions, and cross-validation records are not included.

Model SHA256: `bca22f781dd1e43038beb06cd71dcd9a1330667719a2b4ae085b85cb5a9ca4ad`.

## Repository contents

`app.R`, `predict.R`, `model/classifier.rds`, `renv.lock`, and `www/` are the application. No database connection or credentials are required for inference.
