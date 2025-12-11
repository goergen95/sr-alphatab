library(sf)
library(terra)
library(purrr)
library(furrr)
library(future)
library(progressr)

dequantize = function(x) {
    ((x / 127.5)^2) * sign(x)
}

get_embeddings <- function(aoi, index) {
    idx_aoi <- st_intersection(index, st_as_sfc(st_bbox(aoi)))
    aoi_p = st_transform(aoi, idx_aoi$crs[[1]])
    path = paste0(gsub("VRT:/|.tiff|.TIFF", "", idx_aoi$location), ".vrt")
    r <- vrt(path)
    r <- crop(r, aoi_p, mask = TRUE)
    r <- dequantize(r)
    names(r) <- paste0("A", 1:nlyr(r))
    v <- global(r, "mean", na.rm = TRUE)
    return(as.data.frame(t(v)))
}

path = "buffered_embs.gpkg"
data(splotdata, package = "CAST")
buffer = st_buffer(splotdata, 1000)

if (!file.exists(path)) {
    index <- read_sf(
        "/vsicurl/https://data.source.coop/tge-labs/aef/v1/annual/aef_index.parquet"
    ) |>
        dplyr::filter(year == 2018)

    plan(multisession(workers = 16))
    start_time <- Sys.time()
    with_progress(
        {
            p <- progressr::progressor(nrow(buffer))
            buffer_embs = future_map(seq_len(nrow(buffer)), function(i) {
                aoi <- buffer[i, ]
                v <- get_embeddings(aoi, index)
                p()
                cbind(aoi, v)
            })
        },
        enable = TRUE
    )
    end_time <- Sys.time()
    plan(sequential)

    buffer_embs <- do.call(rbind, buffer_embs)
    write_sf(buffer_embs, path)
    print(end_time - start_time)
}
