#!/usr/bin/env bash

exec 9>"/dev/shm/$(basename $0).lock"
if ! flock -n 9  ; then
    echo "another instance of $0 is running";
    exit 1
fi

ldir="/tmp/data_streams/"
mkdir -p "$ldir"
LOG_FILE="$ldir/$(basename "$0")_$(date +%F_%R).log"
ERR_FILE="$ldir/$(basename "$0")_$(date +%F_%R).err"
exec  > >(tee -i "${LOG_FILE}")
exec 2> >(tee -i "${ERR_FILE}" >&2)

SCRIPT="$(basename "$0")"

info() { echo ; echo "$(date +'%F %T') ::${SCRIPT}:: $* ::" ; echo ; }

echo "###################################"
echo "####    $(date +"%F %T")    ####"
echo "###################################"

## ignore errors
set +e
pids=()


(
  info "##  W01_location_forecast.R  ##"
  Rscript -e "rmarkdown::render('~/CODE/data_streams/weather/W01_location_forecast.R',
                  output_format = 'html_document',
                  output_dir    = '~/Formal/REPORTS')"
  info "##  End W01_location_forecast.R  STATUS:$?  ##"
) & pids+=($!)

(
  sleep 0.2
  info "##  W02_LAP_Davis.R  ##"
  Rscript -e "rmarkdown::render('~/CODE/data_streams/weather/W02_LAP_Davis.R',
                  output_format = 'html_document',
                  output_dir    = '~/Formal/REPORTS')"
  info "##  End W02_LAP_Davis.R  STATUS:$?  ##"
) & pids+=($!)

(
  sleep 0.4
  info "##  C01_taplog_plot.R  ##"
  Rscript -e "rmarkdown::render('~/CODE/data_streams/car/C01_taplog_plot.R',
                  output_format = 'html_document',
                  output_dir    = '~/Formal/REPORTS')"
  info "##  End C01_taplog_plot.R  STATUS:$?  ##"
) & pids+=($!)

(
  sleep 0.6
  script="$HOME/CODE/data_streams/fi_analysis/M01_get_noa_mail.R"
  info "##  $(basename "$script")  ##"
  "$script"
  info "##  End $(basename $script) STATUS:$?  ##"

  script="$HOME/CODE/data_streams/fi_analysis/M01_get_auth_mail.R"
  info "##  $(basename "$script")  ##"
  "$script"
  info "##  End $(basename $script) STATUS:$?  ##"

  script="$HOME/CODE/data_streams/fi_analysis/M02_parse_data.R"
  info "##  $(basename "$script")  ##"
  "$script"
  info "##  End $(basename $script) STATUS:$?  ##"
) & pids+=($!)

(
  sleep 0.8
  script="$HOME/CODE/data_streams/fi_analysis/S01_peiraios_syn.R"
  info "##  $(basename "$script")  ##"
  "$script"
  info "##  End $(basename $script) STATUS:$?  ##"
) & pids+=($!)

(
  sleep 1.0
  script="$HOME/CODE/data_streams/fi_analysis/S02_trel_gol.R"
  info "##  $(basename "$script")  ##"
  "$script"
  info "##  End $(basename $script) STATUS:$?  ##"
) & pids+=($!)

(
  sleep 1.2
  script="$HOME/CODE/data_streams/fi_analysis/S03_pdma.R"
  info "##  $(basename "$script")  ##"
  "$script"
  info "##  End $(basename $script) STATUS:$?  ##"
) & pids+=($!)

(
  sleep 1.4
  script="$HOME/CODE/data_streams/fi_analysis/S04_tsig.R"
  info "##  $(basename "$script")  ##"
  "$script"
  info "##  End $(basename $script) STATUS:$?  ##"
) & pids+=($!)

(
  sleep 1.6
  info "##  S09_dtk.R  ##"
  Rscript -e "rmarkdown::render('~/CODE/data_streams/fi_analysis/S09_dtk.R',
                  output_format = 'html_document',
                  output_dir    = '~/Formal/REPORTS')"
  info "##  End  S09_dtk.R  STATUS:$?  ##"
) & pids+=($!)

(
  sleep 1.8
  script="$HOME/CODE/data_streams/fi_analysis/S05_get_winbank_zip_noa.py"
  info "##  $(basename "$script")  ##"
  "$script"
  info "##  End $(basename $script) STATUS:$?  ##"

  script="$HOME/CODE/data_streams/fi_analysis/S06_get_winbank_zip_auth.py"
  info "##  $(basename "$script")  ##"
  "$script"
  info "##  End $(basename $script) STATUS:$?  ##"

  script="$HOME/CODE/data_streams/fi_analysis/S07_parse_winbank_csv.R"
  info "##  $(basename "$script")  ##"
  "$script"
  info "##  End $(basename $script) STATUS:$?  ##"

  script="$HOME/CODE/data_streams/fi_analysis/S08_taplot_parse.R"
  info "##  $(basename "$script")  ##"
  "$script"
  info "##  End $(basename $script) STATUS:$?  ##"

  script="$HOME/CODE/data_streams/fi_analysis/S10_price_sources.R"
  info "##  $(basename "$script")  ##"
  "$script"
  info "##  End $(basename $script) STATUS:$?  ##"

) & pids+=($!)

(
  sleep 2.0
  info "##  M7_utilities.R  ##"
  Rscript -e "rmarkdown::render('~/CODE/data_streams/house/H01_utilities.R',
                  output_format = 'html_document',
                  output_dir    = '~/Formal/REPORTS')"
  info "##  End  M7_utilities.R  STATUS:$?  ##"
) & pids+=($!)

wait "${pids[@]}"; pids=()


##  MMEX export, pass 1  -------------------------------------------------------
## M10 writes mmexflatrans, mmexflaDbalance, mmexflStocks.
## F01, F04, F05, F07 and M07 read these, so M10 must finish before them.
## Run in the foreground (no &) so the next blocks start only after it ends.
info "##  M10_mmex_status.R (pass 1: MMEX exports)  ##"
Rscript -e "rmarkdown::render('~/CODE/data_streams/fi_analysis/M10_mmex_status.R',
                output_format = 'html_document',
                output_dir    = '~/Formal/REPORTS')"
info "##  End  M10_mmex_status.R (pass 1)  STATUS:$?  ##"



##  Parse data  ----------------------------------------------------------------
(
  script="$HOME/CODE/data_streams/fi_analysis/M04_alerts.R"
  info "##  $(basename "$script")  ##"
  "$script"
  info "##  End $(basename $script) STATUS:$?  ##"
) & #pids+=($!)

(
  sleep 0.1
  script="$HOME/CODE/data_streams/fi_analysis/M05_exports.R"
  info "##  $(basename "$script")  ##"
  "$script"
  info "##  End $(basename $script) STATUS:$?  ##"
) & pids+=($!)

(
  sleep 0.2
  script="$HOME/CODE/data_streams/fi_analysis/M06_conky_plot.R"
  info "##  $(basename "$script")  ##"
  "$script"
  info "##  End $(basename $script) STATUS:$?  ##"
) & pids+=($!)

wait "${pids[@]}"; pids=()




##  Data display scripts  ------------------------------------------------------
(
  sleep 0.2
  info "##  M3_plots.R  ##"
  Rscript -e "rmarkdown::render('~/CODE/data_streams/fi_analysis/M03_plots.R',
                  output_format = 'html_document',
                  output_dir    = '~/Formal/REPORTS')"
  info "##  End  M3_plots.R STATUS:$?  ##"
) & pids+=($!)

(
  sleep 0.2
  info "##  M07_expence.R  ##"
  Rscript -e "rmarkdown::render('~/CODE/data_streams/fi_analysis/M07_expence.R',
                  output_format = 'html_document',
                  output_dir    = '~/Formal/REPORTS')"
  info "##  End  M07_expence.R STATUS:$?  ##"
) & pids+=($!)


(
  sleep 0.2
  info "##  F01_placements.R  ##"
  Rscript -e "rmarkdown::render('~/CODE/data_streams/fi_analysis/F01_placements.R',
                  output_format = 'html_document',
                  output_dir    = '~/Formal/REPORTS')"
  info "##  End  F01_placements.R  STATUS:$?  ##"
) & pids+=($!)

## This not active any more
# (
#   sleep 0.2
#   info "##  F02_bonds.R  ##"
#   Rscript -e "rmarkdown::render('~/CODE/data_streams/fi_analysis/F02_bonds.R',
#                   output_format = 'html_document',
#                   output_dir    = '~/Formal/REPORTS')"
#   info "##  End  F02_bonds.R  STATUS:$?  ##"
# ) & pids+=($!)

(
  sleep 0.2
  info "##  F03_comod.R  ##"
  Rscript -e "rmarkdown::render('~/CODE/data_streams/fi_analysis/F03_comod.R',
                  output_format = 'html_document',
                  output_dir    = '~/Formal/REPORTS')"
  info "##  End  F03_comod.R  STATUS:$?  ##"
) & pids+=($!)


(
  sleep 0.2
  info "##  F04_zero.R  ##"
  Rscript -e "rmarkdown::render('~/CODE/data_streams/fi_analysis/F04_zero.R',
                  output_format = 'html_document',
                  output_dir    = '~/Formal/REPORTS')"
  info "##  End  F04_zero.R  STATUS:$?  ##"
) & pids+=($!)

(
  sleep 0.2
  info "##  F05_EFC30255.R  ##"
  Rscript -e "rmarkdown::render('~/CODE/data_streams/fi_analysis/F05_EFC30255.R',
                  output_format = 'html_document',
                  output_dir    = '~/Formal/REPORTS')"
  info "##  End  F05_EFC30255.R  STATUS:$?  ##"
) & pids+=($!)

(
  sleep 0.2
  info "##  F06_BNP_Flexi.R  ##"
  Rscript -e "rmarkdown::render('~/CODE/data_streams/fi_analysis/F06_BNP_Flexi.R',
                  output_format = 'html_document',
                  output_dir    = '~/Formal/REPORTS')"
  info "##  End  F06_BNP_Flexi.R  STATUS:$?  ##"
) & pids+=($!)

(
  sleep 0.2
  info "##  F07_trading.R  ##"
  Rscript -e "rmarkdown::render('~/CODE/data_streams/fi_analysis/F07_trading.R',
                  output_format = 'html_document',
                  output_dir    = '~/Formal/REPORTS')"
  info "##  End  F07_trading.R  STATUS:$?  ##"
) & pids+=($!)




(
  sleep 0.2
  info "##  C02_CarScannerParse.R  ##"
  Rscript -e "rmarkdown::render('~/CODE/data_streams/car/C02_CarScannerParse.R',
                  output_format = 'html_document',
                  output_dir    = '~/Formal/REPORTS')"
  info "##  End  C02_CarScannerParse.R  STATUS:$?  ##"
) & ## don't wait

(
  sleep 5
  info "##  GC_status_run.R  ##"
  "$HOME/CODE/data_streams/GC_status/GC_status_run.R"
  info "##  End  GC_status_run.R  STATUS:$?  ##"
) & ## don't wait


wait "${pids[@]}"; pids=()


##  MMEX status, pass 2  -------------------------------------------------------
## M10 also reads outputs of the display block:
##   ETF_status (F07), BNPFlexi_status (F06), cass_fl (F03).
## Re-run it so mmexmytot and ASSET_status (read by M11, M12, M13) are current.
info "##  M10_mmex_status.R (pass 2: asset totals)  ##"
Rscript -e "rmarkdown::render('~/CODE/data_streams/fi_analysis/M10_mmex_status.R',
                output_format = 'html_document',
                output_dir    = '~/Formal/REPORTS')"
info "##  End  M10_mmex_status.R (pass 2)  STATUS:$?  ##"


(
  info "##  M11_FIRE.R  ##"
  Rscript -e "rmarkdown::render('~/CODE/data_streams/fi_analysis/M11_FIRE.R',
                  output_format = 'html_document',
                  output_dir    = '~/Formal/REPORTS')"
  info "##  End  M11_FIRE.R STATUS:$?  ##"
) & pids+=($!)

##  Summary  -------------------------------------------------------------------
(
  info "##  F09_Dashboard.Rmd  ##"
  Rscript -e "rmarkdown::render('~/CODE/data_streams/fi_analysis/F09_Dashboard.Rmd',
                  output_dir    = '~/Formal/REPORTS')"
  info "##  End  F09_Dashboard.Rmd  STATUS:$?  ##"
) & pids+=($!)

##  Notification  --------------------------------------------------------------

(
  script="$HOME/CODE/data_streams/fi_analysis/N01_fi_notifications.R"
  info "##  $(basename $script)  ##"
  "$script"
  info "##  End $(basename $script) STATUS:$?  ##"
) & pids+=($!)

wait "${pids[@]}"; pids=()

## Snippet for ~/CODE/data_streams/build_reports.sh
## Place it after S09_dtk.R has finished (the models need fresh DTK) and
## before F09_Dashboard.Rmd. The steps must run in order, so one subshell.

# (
#   for ss in I01_prices I02_dtk I03_schedule I04_monthly I05_dip I06_compare; do
#     info "##  ${ss}.R  ##"
#     Rscript -e "rmarkdown::render('~/CODE/data_streams/fi_models/${ss}.R',
#                     output_format = 'html_document',
#                     output_dir    = '~/Formal/REPORTS')"
#     status=$?
#     info "##  End  ${ss}.R  STATUS:${status}  ##"
#     ## a fail-safe stopped this step: do not run the next ones on stale data
#     [ "$status" -ne 0 ] && break
#   done
# ) & pids+=($!)

(
  info "##  fi_models/I_run_all.R  ##"
  ## --force to run
  Rscript ~/CODE/data_streams/fi_models/I_run_all.R --outdir=~/Formal/REPORTS
  status=$?
  info "##  End  fi_models/I_run_all.R  STATUS:${status}  ##"
) & pids+=($!)

(
  info "##  fi_real_gains/R01_monthly_real.R  ##"
  Rscript -e "rmarkdown::render('~/CODE/data_streams/fi_real_gains/R01_monthly_real.R',
                  output_format = 'html_document',
                  output_dir    = '~/Formal/REPORTS')"
  info "##  End  fi_real_gains/R01_monthly_real.R  STATUS:$?  ##"
) & pids+=($!)



wait "${pids[@]}"; pids=()

##  End of script  -------------------------------------------------------------
info "##    END $0    ##"
dura="$( echo "scale=6; ($SECONDS)/60" | bc)"
printf "%s %-10s %-10s %-10s %f\n" "$(date +"%F %H:%M:%S")" "$HOSTNAME" "$USER" "$(basename $0)" "$dura"
exit 0
