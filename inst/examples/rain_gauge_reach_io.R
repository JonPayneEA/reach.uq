# Rain gauge uncertainty from reach.io data
#
# Downloads one month of 15-minute rainfall for three Environment Agency gauges
# through reach.io, then propagates measurement uncertainty with reach.uq.
# Needs network access to environment.data.gov.uk and reach.io installed.
#
# The 5 per cent calibration uncertainty is an ASSUMPTION for illustration.
# It is not a measured value for these gauges. Replace it with evidence.

library(reach.io)
library(reach.uq)

stations <- c(Paulton = "202bf87b-a369-4936-98d0-0830f34d93d3",
              `Barrow Gurney` = "b78a2bfb-9021-4311-ad12-6bdae70d5f7c",
              Keynsham = "377eecad-abaf-409d-862e-61a885267910")

x <- download_hydrology("rainfall", from_date = "2024-01-01", to_date = "2024-02-01",
                        method = "sync", output = "memory", period_name = "15min",
                        notations = unname(stations))
d <- as.data.frame(x$rainfall@readings)   # data.frame: avoids data.table column masking
d$g <- substr(d$measure_notation, 1, 8)
w <- reshape(d[, c("dateTime", "g", "value")], idvar = "dateTime",
             timevar = "g", direction = "wide")
names(w) <- sub("value\\.", "", names(w))
w <- w[order(w$dateTime), ]
ids <- substr(stations, 1, 8)
ok <- complete.cases(w[, ids])          # missing steps are excluded, and counted

cal <- 0.05                              # ASSUMED relative calibration uncertainty
resolution <- list(Paulton = 0.2, `Barrow Gurney` = 0.2, Keynsham = NULL)  # Keynsham: not a plain tip size

q <- Map(function(name, id) {
  uq_rainfall(w[[id]][ok], id = name, resolution = resolution[[name]],
              calibration_rel = cal, calibration_id = paste0("cal_", name))
}, names(stations), ids)

totals <- vapply(q, function(g) uq_standard(uq_weighted_sum(g, rep(1, length(g@estimate)))), 1)
totals
