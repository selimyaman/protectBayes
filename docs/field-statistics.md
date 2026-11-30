# What changes when education comes off the common Lasso penalty?

In the 1888 Swiss data, both education and occupational structure vary across 47 French-speaking provinces. An analyst interested in education has two decisions to make. Should that slope share the shrinkage applied to the other four? And how much prediction error should influence that choice in such a small sample?

We predicted the provincial fertility index from agriculture, examination, education, Catholic share and infant mortality. Education is the percentage of draftees educated beyond primary school. Its coefficient describes a difference between provinces. The data cannot tell us the effect of an individual's schooling on their fertility.

## Give penalty selection its own training data

Each province was held out once in a shuffled five-fold evaluation. Within each outer training fold, the conventional Lasso used a second five-fold search over 20 penalties. Predictor scaling was fitted inside each inner training fold. The common Bayesian Lasso learned a global shrinkage rate. The partially protected Bayesian Lasso gave education a separate local-variance prior while leaving the other four under the shared rate.

The nested split is easiest to audit one province at a time. For each outer fold, this reconstructs the numbers of training and test provinces used by both Bayesian fits. Run the R snippet from the R repository after the reproduction command below has cached the data.

```r
swiss_data <- read.csv("fieldnotes-output/data/statistics.csv")
splits <- read.csv("examples/fieldnotes/test-rows.csv")
held <- subset(splits, case == "statistics")
stopifnot(setequal(held$row, seq_len(nrow(swiss_data))), !anyDuplicated(held$row))
n_test <- table(held$fold)
cbind(training = nrow(swiss_data) - n_test, test = n_test)
```

[![RMSE by outer fold for a tuned conventional Lasso and the two Bayesian Lasso fits.](figures/field-statistics.svg)](figures/field-statistics.svg)

| Model | Pooled out-of-fold RMSE in fertility-index points |
|---|---:|
| Training-fold mean | 12.77 |
| Conventional Lasso, tuned inside each training fold | 8.09 |
| Common Bayesian Lasso | 7.67 |
| Bayesian Lasso, education protected | 7.74 |

The common Bayesian model had the lowest pooled error. Protection improved on it in two folds and worsened it in three. Fold difficulty matters far more here: the common model's RMSE ranged from 4.40 to 9.55. The classical fit retained all five variables in four outer folds and four variables in the remaining fold. A nonzero classical slope and a posterior interval answer different questions.

Across the five training fits, the median posterior mean for education shifted from −0.716 to −0.764 fertility-index points per percentage point of education. That is a descriptive summary of five separate fits. Pooling their posterior draws would pretend they came from one posterior. Also, nearby provinces may resemble each other: shuffled folds assess reconstruction within this dataset, while geographic transfer would need a spatial holdout.

## Reproduce the analysis

From a checkout of the [Python repository](https://github.com/selimyaman/protectbayes-python), the first command installs the article environment. The next two recreate the held-out predictions, coefficient summaries and figure.

```sh
python -m pip install -r examples/fieldnotes/requirements.txt
python examples/fieldnotes/run.py statistics
python examples/fieldnotes/plot.py statistics
```

**Count the variables selected in each fold.** After running the commands above:

```python
import pandas as pd

p = pd.read_csv("fieldnotes-output/statistics-predictions.csv")
print(p.groupby("fold").nonzero.first().rename("selected_slopes"))
```

The Python fits used four chains, 500 warmup iterations and 1,000 retained iterations per chain. Across the fitted slopes, maximum rank-normalized R-hat was 1.003 and minimum bulk effective sample size was 1,397. The independent R implementation on the same rows gave RMSE scores of 7.64533 (common) and 7.71843 (protected). From an [R checkout](https://github.com/selimyaman/protectBayes), run `Rscript examples/fieldnotes/run.R statistics` after installing the development package and `digest`. [Setup and model specifications](https://selimyaman.github.io/protectBayes/docs/field-notes.html#reproduce-the-figures).

[Dataset and variable definitions](https://vincentarelbundock.github.io/Rdatasets/doc/datasets/swiss.html) · [R analysis code](https://github.com/selimyaman/protectBayes/blob/main/examples/fieldnotes/run.R) · [Python analysis code](https://github.com/selimyaman/protectbayes-python/blob/main/examples/fieldnotes/run.py). The methodological papers are [Yaman, Atalan & Gill on the Bayesian partially protected Lasso](https://doi.org/10.1016/j.electstud.2023.102730) and [Atalan, Yaman & Gill on partially protected elastic-net regularization](https://doi.org/10.1080/02664763.2025.2559025).

[All seven field notes](field-notes.md)
