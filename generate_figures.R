library(dplyr)
library(tidyr)
library(purrr)
library(janitor)
library(openxlsx)
library(ggplot2)

xlsx_path  <- "ATJ_Brasil.xlsx"
output_dir <- "figures"
dir.create(output_dir, showWarnings = FALSE)

save_fig <- function(plot, name, w = 7, h = 5) {
  ggsave(
    file.path(output_dir, paste0(name, ".tiff")),
    plot        = plot,
    dpi         = 600,
    width       = w,
    height      = h,
    compression = "lzw"
  )
  message("Saved: ", name, ".tiff")
}

# ── Parameters ────────────────────────────────────────────────────────────────
usd_rate       <- 5.10   # average 2024 exchange rate (1 USD = 5.10 BRL)
breakpoint_year <- 2020   # COVID-19 structural break

# ── Color palettes ────────────────────────────────────────────────────────────
colors_region <- c(
  "Southeast"    = "#1B4F72",
  "South"        = "#1E8449",
  "Northeast"    = "#B7950B",
  "Central-West" = "#922B21",
  "North"        = "#566573"
)

colors_los <- c(
  "Brazil"       = "#000000",
  "Southeast"    = "#1B4F72",
  "South"        = "#1E8449",
  "Northeast"    = "#B7950B",
  "Central-West" = "#922B21",
  "North"        = "#566573"
)

colors_scenario <- c(
  "Post-shock regime"       = "#D55E00",
  "Counterfactual scenario" = "#0072B2"
)

# ── Shared plot theme ─────────────────────────────────────────────────────────
base_theme <- theme_bw(base_size = 10) +
  theme(
    legend.position  = "bottom",
    panel.grid.major = element_line(color = "grey85"),
    panel.grid.minor = element_blank(),
    plot.margin      = unit(c(0.5, 0.5, 0.5, 0.5), "cm"),
    axis.title       = element_text(size = 10),
    axis.text        = element_text(size = 10),
    legend.text      = element_text(size = 10),
    plot.title       = element_text(hjust = 0.5)
  )

# ══════════════════════════════════════════════════════════════════════════════
# Figure 1 – Annual TKA volume by region (stacked area)
# ══════════════════════════════════════════════════════════════════════════════
df_vol <- read.xlsx(xlsx_path, rows = 1:18) |>
  clean_names() |>
  arrange(ano)

df_vol_long <- df_vol |>
  select(ano, sudeste, sul, norte, nordeste, centro_oeste) |>
  pivot_longer(cols = -ano, names_to = "region", values_to = "procedures") |>
  mutate(
    region = recode(region,
      sudeste      = "Southeast",
      sul          = "South",
      norte        = "North",
      nordeste     = "Northeast",
      centro_oeste = "Central-West"
    ),
    region        = factor(region, levels = c("Southeast", "South", "Northeast", "Central-West", "North")),
    proc_thousand = procedures / 1000
  )

fig1 <- ggplot(df_vol_long, aes(x = ano, y = proc_thousand, fill = region)) +
  geom_area(alpha = 0.95) +
  scale_fill_manual(values = colors_region) +
  labs(
    title = "Annual Volume of Primary TKA by Brazilian Region",
    x     = "Year",
    y     = "Procedures (thousands)",
    fill  = ""
  ) +
  base_theme

save_fig(fig1, "Figure1_volume_regions")

# ══════════════════════════════════════════════════════════════════════════════
# Figure 2 – Hospital costs by region (stacked area, USD)
# ══════════════════════════════════════════════════════════════════════════════
df_cost <- read.xlsx(xlsx_path, rows = 21:38) |>
  clean_names() |>
  arrange(ano)

df_cost_long <- df_cost |>
  select(ano, sudeste, sul, norte, nordeste, centro_oeste) |>
  mutate(across(-ano, ~ . / usd_rate)) |>
  pivot_longer(cols = -ano, names_to = "region", values_to = "cost") |>
  mutate(
    region = recode(region,
      sudeste      = "Southeast",
      sul          = "South",
      norte        = "North",
      nordeste     = "Northeast",
      centro_oeste = "Central-West"
    ),
    region       = factor(region, levels = c("Southeast", "South", "Northeast", "Central-West", "North")),
    cost_million = cost / 1e6
  )

fig2 <- ggplot(df_cost_long, aes(x = ano, y = cost_million, fill = region)) +
  geom_area(alpha = 0.95) +
  scale_fill_manual(values = colors_region) +
  scale_y_continuous(
    name     = "Hospital costs (USD, millions)",
    sec.axis = sec_axis(~ . * usd_rate, name = "Hospital costs (BRL, millions)")
  ) +
  labs(
    title = "Annual Hospital Costs for Primary TKA by Brazilian Region",
    x     = "Year",
    fill  = ""
  ) +
  base_theme

save_fig(fig2, "Figure2_costs_regions")

# ══════════════════════════════════════════════════════════════════════════════
# Figure 3 – Mean length of stay trends by region (line chart)
# ══════════════════════════════════════════════════════════════════════════════
df_los <- read.xlsx(xlsx_path, rows = 41:58) |>
  clean_names() |>
  arrange(ano)

names(df_los)[1] <- "ano"

df_los_long <- df_los |>
  select(ano, brasil, sudeste, sul, norte, nordeste, centro_oeste) |>
  pivot_longer(cols = -ano, names_to = "region", values_to = "los") |>
  mutate(
    region = recode(region,
      brasil       = "Brazil",
      sudeste      = "Southeast",
      sul          = "South",
      norte        = "North",
      nordeste     = "Northeast",
      centro_oeste = "Central-West"
    )
  )

fig3 <- ggplot(df_los_long, aes(x = ano, y = los, color = region)) +
  geom_line(linewidth = 1.2) +
  geom_point(size = 2) +
  scale_color_manual(values = colors_los) +
  labs(
    title = "Trends in Mean Length of Stay for TKA Procedures",
    x     = "Year",
    y     = "Mean length of stay (days)",
    color = ""
  ) +
  base_theme

save_fig(fig3, "Figure3_los_trends")

# ══════════════════════════════════════════════════════════════════════════════
# Figures 4–6: Interrupted time series projections to 2050
# Model: outcome ~ time + post_break + time_post
#   time:       linear trend
#   post_break: level shift at breakpoint_year
#   time_post:  slope change after breakpoint_year
# ══════════════════════════════════════════════════════════════════════════════

build_projection_grids <- function(df, break_year) {
  df$time       <- seq_len(nrow(df))
  break_time    <- df$time[df$ano == break_year]
  df$post_break <- ifelse(df$ano >= break_year, 1, 0)
  df$time_post  <- pmax(0, df$time - break_time + 1)

  last_year    <- max(df$ano)
  future_years <- seq(last_year + 1, 2050)
  future_time  <- seq(max(df$time) + 1, length.out = length(future_years))

  base_grid <- data.frame(
    ano  = c(df$ano, future_years),
    time = c(df$time, future_time)
  )

  grid_shock <- base_grid |>
    mutate(
      post_break = ifelse(ano >= break_year, 1, 0),
      time_post  = pmax(0, time - break_time + 1)
    )

  grid_counter <- base_grid |>
    mutate(post_break = 0, time_post = 0)

  list(df = df, break_time = break_time,
       grid_shock = grid_shock, grid_counter = grid_counter)
}

make_predictions <- function(outcome, grids) {
  form  <- reformulate(c("time", "post_break", "time_post"), response = outcome)
  model <- lm(form, data = grids$df)

  shock <- cbind(grids$grid_shock,
                 as.data.frame(predict(model, newdata = grids$grid_shock, interval = "prediction"))) |>
    mutate(scenario = "Post-shock regime")

  counter <- cbind(grids$grid_counter,
                   as.data.frame(predict(model, newdata = grids$grid_counter, interval = "prediction"))) |>
    mutate(scenario = "Counterfactual scenario")

  bind_rows(shock, counter) |>
    select(ano, fit, lwr, upr, scenario)
}

# ── Figure 4 – Volume projection (Brazil) ────────────────────────────────────
vol_vars <- c("brasil", "centro_oeste", "nordeste", "norte", "sudeste", "sul", "into")

grids_vol <- build_projection_grids(
  read.xlsx(xlsx_path, rows = 1:18) |> clean_names() |> arrange(ano),
  breakpoint_year
)

all_pred_vol <- map_dfr(vol_vars, ~ make_predictions(.x, grids_vol) |> mutate(region = .x)) |>
  mutate(region = recode(region,
    brasil       = "Brazil",
    sudeste      = "Southeast",
    sul          = "South",
    norte        = "North",
    nordeste     = "Northeast",
    centro_oeste = "Central-West",
    into         = "Tertiary Reference Center"
  ))

obs_vol <- grids_vol$df |>
  select(ano, all_of(vol_vars)) |>
  pivot_longer(cols = all_of(vol_vars), names_to = "region", values_to = "value") |>
  mutate(region = recode(region,
    brasil       = "Brazil",
    sudeste      = "Southeast",
    sul          = "South",
    norte        = "North",
    nordeste     = "Northeast",
    centro_oeste = "Central-West",
    into         = "Tertiary Reference Center"
  ))

plot_region_projection <- function(reg) {
  ggplot() +
    geom_ribbon(data = all_pred_vol[all_pred_vol$region == reg, ],
                aes(x = ano, ymin = lwr, ymax = upr, fill = scenario), alpha = 0.2) +
    geom_line(data = all_pred_vol[all_pred_vol$region == reg, ],
              aes(x = ano, y = fit, color = scenario), linewidth = 1.1) +
    geom_point(data = obs_vol[obs_vol$region == reg, ],
               aes(x = ano, y = value), color = "black", size = 2) +
    geom_vline(xintercept = breakpoint_year, linetype = "dashed") +
    scale_color_manual(values = colors_scenario) +
    scale_fill_manual(values  = colors_scenario) +
    labs(
      title = paste("Temporal Trends in Primary TKA Volume –", reg),
      x     = "Year",
      y     = "Annual number of primary TKA procedures",
      color = "", fill = ""
    ) +
    base_theme
}

fig4 <- plot_region_projection("Brazil")
save_fig(fig4, "Figure4_volume_projection_Brazil")

# ── Figure 5 – Cost projection (Brazil) ──────────────────────────────────────
grids_cost <- build_projection_grids(
  read.xlsx(xlsx_path, rows = 21:38) |>
    clean_names() |>
    arrange(ano) |>
    mutate(brasil = brasil / usd_rate),   # convert BRL to USD
  breakpoint_year
)

pred_cost <- make_predictions("brasil", grids_cost)

fig5 <- ggplot() +
  geom_ribbon(data = pred_cost,
              aes(x = ano, ymin = lwr / 1e6, ymax = upr / 1e6, fill = scenario), alpha = 0.2) +
  geom_line(data = pred_cost,
            aes(x = ano, y = fit / 1e6, color = scenario), linewidth = 1.2) +
  geom_point(data = grids_cost$df,
             aes(x = ano, y = brasil / 1e6), color = "black", size = 2) +
  geom_vline(xintercept = breakpoint_year, linetype = "dashed") +
  scale_color_manual(values = colors_scenario) +
  scale_fill_manual(values  = colors_scenario) +
  scale_y_continuous(
    name     = "Total annual hospital costs (USD, millions)",
    sec.axis = sec_axis(~ . * usd_rate, name = "Total annual hospital costs (BRL, millions)")
  ) +
  labs(
    title = "Projected Hospital Costs for Primary TKA in Brazil",
    x     = "Year",
    color = "", fill = ""
  ) +
  base_theme

save_fig(fig5, "Figure5_costs_projection")

# ── Figure 6 – LOS projection (Brazil) ───────────────────────────────────────
df_los_raw <- read.xlsx(xlsx_path, rows = 41:58) |> clean_names() |> arrange(ano)
names(df_los_raw)[1] <- "ano"

grids_los <- build_projection_grids(df_los_raw, breakpoint_year)

pred_los <- make_predictions("brasil", grids_los) |>
  mutate(fit = pmax(fit, 1), lwr = pmax(lwr, 1), upr = pmax(upr, 1))  # floor at 1 day

fig6 <- ggplot() +
  geom_ribbon(data = pred_los,
              aes(x = ano, ymin = lwr, ymax = upr, fill = scenario), alpha = 0.18) +
  geom_line(data = pred_los,
            aes(x = ano, y = fit, color = scenario), linewidth = 1.2) +
  geom_point(data = grids_los$df,
             aes(x = ano, y = brasil), color = "black", size = 2) +
  geom_vline(xintercept = breakpoint_year, linetype = "dashed") +
  scale_color_manual(values = colors_scenario) +
  scale_fill_manual(values  = colors_scenario) +
  labs(
    title = "Projected Mean Length of Stay for TKA Procedures",
    x     = "Year",
    y     = "Mean length of stay (days)",
    color = "", fill = ""
  ) +
  base_theme

save_fig(fig6, "Figure6_los_projection")

message("\nAll figures saved to: ", normalizePath(output_dir))
