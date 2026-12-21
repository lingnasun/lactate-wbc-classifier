# Lactate–WBC Joint Trajectory Subphenotyping

This research application estimates membership probabilities across five joint trajectory subphenotypes (T1–T5) from 15 first measurements within 24 hours of ICU admission.

The app uses a pre-trained 1,000-tree `ranger` probability forest. Missing inputs can optionally be imputed using development cohort medians.

## Individual explanations

The app uses `fastshap` 0.1.1 with 50 simulations, a fixed seed, and local accuracy adjustment. Each class has its own mean probability over 100 synthetic reference profiles generated from the marginal quantiles and rank dependence of the development reference set. Contributions are displayed on the probability scale, with the six largest absolute contributions shown separately and the remaining nine summed.

The app scores all sampled inputs in one forest call and generates five vector plots per prediction, so switching classes requires no additional server request.

## Run locally

From this directory in R 4.4.1, with `renv` installed, restore the pinned packages in an isolated project library and run the app.

```r
renv::restore(prompt = FALSE)
shiny::runApp(".")
```

If the package repository cannot resolve `fastshap`, install the pinned source from the CRAN archive with an R build toolchain.

```r
install.packages("[https://cloud.r-project.org/src/contrib/Archive/fastshap/fastshap_0.1.1.tar.gz](https://cloud.r-project.org/src/contrib/Archive/fastshap/fastshap_0.1.1.tar.gz)",
                 repos = NULL, type = "source")
```

## Deploy

Keep `app.R` and `manifest.json` at the repository root. When packages change, refresh `renv.lock` before regenerating the manifest. With the pinned packages and `rsconnect` installed, run the following in the application directory after file changes.

```r
rsconnect::writeManifest(appDir = ".", appPrimaryDoc = "app.R", appMode = "shiny")
```

Publish the contents of this directory together. In Posit Connect Cloud choose Shiny and `app.R`. For the default example, the five displayed percentages should be 38.1%, 16.1%, 3.6%, 40.4% and 1.8%, with T4 selected.
