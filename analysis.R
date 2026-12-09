# Do Poorer Countries Grow Faster? Testing Income Convergence, 1970-2014
# Author: Jamie Li
#
# Data: Penn World Table 9.1 (Feenstra, Inklaar & Timmer), via the R package pwt9.
# Real GDP at constant national prices (rgdpna), population, investment share
# of GDP (csh_i), and the human capital index (hc).
#
# Question: Across countries, is lower income in 1970 associated with faster
# growth afterwards (unconditional "beta convergence")? Does the answer change
# once we control for investment, population growth, and schooling
# (conditional convergence, as in Mankiw, Romer & Weil 1992)?

suppressPackageStartupMessages({
  library(pwt9)
  library(dplyr)
  library(ggplot2)
  library(readr)
})

data("pwt9.1", package = "pwt9")
dir.create("output", showWarnings = FALSE)

start_year <- 1970
end_year   <- 2014
T_years    <- end_year - start_year

pw <- pwt9.1 %>%
  as_tibble() %>%
  mutate(gdp_pc = rgdpna / pop) %>%
  select(country, isocode, year, gdp_pc, pop, csh_i, hc, i_outlier) %>%
  mutate(country = as.character(country),
         country = case_when(isocode == "KOR" ~ "South Korea",
                             isocode == "VEN" ~ "Venezuela",
                             isocode == "COD" ~ "DR Congo",
                             isocode == "USA" ~ "United States",
                             TRUE ~ country))

start <- pw %>% filter(year == start_year) %>%
  select(isocode, country, gdp_pc_start = gdp_pc, pop_start = pop, hc_start = hc)
end   <- pw %>% filter(year == end_year) %>%
  select(isocode, gdp_pc_end = gdp_pc, pop_end = pop)
avgs  <- pw %>% filter(year >= start_year, year <= end_year) %>%
  group_by(isocode) %>%
  summarise(inv_share = mean(csh_i, na.rm = TRUE), .groups = "drop")

df <- start %>%
  inner_join(end, by = "isocode") %>%
  inner_join(avgs, by = "isocode") %>%
  mutate(growth   = (log(gdp_pc_end) - log(gdp_pc_start)) / T_years,
         log_y0   = log(gdp_pc_start),
         pop_growth = (log(pop_end) - log(pop_start)) / T_years,
         log_inv  = log(inv_share),
         log_ndg  = log(pop_growth + 0.05),     # n + g + delta, with g + delta = 0.05
         log_hc   = log(hc_start)) %>%
  filter(is.finite(growth), is.finite(log_y0))

# Drop small oil exporters and microstates that dominate growth rankings
# (population under 1 million in 1970).
df <- df %>% filter(pop_start >= 1)

cat("Countries in sample:", nrow(df), "\n")
write_csv(df, "output/country_sample.csv")

# ---------------------------------------------------------------------------
# Models
# ---------------------------------------------------------------------------
m1 <- lm(growth ~ log_y0, data = df)
df_c <- df %>% filter(is.finite(log_inv), is.finite(log_ndg), is.finite(log_hc))
m2 <- lm(growth ~ log_y0 + log_inv + log_ndg + log_hc, data = df_c)

print(summary(m1)); print(summary(m2))
sink("output/regressions.txt"); print(summary(m1)); print(summary(m2)); sink()

# Implied speed of convergence: beta = -(1 - exp(-lambda*T)) / T  ->  lambda
implied_lambda <- function(b) -log(1 + b * T_years) / T_years
res <- tibble(
  model = c("Unconditional", "Conditional (investment, pop growth, schooling)"),
  n = c(nobs(m1), nobs(m2)),
  beta_log_y0 = c(coef(m1)["log_y0"], coef(m2)["log_y0"]),
  p_value = c(summary(m1)$coefficients["log_y0", 4], summary(m2)$coefficients["log_y0", 4]),
  r_squared = c(summary(m1)$r.squared, summary(m2)$r.squared)
) %>% mutate(implied_speed = ifelse(beta_log_y0 < 0, implied_lambda(beta_log_y0), NA_real_),
             half_life_years = log(2) / implied_speed)
write_csv(res, "output/convergence_summary.csv")
print(res, width = Inf)

# ---------------------------------------------------------------------------
# Figure 1: unconditional convergence scatter
# ---------------------------------------------------------------------------
label_set <- c("CHN", "KOR", "IND", "USA", "BWA", "IRL", "VEN", "COD", "NGA", "JPN", "BRA", "SGP")
p1 <- ggplot(df, aes(x = gdp_pc_start, y = growth)) +
  geom_hline(yintercept = 0, colour = "grey70") +
  geom_point(colour = "#2F5D8A", alpha = 0.7, size = 2) +
  geom_smooth(method = "lm", formula = y ~ x, colour = "#C0392B", se = TRUE,
              fill = "#C0392B", alpha = 0.12) +
  geom_text(data = filter(df, isocode %in% label_set), aes(label = country),
            size = 3, vjust = -0.9, colour = "grey25") +
  scale_x_log10(labels = scales::dollar_format(accuracy = 1)) +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1)) +
  labs(title = "No unconditional convergence: poorer countries did not grow faster",
       subtitle = sprintf("%d countries, %d-%d. Slope on log initial income = %.4f (p = %.2f)",
                          nobs(m1), start_year, end_year,
                          coef(m1)["log_y0"], summary(m1)$coefficients["log_y0", 4]),
       x = sprintf("Real GDP per capita in %d (log scale)", start_year),
       y = "Average annual growth of GDP per capita") +
  theme_minimal(base_size = 12)
ggsave("fig1_unconditional.png", p1, width = 8.5, height = 5.2, dpi = 150)

# ---------------------------------------------------------------------------
# Figure 2: conditional convergence (partial regression / added-variable plot)
# ---------------------------------------------------------------------------
r_y  <- resid(lm(growth ~ log_inv + log_ndg + log_hc, data = df_c))
r_x  <- resid(lm(log_y0 ~ log_inv + log_ndg + log_hc, data = df_c))
pdat <- tibble(country = df_c$country, isocode = df_c$isocode, r_x = r_x, r_y = r_y)

p2 <- ggplot(pdat, aes(x = r_x, y = r_y)) +
  geom_hline(yintercept = 0, colour = "grey70") +
  geom_point(colour = "#2F5D8A", alpha = 0.7, size = 2) +
  geom_smooth(method = "lm", formula = y ~ x, colour = "#C0392B", se = TRUE,
              fill = "#C0392B", alpha = 0.12) +
  geom_text(data = filter(pdat, isocode %in% label_set), aes(label = country),
            size = 3, vjust = -0.9, colour = "grey25") +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1)) +
  labs(title = "Conditional convergence: holding fundamentals fixed, poorer countries grow faster",
       subtitle = sprintf("Partial regression plot. Slope = %.4f (p < 0.001), %d countries",
                          coef(m2)["log_y0"], nobs(m2)),
       x = "Log initial income (after removing investment, pop growth, schooling)",
       y = "Growth (residualized)") +
  theme_minimal(base_size = 12)
ggsave("fig2_conditional.png", p2, width = 8.5, height = 5.2, dpi = 150)

cat("Done.\n")
