# Lactate–WBC Joint Trajectory Subphenotyping

This research application estimates membership in five joint trajectory subphenotypes from 15 first measurements within 24 hours of ICU admission. T1–T5 are trajectory groups. The probabilities do not estimate mortality. The initial example is fictional.

The app uses the frozen 1,000-tree ranger probability forest. Missing values require explicit opt-in and use development cohort medians. Explanations use the same values as prediction, including any imputed values.

## Individual explanations

The app uses fastshap 0.1.1 with 50 simulations, a fixed seed and the local accuracy adjustment. Each class has its own mean probability over 100 synthetic reference profiles. These profiles were generated from marginal quantiles and rank dependence of the development reference set. They are not sampled patient rows. The resulting approximations differ from the study's original Kernel SHAP analysis. Contributions are on the probability scale. The six largest absolute contributions are shown separately, with the remaining nine summed.

The app scores all sampled inputs in one forest call. Each session receives five vector plots, so switching classes requires no additional server request. Only the fictional demo is shared across sessions.

## Run locally

From this directory in R 4.4.1, with renv installed, restore the pinned packages in an isolated project library and run the app.

```r
renv::restore(prompt = FALSE)
shiny::runApp(".")
```

If the package repository cannot resolve fastshap, install the pinned source from the CRAN archive with an R build toolchain.

```r
install.packages("https://cloud.r-project.org/src/contrib/Archive/fastshap/fastshap_0.1.1.tar.gz",
                 repos = NULL, type = "source")
```

## Deploy

Keep app.R and manifest.json at the repository root. When packages change, refresh renv.lock before regenerating the manifest. With the pinned packages and rsconnect installed, run the following in the application directory after file changes.

```r
rsconnect::writeManifest(appDir = ".", appPrimaryDoc = "app.R", appMode = "shiny")
```

Publish the contents of this directory together. In Posit Connect Cloud choose Shiny and app.R. For the default example, the five displayed percentages should be 38.1%, 16.1%, 3.6%, 40.4% and 1.8%, with T4 selected.
