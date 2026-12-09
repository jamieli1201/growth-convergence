# Do Poorer Countries Grow Faster? Income Convergence, 1970–2014

A classic question in growth economics: if poorer countries can borrow technology and have more room to add capital, they should grow faster and catch up. Do they? An R replication-style analysis of 111 countries using the Penn World Table.

**Data:** Penn World Table 9.1 (Feenstra, Inklaar & Timmer 2015), via the R package `pwt9`. Real GDP per capita at constant national prices, population, investment share of GDP, and the human capital index (based on years of schooling and returns to education).
**Tools:** R (dplyr, ggplot2, lm).

## Approach

- **Outcome:** average annual growth of real GDP per capita, 1970–2014
- **Key variable:** log real GDP per capita in 1970
- **Sample:** countries with data in both years and at least 1 million people in 1970 (111 countries). This leaves out microstates and small oil exporters that would otherwise dominate the growth rankings.
- **Unconditional model:** growth on initial income only
- **Conditional model:** adds the average investment share, log(population growth + 0.05), and the 1970 human capital index, following Mankiw, Romer & Weil (1992)

## Results

| Model | Countries | Coefficient on log 1970 income | p-value | R² | Implied convergence speed |
|---|---|---|---|---|---|
| Unconditional | 111 | −0.0012 | 0.37 | 0.01 | none |
| Conditional | 107 | −0.0104 | < 0.001 | 0.36 | 1.4% per year (half-life ≈ 50 years) |

**1. No unconditional convergence.** Countries that were poorer in 1970 did not grow faster on average. China and South Korea caught up fast, but many low-income countries in Africa and Latin America fell further behind. The two groups roughly cancel out.

![Unconditional](fig1_unconditional.png)

**2. Strong conditional convergence.** Comparing countries with similar investment rates, population growth, and schooling, the poorer ones did grow faster. The implied speed of about 1.4% a year is close to the roughly 2% found in the classic studies (Barro 1991; Mankiw, Romer & Weil 1992). Countries converge toward their *own* steady states, not toward a single common one.

![Conditional](fig2_conditional.png)

**3. The controls behave as growth theory predicts.** Higher investment (+0.014 per log point, p < 0.001) and more schooling (+0.015, p = 0.04) are linked to faster growth, and faster population growth to slower growth (−0.040, p = 0.002).

## Caveats

- Investment and population growth are endogenous. These are associations, not causal effects.
- Cross-country regressions are sensitive to the sample and time window. Starting in 1960, or dropping the size filter, can change the magnitudes.
- Survivorship: countries without 1970 data (for example, many former Soviet states) are excluded.

## How to run

```r
install.packages(c("pwt9", "dplyr", "ggplot2", "readr"))
source("analysis.R")
```

## References

- Barro, R. (1991). Economic Growth in a Cross Section of Countries. *Quarterly Journal of Economics*.
- Feenstra, R., Inklaar, R., & Timmer, M. (2015). The Next Generation of the Penn World Table. *American Economic Review*.
- Mankiw, N. G., Romer, D., & Weil, D. (1992). A Contribution to the Empirics of Economic Growth. *Quarterly Journal of Economics*.

---
*Jamie Li · Economics, University of Michigan · [LinkedIn](https://www.linkedin.com/in/jamieli1201)*
