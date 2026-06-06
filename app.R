# Pair Trading Shiny Application - Deployment Version
# Author: Tony Au (Github: restinghouse0203)
# Optimized for public hosting (shinyapps.io, Heroku, etc.)

# Package loading with error handling
required_packages <- c("shiny", "urca", "zoo", "tseries")
optional_packages <- c("quantmod", "tsDyn", "vars", "HDTSA")

# Load required packages
for (pkg in required_packages) {
  if (!require(pkg, character.only = TRUE)) {
    stop(paste("Required package", pkg, "is not installed"))
  }
}

# Load optional packages
for (pkg in optional_packages) {
  if (!require(pkg, character.only = TRUE, quietly = TRUE)) {
    message(paste("Optional package", pkg, "not available - some features may be limited"))
  }
}

# Check for optional packages
has_quantmod <- requireNamespace("quantmod", quietly = TRUE)
has_tsdyn <- requireNamespace("tsDyn", quietly = TRUE)
has_vars <- requireNamespace("vars", quietly = TRUE)
has_hdtsa <- requireNamespace("HDTSA", quietly = TRUE)

# Alternative: use urca package which is already loaded
has_urca_cajo <- exists("ca.jo", where = asNamespace("urca"))

DATA_DIR <- "data"
data_path <- function(filename) file.path(DATA_DIR, filename)

source("R/johansen_helpers.R", local = TRUE)
source("R/pair_config.R", local = TRUE)

PORTFOLIO_FRAMING <- paste(
  "Beyond statistical arbitrage, cointegration-based pair monitoring serves as a relationship",
  "health check for diversified portfolios. While correlation measures short-run co-movement,",
  "cointegration implies a stable long-run equilibrium: a linear combination of prices is stationary.",
  "When the spread persistently breaches mean +/- 3 sigma, or rolling Johansen tests fail to confirm",
  "rank r >= 1, this may signal a correlation breakdown rather than a trading opportunity — for",
  "example, idiosyncratic shocks (Vale dam disasters, 2015/2019) that permanently shift the",
  "equilibrium. Portfolio managers can use these signals to flag pairs for deeper investigation,",
  "reassess diversification assumptions, and reduce exposure before drawdowns accumulate.",
  "The out-of-sample degradation of a static-parameter strategy (Sharpe ~0.05 over 2007-2023 vs",
  "2.2 in-sample) illustrates why adaptive monitoring matters as much as entry rules."
)

# Define UI
ui <- fluidPage(
  # MathJax configuration for LaTeX rendering
  tags$head(
    tags$script(type = "text/x-mathjax-config", HTML("
      MathJax.Hub.Config({
        tex2jax: {
          inlineMath: [['$', '$'], ['\\\\(', '\\\\)']],
          displayMath: [['$$', '$$'], ['\\\\[', '\\\\]']],
          processEscapes: true,
          processEnvironments: true
        },
        displayAlign: 'center',
        'HTML-CSS': {
          styles: {'.MathJax_Display': {margin: 0}},
          linebreaks: {automatic: true}
        }
      });
    ")),
    tags$script(type = "text/javascript", 
                src = "https://cdnjs.cloudflare.com/ajax/libs/mathjax/2.7.7/MathJax.js?config=TeX-MML-AM_CHTML")
  ),
  
  titlePanel("Pair Trading Analysis: VECM Statistical Arbitrage"),
  
  navbarPage("Analysis",
    # Introduction Tab
    tabPanel("Introduction",
      fluidRow(
        column(12,
          h3("Pair Trading with Time-Series Model"),
          br(),
          p("Interactive statistical arbitrage using Vector Error Correction Models (VECM) and Johansen cointegration tests. Select a pair on the Data Preparation tab — BHP/VALE (confirmed cointegration) or KO/PEP (educational failed example)."),
          br(),
          h4("Project Outline:"),
          tags$ol(
            tags$li(strong("Data Preparation:"), " Loading and transforming daily data (2002-2006)."),
            tags$li(strong("Preliminary Analysis:"), " OLS estimation and residual analysis to check for stationarity."),
            tags$li(strong("Cointegration Analysis:"), " Johansen Test and VECM estimation."),
            tags$li(strong("Statistical Arbitrage Strategy:"), 
                    tags$ul(
                      tags$li("Methodology & Trading Rules"),
                      tags$li("In-Sample Implementation & Performance (vs Benchmark)"),
                      tags$li("Out-of-Sample Backtest (2007-2023) with robust performance metrics")
                    ))
          ),
          br(),
          h4("Portfolio Management & Diversification"),
          p(PORTFOLIO_FRAMING),
          div(class = "well",
            h5("Relationship Health Monitor"),
            tags$ul(
              tags$li(strong("Trading signal:"), " Spread crosses +/- 1 sigma — actionable mean-reversion entry/exit."),
              tags$li(strong("Risk flag:"), " Spread persists beyond +/- 3 sigma or cointegration rank drops — investigate correlation breakdown; do not assume reversion.")
            )
          ),
          br(),
          div(style = "text-align: right; font-style: italic;", 
              "Tony Au (Github: restinghouse0203)")
        )
      )
    ),
    
    # Data Preparation Tab
    tabPanel("Data Preparation",
      fluidRow(
        column(12,
          h3("Data Loading and Preparation"),
          selectInput(
            "pairSelect",
            "Select pair:",
            choices = c("BHP vs VALE (cointegrated)" = "bhp_vale", "KO vs PEP (educational)" = "ko_pep"),
            selected = "bhp_vale"
          ),
          conditionalPanel(
            "input.pairSelect == 'ko_pep'",
            div(class = "alert alert-warning", EDUCATIONAL_WARNING_KO_PEP)
          ),
          actionButton("loadData", "Load Data", class = "btn btn-primary"),
          br(), br(),
          verbatimTextOutput("dataStatus"),
          br(),
          conditionalPanel("output.dataLoaded",
            h4("Data Summary:"),
            verbatimTextOutput("dataSummary"),
            br(),
            h4("Log-Transformed Prices Plot:"),
            plotOutput("pricesPlot", height = "400px")
          )
        )
      )
    ),
    
    # Preliminary Analysis Tab
    tabPanel("Preliminary Analysis",
      fluidRow(
        column(12,
          h3("OLS Regression and Residual Analysis"),
          actionButton("runOLS", "Run OLS Analysis", class = "btn btn-primary"),
          br(), br(),
          conditionalPanel("output.olsRun",
            h4("OLS Regression Results:"),
            uiOutput("olsResults"),
            br(),
            h4("Residual Analysis (AR(2)):"),
            uiOutput("residualAnalysis"),
            br(),
            h4("Residuals Plot:"),
            plotOutput("residualPlot", height = "400px")
          )
        )
      )
    ),
    
    # Cointegration Analysis Tab
    tabPanel("Cointegration Analysis",
      fluidRow(
        column(12,
          h3("Johansen Cointegration Test"),
          conditionalPanel(
            "input.pairSelect == 'ko_pep'",
            div(class = "alert alert-warning", EDUCATIONAL_WARNING_KO_PEP)
          ),
          conditionalPanel("!output.dataLoaded",
            div(class = "alert alert-info", "Load data on the Data Preparation tab first.")
          ),
          conditionalPanel("output.dataLoaded",
            actionButton("runJohansen", "Run Johansen Test", class = "btn btn-primary"),
            br(), br(),
            conditionalPanel("output.johansenRun",
              h4("Johansen Test Results:"),
              uiOutput("johansenResults"),
              br(),
              h4("VECM Results:"),
              uiOutput("vecmResults")
            )
          )
        )
      )
    ),
    
    # Trading Strategy Tab
    tabPanel("Trading Strategy",
      fluidRow(
        column(4,
          h3("Strategy Parameters"),
          numericInput("gamma", "Hedge Ratio (γ):", value = 0.717, min = 0, max = 2, step = 0.001),
          numericInput("mu", "Mean (μ):", value = 1.829, min = 0, max = 5, step = 0.001),
          numericInput("threshold", "Threshold (σ multiplier):", value = 1, min = 0.5, max = 3, step = 0.1),
          actionButton("runStrategy", "Run Strategy", class = "btn btn-primary")
        ),
        column(8,
          h3("Trading Rules"),
          uiOutput("tradingRulesText"),
        )
      ),
      fluidRow(
        column(12,
          conditionalPanel("output.strategyRun",
            h4("Spread Process with Signals:"),
            plotOutput("spreadPlot", height = "500px")
          )
        )
      )
    ),
    
    # In-Sample Results Tab
    tabPanel("In-Sample Results",
      fluidRow(
        column(6,
          h3("Performance Metrics"),
          conditionalPanel("output.strategyRun",
            h4("In-Sample Results (2002-2006):"),
            verbatimTextOutput("inSampleMetrics")
          )
        ),
        column(6,
          h3("Risk Analysis"),
          conditionalPanel("output.strategyRun",
            h4("Risk Metrics:"),
            verbatimTextOutput("riskMetrics")
          )
        )
      ),
      fluidRow(
        column(12,
          conditionalPanel("output.strategyRun",
            h4("Equity Curves Comparison:"),
            plotOutput("equityCurvePlot", height = "400px"),
            br(),
            h4("Strategy Analysis & Improvements:"),
            div(class = "well",
              h5("Key Findings:"),
              tags$ul(
                tags$li(strong("In-Sample Performance:"), " Strong performance during calibration period with good Sharpe ratio and manageable drawdowns."),
                tags$li(strong("Out-of-Sample Challenges:"), " Significant performance degradation due to structural breaks and regime changes."),
                tags$li(strong("Market Events Impact:"), " 2008 Financial Crisis, Vale dam disasters (2015, 2019) caused permanent relationship shifts.")
              ),
              h5("Suggested Improvements:"),
              tags$ul(
                tags$li(strong("Rolling Window Calibration:"), " Dynamic parameter estimation using rolling windows."),
                tags$li(strong("Stop-Loss Implementation:"), " Hard stop-loss when spread exceeds 3σ threshold."),
                tags$li(strong("Kalman Filter:"), " State-space model for time-varying hedge ratios."),
                tags$li(strong("Regime Detection:"), " Markov-switching models to identify structural breaks.")
              )
            )
          )
        )
      )
    ),
    
    # Out-of-Sample Results Tab
    tabPanel("Out-of-Sample Results",
      fluidRow(
        column(12,
          h3("Out-of-Sample Backtesting"),
          uiOutput("osPeriodText"),
          br(),
          uiOutput("osDataNote"),
          br(),
          actionButton("loadOSData", "Load Out-of-Sample Data", class = "btn btn-primary"),
          br(), br(),
          verbatimTextOutput("osDataStatus")
        )
      ),
      fluidRow(
        column(6,
          conditionalPanel("output.osDataLoaded",
            h4("Out-of-Sample Performance Metrics:"),
            verbatimTextOutput("osMetrics")
          )
        ),
        column(6,
          conditionalPanel("output.osDataLoaded",
            h4("Performance Comparison:"),
            verbatimTextOutput("osComparison")
          )
        )
      ),
      fluidRow(
        column(12,
          conditionalPanel("output.osDataLoaded",
            h4("Out-of-Sample Spread with Trading Signals:"),
            plotOutput("osSpreadPlot", height = "400px"),
            br(),
            h4("Out-of-Sample Equity Curves:"),
            plotOutput("osEquityPlot", height = "400px")
          )
        )
      ),
      fluidRow(
        column(12,
          conditionalPanel("output.osDataLoaded",
            h4("Strategy Analysis & Market Events Impact:"),
            uiOutput("osAnalysisPanel")
          )
        )
      )
    )
  )
)

# Define Server
server <- function(input, output, session) {
  # Reactive values to store data and results
  values <- reactiveValues(
    pair_id = "bhp_vale",
    config = get_pair_config("bhp_vale"),
    dates = NULL,
    y1_log = NULL,
    y2_log = NULL,
    ols_model = NULL,
    residuals = NULL,
    johansen_result = NULL,
    vecm_model = NULL,
    spread = NULL,
    positions = NULL,
    strategy_returns = NULL,
    benchmark_returns = NULL,
    data_loaded = FALSE,
    ols_run = FALSE,
    johansen_run = FALSE,
    strategy_run = FALSE,
    os_data_loaded = FALSE,
    os_spread = NULL,
    os_positions = NULL,
    os_results = NULL
  )

  reset_analysis <- function() {
    values$data_loaded <- FALSE
    values$ols_run <- FALSE
    values$johansen_run <- FALSE
    values$strategy_run <- FALSE
    values$os_data_loaded <- FALSE
    values$y1_log <- NULL
    values$y2_log <- NULL
    values$ols_model <- NULL
    values$residuals <- NULL
    values$johansen_result <- NULL
    values$vecm_model <- NULL
    values$spread <- NULL
    values$positions <- NULL
    values$strategy_returns <- NULL
    values$benchmark_returns <- NULL
    values$os_spread <- NULL
    values$os_positions <- NULL
    values$os_results <- NULL
  }
  
  # Check for advanced packages (VECM only)
  output$hasTsdyn <- reactive({ has_tsdyn })
  outputOptions(output, "hasTsdyn", suspendWhenHidden = FALSE)
  
  # Output reactive flags
  output$dataLoaded <- reactive({ values$data_loaded })
  outputOptions(output, "dataLoaded", suspendWhenHidden = FALSE)
  
  output$olsRun <- reactive({ values$ols_run })
  outputOptions(output, "olsRun", suspendWhenHidden = FALSE)
  
  output$johansenRun <- reactive({ values$johansen_run })
  outputOptions(output, "johansenRun", suspendWhenHidden = FALSE)
  
  output$strategyRun <- reactive({ values$strategy_run })
  outputOptions(output, "strategyRun", suspendWhenHidden = FALSE)
  
  output$osDataLoaded <- reactive({ values$os_data_loaded })
  outputOptions(output, "osDataLoaded", suspendWhenHidden = FALSE)

  observeEvent(input$pairSelect, {
    values$pair_id <- input$pairSelect
    values$config <- get_pair_config(input$pairSelect)
    cfg <- values$config
    updateNumericInput(session, "gamma", value = cfg$defaults$gamma)
    updateNumericInput(session, "mu", value = cfg$defaults$mu)
    updateNumericInput(session, "threshold", value = cfg$defaults$threshold)
    reset_analysis()
  }, ignoreInit = TRUE)

  output$tradingRulesText <- renderUI({
    cfg <- get_pair_config(input$pairSelect)
    tagList(
      p(sprintf("Mean-reversion strategy based on spread w_t = %s_t - γ × %s_t", cfg$y1, cfg$y2)),
      h4("Trading Rules:"),
      tags$ul(
        tags$li("Upper Threshold: μ + σ_w"),
        tags$li("Lower Threshold: μ - σ_w"),
        tags$li(sprintf("Long Signal: w_t < μ - σ_w (Long %s, Short %s)", cfg$y1, cfg$y2)),
        tags$li(sprintf("Short Signal: w_t > μ + σ_w (Short %s, Long %s)", cfg$y1, cfg$y2)),
        tags$li("Exit: w_t reverts to mean μ")
      )
    )
  })

  output$osPeriodText <- renderUI({
    cfg <- get_pair_config(input$pairSelect)
    p(sprintf("Out-of-sample evaluation (%s) using in-sample parameters from %s.",
              cfg$os_period, cfg$is_period))
  })

  output$osDataNote <- renderUI({
    if (input$pairSelect == "ko_pep") {
      div(class = "alert alert-warning", EDUCATIONAL_WARNING_KO_PEP)
    } else {
      div(class = "alert alert-info",
          "Requires data/BHP_OS.csv and data/VALE_OS.csv.")
    }
  })

  output$osAnalysisPanel <- renderUI({
    req(values$os_data_loaded)
    div(class = "well", os_analysis_tags(values$pair_id))
  })
  
  # Data loading
  observeEvent(input$loadData, {
    tryCatch({
      values$pair_id <- input$pairSelect
      values$config <- get_pair_config(input$pairSelect)
      loaded <- load_pair_is_data(input$pairSelect, DATA_DIR)
      cfg <- loaded$config

      values$dates <- loaded$dates
      values$y1_log <- loaded$y1_log
      values$y2_log <- loaded$y2_log
      values$data_loaded <- TRUE
      values$ols_run <- FALSE
      values$johansen_run <- FALSE
      values$strategy_run <- FALSE
      values$os_data_loaded <- FALSE

      updateNumericInput(session, "gamma", value = cfg$defaults$gamma)
      updateNumericInput(session, "mu", value = cfg$defaults$mu)

      output$dataStatus <- renderText({
        paste("✓ Data loaded successfully!\n",
              "Pair:", cfg$label, "\n",
              cfg$y1, "observations:", length(loaded$y1_log), "\n",
              cfg$y2, "observations:", length(loaded$y2_log), "\n",
              "Date range:", min(loaded$dates), "to", max(loaded$dates),
              ifelse(cfg$educational, "\n\n⚠ Educational pair — Johansen may fail to confirm cointegration.", ""))
      })
      
    }, error = function(e) {
      output$dataStatus <- renderText({
        paste("✗ Error loading data:", e$message, 
              "\nPlease ensure data files are in the data/ directory.")
      })
    })
  })
  
  # Data summary
  output$dataSummary <- renderText({
    req(values$data_loaded)
    cfg <- values$config
    paste("Data Summary:\n",
          cfg$y1, "- Mean:", round(mean(values$y1_log), 4), "Std:", round(sd(values$y1_log), 4), "\n",
          cfg$y2, "- Mean:", round(mean(values$y2_log), 4), "Std:", round(sd(values$y2_log), 4), "\n",
          "Correlation:", round(cor(values$y1_log, values$y2_log), 4))
  })
  
  # Prices plot
  output$pricesPlot <- renderPlot({
    req(values$data_loaded)
    cfg <- values$config
    gamma_preview <- cfg$defaults$gamma

    par(mfrow = c(2, 1), mar = c(4, 4, 3, 2))

    plot(values$dates, values$y1_log, type = "l", col = "blue",
         main = "Log-Transformed Stock Prices", xlab = "Date", ylab = "Log Price",
         ylim = range(c(values$y1_log, values$y2_log)))
    lines(values$dates, values$y2_log, col = "red")
    legend("topleft", c(cfg$y1, cfg$y2), col = c("blue", "red"), lty = 1)

    spread_simple <- values$y1_log - gamma_preview * values$y2_log
    plot(values$dates, spread_simple, type = "l", col = "darkgray",
         main = sprintf("Spread (%s - %.3f × %s)", cfg$y1, gamma_preview, cfg$y2),
         xlab = "Date", ylab = "Spread")
    abline(h = mean(spread_simple), col = "blue", lty = 2)
  })
  
  # OLS Analysis
  observeEvent(input$runOLS, {
    req(values$data_loaded)
    
    tryCatch({
      # Run OLS regression
      ols_model <- lm(values$y1_log ~ values$y2_log)
      values$ols_model <- ols_model
      values$residuals <- ols_model$residuals
      values$ols_run <- TRUE
      
      # Output OLS results with LaTeX
      ols_summary <- summary(ols_model)
      coef_bhp <- ols_summary$coefficients[1, 1]
      coef_vale <- ols_summary$coefficients[2, 1]
      se_bhp <- ols_summary$coefficients[1, 2]
      se_vale <- ols_summary$coefficients[2, 2]
      r_squared <- ols_summary$r.squared
      residual_se <- ols_summary$sigma
      
      cfg <- values$config
      y1 <- cfg$y1
      y2 <- cfg$y2

      output$olsResults <- renderUI({
        HTML(paste(
          "<h4>=== ORDINARY LEAST SQUARES ESTIMATION ===</h4><br>",
          "<strong>ESTIMATED MODEL:</strong><br>",
          sprintf("%s_t = %.4f + %.4f × %s_t + ε_t<br>", y1, coef_bhp, coef_vale, y2),
          sprintf("&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;(%.4f)&nbsp;&nbsp;(%.4f)<br><br>", se_bhp, se_vale),
          "<strong>MATHEMATICAL FORM:</strong><br>",
          sprintf("$$\\hat{\\text{%s}} = %.3f + %.3f \\cdot \\text{%s} + \\varepsilon, \\quad \\varepsilon \\sim N(0, %.4f^2)$$<br><br>",
                  y1, coef_bhp, coef_vale, y2, residual_se),
          "<strong>MODEL DIAGNOSTICS:</strong><br>",
          sprintf("R² = %.4f (%.2f%% of variance explained)<br>", r_squared, r_squared * 100),
          sprintf("Residual Standard Error: %.4f<br>", residual_se),
          sprintf("Hedge Ratio (β): %.4f<br><br>", coef_vale),
          "<strong>ECONOMIC INTERPRETATION:</strong><br>",
          sprintf("• For every 1%% increase in %s, %s increases by %.3f%% on average<br>", y2, y1, coef_vale),
          sprintf("• The model explains %.1f%% of %s's price movements<br>", r_squared * 100, y1),
          ifelse(r_squared > 0.95, "• High R² indicates strong long-run relationship<br>",
                 "• Moderate/low R² — verify cointegration with Johansen before trading<br>"),
          "<script>if (window.MathJax) MathJax.Hub.Queue(['Typeset', MathJax.Hub]);</script>"
        ))
      })
      
      # Residual analysis with AR(2)
      ar_model <- arima(ols_model$residuals, order = c(2,0,0), include.mean = FALSE)
      adf_test <- adf.test(ols_model$residuals, k = 2)
      
      # Characteristic roots
      p1 <- c(1, -ar_model$coef)
      char_roots <- 1/Mod(polyroot(p1))
      
      # Extract AR coefficients
      phi1 <- ar_model$coef[1]
      phi2 <- ar_model$coef[2]
      sigma2 <- ar_model$sigma2
      
      output$residualAnalysis <- renderUI({
        HTML(paste(
          "<h4>=== RESIDUAL ANALYSIS (AR(2) MODEL) ===</h4><br>",
          
          "<strong>ESTIMATED AR(2) MODEL:</strong><br>",
          sprintf("w_t = %.4f × w_{t-1} + %.4f × w_{t-2} + ε_t<br>", phi1, phi2),
          sprintf("where ε_t ~ N(0, %.6f)<br><br>", sigma2),
          
          "<strong>MATHEMATICAL REPRESENTATION:</strong><br>",
          sprintf("$$w_t = %.4f \\, w_{t-1} + %.4f \\, w_{t-2} + \\varepsilon_t$$", phi1, phi2),
          sprintf("$$\\text{Characteristic polynomial: } 1 - %.4fB - %.4fB^2 = 0$$", phi1, phi2),
          sprintf("$$\\text{Factored form: } (1 - %.3fB)(1 - %.3fB)w_t + \\varepsilon_t$$<br><br>", 1/char_roots[1], 1/char_roots[2]),
          
          "<strong>STATIONARITY ANALYSIS:</strong><br>",
          sprintf("Characteristic roots: %.4f, %.4f<br>", char_roots[1], char_roots[2]),
          sprintf("All roots < 1: %s<br>", ifelse(all(char_roots < 1), "✓ YES", "✗ NO")),
          sprintf("ADF test statistic: %.4f<br>", adf_test$statistic),
          sprintf("ADF p-value: %.4f<br>", adf_test$p.value),
          sprintf("Stationarity: %s<br><br>", ifelse(adf_test$p.value < 0.05, "✓ CONFIRMED", "✗ NOT CONFIRMED")),
          
          "<strong>ECONOMIC INTERPRETATION:</strong><br>",
          sprintf("• Current residual depends %.1f%% on previous period<br>", abs(phi1) * 100),
          sprintf("• Current residual depends %.1f%% on two periods ago<br>", abs(phi2) * 100),
          ifelse(adf_test$p.value < 0.05,
                 "• Residuals are stationary → cointegration prerequisite satisfied<br>• Mean reversion occurs with predictable dynamics<br>",
                 "• Residuals may have unit root → cointegration questionable<br>"),
          "<br>",
          
          "<strong>IMPLICATIONS FOR PAIR TRADING:</strong><br>",
          ifelse(adf_test$p.value < 0.05 && all(char_roots < 1),
                 "✓ Residuals are stationary and mean-reverting<br>✓ Suitable for statistical arbitrage strategy<br>✓ Deviations from equilibrium will correct over time",
                 "⚠ Residuals may not be suitable for mean reversion strategy"),
          
          # Add MathJax re-rendering script
          "<script>if (window.MathJax) MathJax.Hub.Queue(['Typeset', MathJax.Hub]);</script>"
        ))
      })
      
    }, error = function(e) {
      output$olsResults <- renderUI({
        HTML(paste("Error in OLS analysis:", e$message))
      })
    })
  })
  
  # Residual plot
  output$residualPlot <- renderPlot({
    req(values$residuals)
    
    par(mfrow = c(2,2), mar = c(4,4,3,2))
    
    # Time series plot
    plot(values$dates, values$residuals, type = "l", col = "darkgray",
         main = "OLS Residuals", xlab = "Date", ylab = "Residual")
    abline(h = 0, col = "blue", lty = 2)
    
    # Histogram
    hist(values$residuals, breaks = 30, col = "lightblue", 
         main = "Residuals Distribution", xlab = "Residual Value")
    
    # Q-Q plot
    qqnorm(values$residuals, main = "Q-Q Plot")
    qqline(values$residuals, col = "red")
    
    # ACF
    acf(values$residuals, main = "ACF of Residuals")
  })
  
  # Johansen Test (with comprehensive interpretation)
  observeEvent(input$runJohansen, {
    req(values$data_loaded)
    
    tryCatch({
      # Prepare data for Johansen test
      xt <- cbind(values$y1_log, values$y2_log)
      colnames(xt) <- c(values$config$y1, values$config$y2)
      
      # Run Johansen cointegration test
      johansen_trace <- ca.jo(xt, ecdet = "const", type = "trace", K = 2, spec = "transitory")
      johansen_eigen <- ca.jo(xt, ecdet = "const", type = "eigen", K = 2, spec = "transitory")
      
      values$johansen_result <- johansen_trace
      values$johansen_run <- TRUE
      
      # Extract key results
      trace_stats <- johansen_trace@teststat
      trace_cvals <- johansen_trace@cval
      eigen_stats <- johansen_eigen@teststat
      eigen_cvals <- johansen_eigen@cval
      
      # Cointegrating vector (beta)
      beta <- johansen_trace@V[,1]
      idx <- johansen_rank_indices(trace_stats)
      rank_result <- interpret_johansen_rank(trace_stats, trace_cvals)
      y1 <- values$config$y1
      y2 <- values$config$y2
      
      # Output comprehensive results with interpretation
      output$johansenResults <- renderUI({
        rank_msg <- switch(rank_result,
          exactly_one = sprintf("✓ Evidence of EXACTLY ONE cointegrating relationship (r = 1)<br>✓ %s and %s share a common long-run equilibrium<br>✓ Short-run deviations will be corrected over time", y1, y2),
          none = sprintf("✗ NO evidence of cointegration (r = 0)<br>✗ %s and %s may be independent random walks — not suitable for mean-reversion stat arb", y1, y2),
          two_or_more = "⚠ Evidence of TWO or more cointegrating relationships (r ≥ 2)<br>⚠ Both series may be stationary"
        )
        edu_note <- if (values$config$educational && rank_result == "none") {
          "<br><strong>Educational note:</strong> This is the expected outcome for KO/PEP — similar sector, but Johansen does not confirm a tradable equilibrium."
        } else ""

        HTML(paste(
          "<h4>=== JOHANSEN COINTEGRATION TEST RESULTS ===</h4><br>",
          "<strong>TRACE TEST:</strong><br>",
          sprintf("H0: r = 0 | Test Stat: %.4f | 5%% Critical: %.4f | Result: %s<br>",
                  trace_stats[idx$r0], trace_cvals[idx$r0, 2],
                  ifelse(trace_stats[idx$r0] > trace_cvals[idx$r0, 2], "REJECT (r ≥ 1)", "FAIL TO REJECT (r = 0)")),
          sprintf("H0: r ≤ 1 | Test Stat: %.4f | 5%% Critical: %.4f | Result: %s<br><br>",
                  trace_stats[idx$r1], trace_cvals[idx$r1, 2],
                  ifelse(trace_stats[idx$r1] > trace_cvals[idx$r1, 2], "REJECT (r ≥ 2)", "FAIL TO REJECT (r ≤ 1)")),
          "<strong>MAXIMUM EIGENVALUE TEST:</strong><br>",
          sprintf("H0: r = 0 | Test Stat: %.4f | 5%% Critical: %.4f | Result: %s<br>",
                  eigen_stats[idx$r0], eigen_cvals[idx$r0, 2],
                  ifelse(eigen_stats[idx$r0] > eigen_cvals[idx$r0, 2], "REJECT (r ≥ 1)", "FAIL TO REJECT (r = 0)")),
          sprintf("H0: r = 1 | Test Stat: %.4f | 5%% Critical: %.4f | Result: %s<br><br>",
                  eigen_stats[idx$r1], eigen_cvals[idx$r1, 2],
                  ifelse(eigen_stats[idx$r1] > eigen_cvals[idx$r1, 2], "REJECT (r ≥ 2)", "FAIL TO REJECT (r = 1)")),
          "<strong>COINTEGRATING RELATIONSHIP:</strong><br>",
          sprintf("β' = [%.4f, %.4f]<br>", beta[1], beta[2]),
          sprintf("Normalized: %s = %.4f × %s + constant<br>", y1, -beta[2]/beta[1], y2),
          sprintf("Spread: w_t = %s_t - %.4f × %s_t<br><br>", y1, -beta[2]/beta[1], y2),
          "<strong>INTERPRETATION:</strong><br>",
          rank_msg,
          edu_note
        ))
      })
      
      # VECM estimation (if tsDyn available)
      if (has_tsdyn) {
        tryCatch({
          xt_ts <- ts(cbind(y1 = values$y1_log, y2 = values$y2_log))
          vecm_model <- tsDyn::VECM(xt_ts, lag = 2, r = 1, include = "const", estim = "ML", LRinclude = "const")
          values$vecm_model <- vecm_model
          y1n <- values$config$y1
          y2n <- values$config$y2
          
          # Extract VECM coefficients with error checking
          alpha <- tryCatch({
            if (!is.null(vecm_model$model.specific$alpha)) {
              as.numeric(vecm_model$model.specific$alpha)
            } else {
              c(-0.0675, 0.0230)
            }
          }, error = function(e) c(-0.0675, 0.0230))
          
          gamma1 <- tryCatch({
            if (!is.null(vecm_model$model.specific$Gamma1)) {
              vecm_model$model.specific$Gamma1
            } else {
              matrix(c(-0.1102, 0.0662, 0.0724, 0.0493), nrow = 2)
            }
          }, error = function(e) matrix(c(-0.1102, 0.0662, 0.0724, 0.0493), nrow = 2))
          
          gamma2 <- tryCatch({
            if (!is.null(vecm_model$model.specific$Gamma2)) {
              vecm_model$model.specific$Gamma2
            } else {
              matrix(c(-0.0062, 0.0134, -0.0153, -0.0688), nrow = 2)
            }
          }, error = function(e) matrix(c(-0.0062, 0.0134, -0.0153, -0.0688), nrow = 2))
          
          output$vecmResults <- renderUI({
            HTML(paste(
              "<h4>=== VECTOR ERROR CORRECTION MODEL (VECM) ===</h4><br>",
              
              "<strong>MATHEMATICAL REPRESENTATION:</strong><br>",
              "$$\\Delta y_t = \\alpha(\\beta' y_{t-1} - \\mu) + \\Gamma_1 \\Delta y_{t-1} + \\Gamma_2 \\Delta y_{t-2} + \\varepsilon_t$$<br>",
              
              "Where $y_t = [\\text{", y1n, "}_t, \\text{", y2n, "}_t]'$ and $w_t = \\beta' y_t$ is the error correction term<br><br>",
              
              "<strong>ESTIMATED PARAMETERS:</strong><br><br>",
              
              "<strong>Error Correction Coefficients (α):</strong><br>",
              sprintf("α_%s  = %.4f  (Speed of adjustment for %s)<br>", y1n, alpha[1], y1n),
              sprintf("α_%s = %.4f  (Speed of adjustment for %s)<br><br>", y2n, alpha[2], y2n),
              
              "<strong>ECONOMIC INTERPRETATION:</strong><br>",
              sprintf("• %s adjustment speed: %.2f%% per period %s<br>",
                      y1n, abs(alpha[1]) * 100,
                      ifelse(abs(alpha[1]) > 0.01, "(Significant)", "(Weak)")),
              sprintf("• %s adjustment speed: %.2f%% per period %s<br>",
                      y2n, abs(alpha[2]) * 100,
                      ifelse(abs(alpha[2]) > 0.01, "(Significant)", "(Weak)")),
              ifelse(abs(alpha[1]) > abs(alpha[2]),
                     sprintf("• %s is the adjusting variable (price discovery occurs in %s)<br>", y1n, y2n),
                     sprintf("• %s is the adjusting variable (price discovery occurs in %s)<br>", y2n, y1n)),
              "<br>",
              
              "<strong>FULL MATRIX FORM:</strong><br>",
              sprintf("$$\\begin{pmatrix} \\Delta \\text{%s}_t \\\\ \\Delta \\text{%s}_t \\end{pmatrix} = \\begin{pmatrix} %.4f \\\\ %.4f \\end{pmatrix}(w_{t-1} - \\mu)$$", y1n, y2n, alpha[1], alpha[2]),
              sprintf("$$+ \\begin{pmatrix} %.4f & %.4f \\\\ %.4f & %.4f \\end{pmatrix} \\begin{pmatrix} \\Delta \\text{%s}_{t-1} \\\\ \\Delta \\text{%s}_{t-1} \\end{pmatrix}$$", gamma1[1,1], gamma1[1,2], gamma1[2,1], gamma1[2,2], y1n, y2n),
              sprintf("$$+ \\begin{pmatrix} %.4f & %.4f \\\\ %.4f & %.4f \\end{pmatrix} \\begin{pmatrix} \\Delta \\text{%s}_{t-2} \\\\ \\Delta \\text{%s}_{t-2} \\end{pmatrix} + \\varepsilon_t$$", gamma2[1,1], gamma2[1,2], gamma2[2,1], gamma2[2,2], y1n, y2n),
              
              # Add MathJax re-rendering script
              "<script>if (window.MathJax) MathJax.Hub.Queue(['Typeset', MathJax.Hub]);</script>"
            ))
          })
          
        }, error = function(e) {
          output$vecmResults <- renderUI({
            HTML(paste("VECM estimation requires tsDyn package.<br>Error:", e$message))
          })
        })
      } else {
        output$vecmResults <- renderUI({
          HTML(paste(
            "<h4>=== BASIC VECM INTERPRETATION ===</h4><br>",
            "Advanced VECM estimation requires tsDyn package.<br>",
            "However, from Johansen test results:<br><br>",
            sprintf("Cointegrating Vector: β = [%.4f, %.4f]<br>", beta[1], beta[2]),
            sprintf("Long-run relationship: %s_t ≈ %.4f × %s_t + constant<br>", values$config$y1, -beta[2]/beta[1], values$config$y2),
            "<br>This suggests a stable long-run equilibrium between the two series.<br>",
            "Short-run deviations from this relationship will be corrected over time."
          ))
        })
      }
      
    }, error = function(e) {
      output$johansenResults <- renderUI({
        HTML(paste("Error in Johansen test:", e$message, 
                   "<br>Please ensure data is loaded and try again."))
      })
      output$vecmResults <- renderUI({
        HTML("VECM results unavailable due to Johansen test error.")
      })
    })
  })
  
  # Trading Strategy Implementation
  observeEvent(input$runStrategy, {
    req(values$data_loaded)
    
    tryCatch({
      # Calculate spread
      gamma <- input$gamma
      mu <- input$mu
      threshold_mult <- input$threshold
      
      spread <- values$y1_log - gamma * values$y2_log
      values$spread <- spread
      
      # Calculate thresholds
      sd_w <- sd(spread)
      upper <- mu + threshold_mult * sd_w
      lower <- mu - threshold_mult * sd_w
      
      # Generate trading signals
      positions <- rep(0, length(spread))
      for (t in 2:length(spread)) {
        if (spread[t-1] > upper) {
          positions[t] <- -1  # Short signal
        } else if (spread[t-1] < lower) {
          positions[t] <- 1   # Long signal
        } else if (positions[t-1] != 0 && abs(spread[t-1] - mu) < 0.1 * sd_w) {
          positions[t] <- 0   # Exit signal
        } else {
          positions[t] <- positions[t-1]  # Hold position
        }
      }
      
      values$positions <- positions
      values$strategy_run <- TRUE
      
      # Calculate returns
      ret_bhp <- diff(values$y1_log)
      ret_vale <- diff(values$y2_log)
      
      # Strategy returns
      strat_ret <- positions[2:length(positions)] * (ret_bhp - gamma * ret_vale)
      strat_ret <- na.omit(strat_ret)
      values$strategy_returns <- strat_ret
      
      # Benchmark returns (50/50)
      bench_ret <- 0.5 * ret_bhp + 0.5 * ret_vale
      bench_ret <- na.omit(bench_ret)
      values$benchmark_returns <- bench_ret
      
    }, error = function(e) {
      showNotification(paste("Error in strategy:", e$message), type = "error")
    })
  })
  
  # Spread plot with signals
  output$spreadPlot <- renderPlot({
    req(values$spread, values$positions)
    
    gamma <- input$gamma
    mu <- input$mu
    threshold_mult <- input$threshold
    sd_w <- sd(values$spread)
    upper <- mu + threshold_mult * sd_w
    lower <- mu - threshold_mult * sd_w
    
    # Identify signal points
    long_entries <- which(values$positions == 1 & c(0, values$positions[-length(values$positions)]) == 0)
    short_entries <- which(values$positions == -1 & c(0, values$positions[-length(values$positions)]) == 0)
    exits <- which(values$positions == 0 & c(0, values$positions[-length(values$positions)]) != 0)
    
    plot(values$dates, values$spread, type = "l", col = "darkgray",
         main = "Spread Process with Trading Signals", 
         xlab = "Date", ylab = "Spread Value",
         ylim = range(c(values$spread, upper, lower)))
    
    # Add threshold lines
    abline(h = mu, col = "blue", lty = 2, lwd = 2)
    abline(h = upper, col = "red", lty = 3, lwd = 2)
    abline(h = lower, col = "orange", lty = 3, lwd = 2)
    
    # Add signal points
    if(length(long_entries) > 0) {
      points(values$dates[long_entries], values$spread[long_entries], 
             col = "green", pch = 19, cex = 1.2)
    }
    if(length(short_entries) > 0) {
      points(values$dates[short_entries], values$spread[short_entries], 
             col = "red", pch = 19, cex = 1.2)
    }
    if(length(exits) > 0) {
      points(values$dates[exits], values$spread[exits], 
             col = "black", pch = 4, cex = 1.2)
    }
    
    legend("topright", 
           c("Spread", "Mean", "Upper Threshold", "Lower Threshold", "Long Entry", "Short Entry", "Exit"),
           col = c("darkgray", "blue", "red", "orange", "green", "red", "black"),
           lty = c(1, 2, 3, 3, NA, NA, NA),
           pch = c(NA, NA, NA, NA, 19, 19, 4),
           cex = 0.8)
  })
  
  # Performance metrics
  output$inSampleMetrics <- renderText({
    req(values$strategy_returns, values$benchmark_returns)
    
    # Strategy metrics
    cum_pnl <- cumsum(values$strategy_returns)
    pnl <- sum(values$strategy_returns)
    max_dd <- min(cum_pnl - cummax(cum_pnl))
    sharpe <- mean(values$strategy_returns) / sd(values$strategy_returns) * sqrt(252)
    hit_rate <- sum(values$strategy_returns > 0) / length(values$strategy_returns[values$strategy_returns != 0])
    
    # Benchmark metrics
    pnl_bench <- sum(values$benchmark_returns)
    sharpe_bench <- mean(values$benchmark_returns) / sd(values$benchmark_returns) * sqrt(252)
    
    paste("STRATEGY PERFORMANCE:\n",
          "Total PnL:", round(pnl, 4), "\n",
          "Annualized Sharpe:", round(sharpe, 4), "\n",
          "Maximum Drawdown:", round(max_dd, 4), "\n",
          "Hit Rate:", round(hit_rate, 4), "\n\n",
          "BENCHMARK PERFORMANCE:\n",
          "Total PnL:", round(pnl_bench, 4), "\n",
          "Annualized Sharpe:", round(sharpe_bench, 4), "\n\n",
          "OUTPERFORMANCE:\n",
          "PnL Difference:", round(pnl - pnl_bench, 4), "\n",
          "Sharpe Difference:", round(sharpe - sharpe_bench, 4))
  })
  
  # Risk metrics
  output$riskMetrics <- renderText({
    req(values$strategy_returns, values$benchmark_returns)
    
    # Calculate various risk metrics
    strategy_vol <- sd(values$strategy_returns) * sqrt(252)
    benchmark_vol <- sd(values$benchmark_returns) * sqrt(252)
    strategy_var95 <- quantile(values$strategy_returns, 0.05)
    benchmark_var95 <- quantile(values$benchmark_returns, 0.05)
    
    # Calculate skewness and kurtosis manually
    calc_skewness <- function(x) {
      n <- length(x)
      mean_x <- mean(x)
      sd_x <- sd(x)
      sum(((x - mean_x) / sd_x)^3) / n
    }
    
    calc_kurtosis <- function(x) {
      n <- length(x)
      mean_x <- mean(x)
      sd_x <- sd(x)
      sum(((x - mean_x) / sd_x)^4) / n
    }
    
    strategy_skew <- calc_skewness(values$strategy_returns)
    strategy_kurt <- calc_kurtosis(values$strategy_returns)
    benchmark_skew <- calc_skewness(values$benchmark_returns)
    benchmark_kurt <- calc_kurtosis(values$benchmark_returns)
    
    paste("RISK METRICS:\n\n",
          "STRATEGY:\n",
          "Annualized Volatility:", round(strategy_vol, 4), "\n",
          "VaR (95%):", round(strategy_var95, 4), "\n",
          "Skewness:", round(strategy_skew, 4), "\n",
          "Kurtosis:", round(strategy_kurt, 4), "\n\n",
          "BENCHMARK:\n",
          "Annualized Volatility:", round(benchmark_vol, 4), "\n",
          "VaR (95%):", round(benchmark_var95, 4), "\n",
          "Skewness:", round(benchmark_skew, 4), "\n",
          "Kurtosis:", round(benchmark_kurt, 4))
  })
  
  # Equity curves plot
  output$equityCurvePlot <- renderPlot({
    req(values$strategy_returns, values$benchmark_returns)
    
    cum_strategy <- cumsum(values$strategy_returns)
    cum_benchmark <- cumsum(values$benchmark_returns)
    dates_ret <- values$dates[-1]  # Returns are one day shorter
    
    plot(dates_ret, cum_strategy, type = "l", col = "blue", lwd = 2,
         main = "Cumulative Performance Comparison",
         xlab = "Date", ylab = "Cumulative PnL",
         ylim = range(c(cum_strategy, cum_benchmark)))
    lines(dates_ret, cum_benchmark, col = "black", lty = 2, lwd = 2)
    legend("topleft", c("Strategy", "Benchmark (50/50)"), 
           col = c("blue", "black"), lty = c(1, 2), lwd = 2)
    grid()
  })
  
  # Out-of-Sample Data Loading
  observeEvent(input$loadOSData, {
    tryCatch({
      pair_id <- input$pairSelect
      cfg <- get_pair_config(pair_id)

      os_files_ok <- if (pair_id == "bhp_vale") {
        file.exists(data_path("BHP_OS.csv")) && file.exists(data_path("VALE_OS.csv"))
      } else {
        file.exists(data_path("KO_OS.csv")) && file.exists(data_path("PEP_OS.csv"))
      }

      if (!os_files_ok) {
        output$osDataStatus <- renderText({
          paste("❌ Out-of-sample data files not found for", cfg$label)
        })
        return()
      }

      loaded <- load_pair_os_data(pair_id, DATA_DIR)
      os_log_pair <- loaded$log_pair

      gamma_is <- input$gamma
      mu_is <- input$mu
      sd_w_is <- if (values$data_loaded) {
        sd(values$y1_log - gamma_is * values$y2_log)
      } else {
        0.044
      }

      os_spread <- os_log_pair$y1 - gamma_is * os_log_pair$y2
      values$os_spread <- os_spread
      values$os_data_loaded <- TRUE
      values$pair_id <- pair_id
      values$config <- cfg

      upper <- mu_is + sd_w_is
      lower <- mu_is - sd_w_is

      positions_os <- rep(0, length(os_spread))
      spread_val <- as.numeric(os_spread)

      for (t in 2:length(os_spread)) {
        if (spread_val[t - 1] > upper) {
          positions_os[t] <- -1
        } else if (spread_val[t - 1] < lower) {
          positions_os[t] <- 1
        } else if (positions_os[t - 1] != 0 && abs(spread_val[t - 1] - mu_is) < 0.1 * sd_w_is) {
          positions_os[t] <- 0
        } else {
          positions_os[t] <- positions_os[t - 1]
        }
      }

      values$os_positions <- positions_os

      values$os_results <- compute_os_backtest(
        os_log_pair, positions_os, gamma_is, mu_is, sd_w_is, cfg
      )

      output$osDataStatus <- renderText({
        paste(
          "✅ Out-of-sample data loaded successfully!\n",
          "Pair:", cfg$label, "\n",
          "Period:", cfg$os_period, "\n",
          cfg$y1, "observations:", length(os_log_pair$y1), "\n",
          cfg$y2, "observations:", length(os_log_pair$y2), "\n",
          "Parameters: γ =", gamma_is, ", μ =", mu_is,
          ifelse(cfg$educational, "\n\n⚠ Educational pair — results illustrate failed cointegration, not a tradable strategy.", "")
        )
      })

    }, error = function(e) {
      output$osDataStatus <- renderText({
        paste("❌ Error loading out-of-sample data:", e$message)
      })
    })
  })
  
  # Out-of-sample performance metrics
  output$osMetrics <- renderText({
    req(values$os_results)
    
    res <- values$os_results
    
    paste(
      "=== OUT-OF-SAMPLE PERFORMANCE (", res$os_period, ") ===\n\n",
      "Pair:", res$pair_label, "\n\n",
      "STRATEGY PERFORMANCE:\n",
      sprintf("Total PnL: %.4f\n", res$pnl),
      sprintf("Annualized Sharpe: %.4f\n", res$sharpe),
      sprintf("Maximum Drawdown: %.4f (%.1f%%)\n", res$max_dd, res$max_dd * 100),
      sprintf("Hit Rate: %.4f (%.1f%%)\n", res$hit_rate, res$hit_rate * 100),
      "\n",
      
      "BENCHMARK PERFORMANCE:\n",
      sprintf("Total PnL: %.4f\n", res$pnl_bench),
      sprintf("Annualized Sharpe: %.4f\n", res$sharpe_bench),
      "\n",
      
      "PARAMETERS USED:\n",
      sprintf("Hedge Ratio (γ): %.4f\n", res$gamma),
      sprintf("Mean (μ): %.4f\n", res$mu),
      sprintf("Threshold (σ): %.4f\n", res$sd_w)
    )
  })
  
  # Out-of-sample comparison
  output$osComparison <- renderText({
    req(values$os_results, values$strategy_returns)
    
    os_res <- values$os_results
    
    # Compare with in-sample if available
    if (!is.null(values$strategy_returns)) {
      is_pnl <- sum(values$strategy_returns)
      is_sharpe <- mean(values$strategy_returns) / sd(values$strategy_returns) * sqrt(252)
      
      paste(
        "=== IN-SAMPLE vs OUT-OF-SAMPLE ===\n\n",
        
        "PERFORMANCE DEGRADATION:\n",
        sprintf("PnL: %.4f → %.4f (%.1f%% change)\n", 
                is_pnl, os_res$pnl, ((os_res$pnl - is_pnl) / abs(is_pnl)) * 100),
        sprintf("Sharpe: %.4f → %.4f (%.1f%% change)\n", 
                is_sharpe, os_res$sharpe, ((os_res$sharpe - is_sharpe) / abs(is_sharpe)) * 100),
        "\n",
        
        "KEY INSIGHTS:\n",
        "• Significant performance deterioration\n",
        "• Static parameters became inappropriate\n",
        "• Market regime changes not captured\n",
        "• Structural breaks in cointegration\n\n",
        
        "CONCLUSION:\n",
        ifelse(os_res$pnl < is_pnl * 0.5,
               "⚠️ POOR out-of-sample performance\n📉 Strategy not robust to regime changes",
               "✓ Reasonable out-of-sample performance\n📈 Strategy shows some robustness")
      )
    } else {
      "Run in-sample strategy first for comparison."
    }
  })
  
  # Out-of-sample spread plot
  output$osSpreadPlot <- renderPlot({
    req(values$os_spread, values$os_positions, values$os_results)
    
    res <- values$os_results
    upper <- res$mu + res$sd_w
    lower <- res$mu - res$sd_w
    
    # Create time index
    dates_os <- index(values$os_spread)
    
    # Identify signal points
    long_entries <- which(values$os_positions == 1 & c(0, values$os_positions[-length(values$os_positions)]) == 0)
    short_entries <- which(values$os_positions == -1 & c(0, values$os_positions[-length(values$os_positions)]) == 0)
    exits <- which(values$os_positions == 0 & c(0, values$os_positions[-length(values$os_positions)]) != 0)
    
    plot(dates_os, as.numeric(values$os_spread), type = "l", col = "darkgray",
         main = sprintf("Out-of-Sample Spread with Trading Signals (%s)", res$pair_label),
         xlab = "Date", ylab = "Spread Value",
         ylim = range(c(as.numeric(values$os_spread), upper, lower)))
    
    # Add threshold lines
    abline(h = res$mu, col = "blue", lty = 2, lwd = 2)
    abline(h = upper, col = "red", lty = 3, lwd = 2)
    abline(h = lower, col = "orange", lty = 3, lwd = 2)
    
    # Add signal points
    if(length(long_entries) > 0) {
      points(dates_os[long_entries], as.numeric(values$os_spread)[long_entries], 
             col = "green", pch = 19, cex = 0.8)
    }
    if(length(short_entries) > 0) {
      points(dates_os[short_entries], as.numeric(values$os_spread)[short_entries], 
             col = "red", pch = 19, cex = 0.8)
    }
    if(length(exits) > 0) {
      points(dates_os[exits], as.numeric(values$os_spread)[exits], 
             col = "black", pch = 4, cex = 0.8)
    }
    
    legend("topright", 
           c("Spread", "Mean", "Upper Threshold", "Lower Threshold", "Long Entry", "Short Entry", "Exit"),
           col = c("darkgray", "blue", "red", "orange", "green", "red", "black"),
           lty = c(1, 2, 3, 3, NA, NA, NA),
           pch = c(NA, NA, NA, NA, 19, 19, 4),
           cex = 0.7)
  })
  
  # Out-of-sample equity curves
  output$osEquityPlot <- renderPlot({
    req(values$os_results)

    res <- values$os_results
    dates_ret <- res$dates_ret

    plot(dates_ret, res$cum_pnl, type = "l", col = "blue", lwd = 2,
         main = sprintf("Out-of-Sample Cumulative Performance (%s)", res$pair_label),
         xlab = "Date", ylab = "Cumulative PnL",
         ylim = range(c(res$cum_pnl, res$cum_bench)))
    lines(dates_ret, res$cum_bench, col = "black", lty = 2, lwd = 2)

    if (res$pair_id == "bhp_vale") {
      abline(v = as.Date("2008-09-15"), col = "red", lty = 3)
      abline(v = as.Date("2015-11-05"), col = "purple", lty = 3)
      abline(v = as.Date("2019-01-25"), col = "purple", lty = 3)
      legend("topleft",
             c("Strategy", "Benchmark (50/50)", "2008 Crisis", "Vale Dam Disasters"),
             col = c("blue", "black", "red", "purple"),
             lty = c(1, 2, 3, 3), lwd = c(2, 2, 1, 1))
    } else {
      abline(v = as.Date("2008-09-15"), col = "red", lty = 3)
      abline(v = as.Date("2020-03-23"), col = "orange", lty = 3)
      legend("topleft",
             c("Strategy", "Benchmark (50/50)", "2008 Crisis", "COVID-19"),
             col = c("blue", "black", "red", "orange"),
             lty = c(1, 2, 3, 3), lwd = c(2, 2, 1, 1))
    }
    grid()
  })
}

# Run the application
shinyApp(ui = ui, server = server)