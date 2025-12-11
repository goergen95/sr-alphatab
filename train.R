library(tabpfn)
library(sf)
library(terra)
library(CAST)
library(caret)

data <- st_read("buffered_embs.gpkg")
data <- st_centroid(data)
predictors <- paste0("A", 1:64)
dir.create("plots", showWarnings = FALSE)

# get prediction domain data for knndm
dir.create("data", showWarnings = FALSE)
elev = geodata::elevation_global(res = 10, path = "data/")
elev = crop(elev, st_bbox(data))

get_results <- function(data_train, data_test, predictors, type) {
  reg_mod = tab_pfn(
    st_drop_geometry(data_train)[, predictors],
    data_train$Species_richness
  )
  rf_mod = train(
    st_drop_geometry(data_train)[, predictors],
    data_train$Species_richness,
    method = "rf",
    tuneLength = 1,
    trControl = trainControl(method = "cv", number = 5, savePredictions = T)
  )

  pred = predict(reg_mod, st_drop_geometry(data_test)[, predictors])
  pred_rf = predict(rf_mod, st_drop_geometry(data_test)[, predictors])

  main = paste0("tabpfn-", type)
  path = file.path("plots", paste0(main, ".png"))
  png(path)
  plot(pred$.pred, data_test$Species_richness, main = main)
  dev.off()

  main = paste0("rf-", type)
  path = file.path("plots", paste0(main, ".png"))
  png(path)
  plot(pred_rf, data_test$Species_richness, main = main)
  dev.off()

  data.frame(
    model = c("tabpfn", "rf"),
    type = c(type, type),
    RMSE = c(
      caret::RMSE(pred$.pred, data_test$Species_richness),
      caret::RMSE(pred_rf, data_test$Species_richness)
    ),
    R2 = c(
      cor(pred$.pred, data_test$Species_richness)^2,
      cor(pred_rf, data_test$Species_richness)^2
    )
  )
}

# random train-test split --------------------------------------
set.seed(21)
train_indices = sample(1:nrow(data), size = 0.7 * nrow(data))
data_test = st_drop_geometry(data[-train_indices, ])
data_train = st_drop_geometry(data[train_indices, ])

df_random = get_results(data_train, data_test, predictors, "random")


# knndm train-test split --------------------------------------
# pak::pak("JanLinnenbrink/CAST")
set.seed(12)
indices_knndm = knndm(data, elev, prop_test = 0.3)
data_test = st_drop_geometry(data[indices_knndm$indx_test, ])
data_train = st_drop_geometry(data[indices_knndm$indx_train, ])

df_knndm <- get_results(data_train, data_test, predictors, "knndm")

# knndm cross-validation --------------------------------------
set.seed(11)
K <- 5
indices_knndm_cv = knndm(data, elev, k = K)

dfs_knndm_cv <- lapply(1:K, function(i) {
  print(i)
  data_train = data[indices_knndm_cv$indx_train[[i]], ]
  data_test = data[indices_knndm_cv$indx_test[[i]], ]
  get_results(data_train, data_test, predictors, "knndm-cv")
})

# Combine folds
dfs_knndm_cv = dplyr::bind_rows(dfs_knndm_cv)

df_knndm_cv = dfs_knndm_cv |>
  dplyr::group_by(model, type) |>
  dplyr::summarise(
    RMSE = mean(RMSE),
    R2 = mean(R2)
  )

# compare results --------------------------------------
results <- rbind(df_random, df_knndm, df_knndm_cv)
print(results)
write.csv(results, "results.csv", row.names = FALSE)
