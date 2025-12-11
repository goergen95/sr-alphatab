# sr-alphatab


## Introduction

This repository contains a small experiment using
[AlphaEarth](https://deepmind.google/blog/alphaearth-foundations-helps-map-our-planet-in-unprecedented-detail/)
embeddings and [TabPFN](https://github.com/PriorLabs/TabPFN) to predict
species richness in South America. The experimental setup is based on
analysis conducted in the R package
[CAST](https://github.com/HannaMeyer/CAST). It was sparked by a
presentation about earth observation foundation models and TabPFN and is
based on code by [Jakub Nowosad](https://jakubnowosad.com/agforum2025).

To be granted access to the TabPFN model weights, you will need to
follow the instructions at
[huggingface](https://huggingface.co/Prior-Labs/tabpfn_2_5) and add an
access token to `.Renviron` (see
[.Renviron.template](./.Renviron.template))

Then, to install the required dependencies and run the experiment:

``` bash
make create
conda activate ./env
make run
```

## Results

``` r
results <- read.csv("results.csv")
print(results)
```

       model     type     RMSE        R2
    1 tabpfn   random 27.54594 0.5775938
    2     rf   random 32.10956 0.4422222
    3 tabpfn    knndm 29.28867 0.4590988
    4     rf    knndm 27.72514 0.5273084
    5     rf knndm-cv 42.57154 0.4364202
    6 tabpfn knndm-cv 42.51417 0.4331673

![Random Forest random split](plots/rf-random.png)

![TabPFN random split](plots/tabpfn-random.png)

![Random Forest KNDDM split](plots/rf-knndm.png)

![TabPFN KNDDM split](plots/tabpfn-knndm.png)

![Random Forest KNNDM CV](plots/rf-knndm-cv.png)

![TabPFN KNNDm CV](plots/tabpfn-knndm-cv.png)
