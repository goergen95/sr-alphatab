.ONESHELL:
SHELL := bash
.PHONY: create update extract train run docs

create:
		mamba env create --prefix env -f environment.yaml --yes; conda activate ./env; Rscript init.R
update:
		mamba env update --prefix env --file environment.yaml --prune; conda activate ./env; Rscript init.R
extract:
		Rscript extract.R
train:
		Rscript train.R
run:    extract train
docs:   
		quarto render README.qmd