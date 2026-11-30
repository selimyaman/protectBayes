# Does a vocabulary model travel to the next survey wave?

A random split can put respondents interviewed in 2016 on both sides of an evaluation. Here the intended user has only earlier surveys when making a prediction. We trained on General Social Survey waves through 2010 and left the entire 2012, 2014 and 2016 waves for testing.

The outcome is the number of words answered correctly out of ten. Years of education is the prespecified predictor. The adjustment set includes age, a quadratic age term, US birth, the recorded gender indicator and a linear survey-year term. The wave term can extrapolate after 2010; it cannot anticipate an abrupt change in the composition of respondents.

The public *carData* extract contains 28,867 records. Using complete records for the outcome and selected predictors leaves 22,578 training respondents and 4,782 later respondents. The extract carries no survey weights or sampling-design variables. The means below describe these respondents. Estimating US population trends would require the appropriate survey design.

Check the survey denominator before fitting. This reproduces the complete-case counts from the source CSV; using the grouped age and education columns as extra predictors would encode the same measurements twice. Run the R snippet from the R repository after the reproduction command below has cached the data.

```r
gss <- read.csv("fieldnotes-output/data/survey.csv")
vars <- c("vocab", "educ", "age", "nativeBorn", "gender", "year")
use <- complete.cases(gss[, vars])
table(gss$year[use & gss$year > 2010])
```

[![Observed and protected-model mean vocabulary scores by held-out GSS wave.](figures/field-survey.svg)](figures/field-survey.svg)

## Look inside the pooled error

| Wave | Respondents | Observed average | Protected prediction |
|---|---:|---:|---:|
| 2012 | 1,276 | 5.924 | 6.015 |
| 2014 | 1,650 | 6.002 | 6.088 |
| 2016 | 1,856 | 6.016 | 6.039 |

The model overpredicted the mean in all three waves. The gap in 2012 was roughly four times the gap in 2016. Across individuals, the training-mean benchmark scored 1.974 RMSE. The common and protected elastic nets both scored 1.761. Comparing just the pooled errors would hide that wave pattern.

Putting a separate normal prior on education yielded 0.359 additional correct answers per additional year of education, with a 95% posterior interval from 0.350 to 0.367 after adjustment. The common prior gave the same slope to three decimals. The large training sample already supplies considerable information about this association. It says little about how an extra year of schooling would change a particular respondent's score.

## Reproduce the analysis

From a checkout of the [Python repository](https://github.com/selimyaman/protectbayes-python), the first command installs the article environment. The next two recreate the held-out predictions, coefficient summaries and figure.

```sh
python -m pip install -r examples/fieldnotes/requirements.txt
python examples/fieldnotes/run.py survey
python examples/fieldnotes/plot.py survey
```

**Recover the wave averages.** After running the commands above:

```python
import pandas as pd

p = pd.read_csv("fieldnotes-output/survey-predictions.csv")
wave = p.groupby("group")[["observed", "protected"]].mean()
print(wave.assign(gap=wave.protected - wave.observed).round(3))
```

The Python fits used four chains, 500 warmup iterations and 1,000 retained iterations per chain. Across the fitted slopes, maximum rank-normalized R-hat was 1.002 and minimum bulk effective sample size was 3,512. The independent R implementation on the same rows gave RMSE scores of 1.76049 (common) and 1.76052 (protected). From an [R checkout](https://github.com/selimyaman/protectBayes), run `Rscript examples/fieldnotes/run.R survey` after installing the development package and `digest`. [Setup and model specifications](https://selimyaman.github.io/protectBayes/docs/field-notes.html#reproduce-the-figures).

[Dataset and variable definitions](https://vincentarelbundock.github.io/Rdatasets/doc/carData/GSSvocab.html) · [R analysis code](https://github.com/selimyaman/protectBayes/blob/main/examples/fieldnotes/run.R) · [Python analysis code](https://github.com/selimyaman/protectbayes-python/blob/main/examples/fieldnotes/run.py). The methodological papers are [Yaman, Atalan & Gill on the Bayesian partially protected Lasso](https://doi.org/10.1016/j.electstud.2023.102730) and [Atalan, Yaman & Gill on partially protected elastic-net regularization](https://doi.org/10.1080/02664763.2025.2559025).

[All seven field notes](field-notes.md)
