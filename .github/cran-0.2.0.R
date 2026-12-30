# Run in the verified artifact directory. Only the first scheduled run on
# 2027-01-08 may send this source archive. All other invocations are read-only.
mode <- Sys.getenv("MODE")
archive <- "protectBayes_0.2.0.tar.gz"
stopifnot(mode %in% c("preview", "submit"), file.exists(archive))
is_window <- function() {
  Sys.getenv("GITHUB_EVENT_NAME") == "schedule" &&
    Sys.getenv("GITHUB_REPOSITORY") == "selimyaman/protectBayes" &&
    Sys.getenv("GITHUB_REF") == "refs/heads/main" &&
    Sys.getenv("GITHUB_RUN_ATTEMPT") == "1" &&
    format(Sys.time(), "%F", tz = "UTC") == "2027-01-08"
}
if (mode == "submit" && !is_window()) stop("Outside the submission window")
utils::untar(archive, files = "protectBayes/DESCRIPTION")
d <- read.dcf("protectBayes/DESCRIPTION")
stopifnot(d[1, "Package"] == "protectBayes", d[1, "Version"] == "0.2.0",
          d[1, "Maintainer"] == "Selim Yaman <selimyaman26@gmail.com>",
          all(c("file", "comment", "sync") %in% names(formals(xfun::submit_cran))))

check <- rcmdcheck::rcmdcheck(archive, args = "--as-cran", error_on = "warning")
# The package was first published on 26 December 2026.
if (length(check$notes) && !all(grepl("Days since last update:", check$notes))) {
  stop("Review R CMD check notes before submitting")
}

cran <- "https://cran.r-project.org"
db <- available.packages(repos = cran, type = "source", filters = list())
stopifnot("protectBayes" %in% rownames(db), db["protectBayes", "Version"] == "0.1.0")
deps <- tools::package_dependencies("protectBayes", db = db, reverse = TRUE,
                                    which = "most", recursive = "strong")[[1]]
if (length(deps)) stop("Check downstream packages first: ", paste(deps, collapse = ", "))
message("CRAN has 0.1.0 and no reverse dependencies.")

read_page <- function(url) {
  response <- curl::curl_fetch_memory(url)
  if (response$status_code != 200) stop("Cannot check ", url)
  xml2::read_html(response$content)
}
results <- read_page(paste0(cran, "/web/checks/check_results_protectBayes.html"))
rows <- xml2::xml_text(xml2::xml_find_all(results, "//tr[td]"))
stopifnot(length(rows) > 0, all(grepl("0.1.0", rows, fixed = TRUE)),
          all(grepl("OK", rows, fixed = TRUE)))
message("Existing CRAN check results OK on ", length(rows), " platforms.")

links <- function(url) {
  page <- read_page(url)
  xml2::xml_attr(xml2::xml_find_all(page, "//a[@href]"), "href")
}
incoming <- paste0(cran, "/incoming/")
folders <- grep("^[A-Za-z]+/$", links(incoming), value = TRUE)
stopifnot(all(c("pending/", "pretest/") %in% folders))
for (folder in setdiff(folders, "archive/")) {
  files <- links(paste0(incoming, folder))
  if (!length(files)) stop("Could not verify incoming/", folder)
  if (any(startsWith(files, "protectBayes_"))) stop("Package in incoming/", folder)
}
message("No pending protectBayes upload found.")
comment <- paste(
  "Update from 0.1.0. This release adds Bernoulli-logistic and Poisson-log models,",
  "offsets, observation weights, optional complete-case fitting, cross-validation",
  "for discrete outcomes, and prediction and convergence plots.",
  "Gaussian regression remains the default.",
  "R-devel checked this archive with --as-cran without errors or warnings.",
  "No CRAN reverse dependencies were found."
)
if (length(check$notes)) comment <- paste(comment,
  "The short update interval is due to the new model families in this first feature update.")

if (mode == "preview") {
  message("Preview complete. No package was uploaded.")
} else {
  form <- read_page("https://xmpalantir.wu.ac.at/cransubmit/")
  if (!length(xml2::xml_find_all(form, "//input[@type='file']"))) {
    stop("CRAN upload form is unavailable")
  }
  stopifnot(is_window())
  messages <- capture.output(
    xfun::submit_cran(file = archive, comment = comment, sync = FALSE), type = "message"
  )
  if (!any(grepl("Please confirm the submission in email", messages, fixed = TRUE))) {
    stop("Submission status uncertain. Check maintainer email and incoming before any retry.")
  }
  message("CRAN received the upload. The maintainer must confirm by email.")
}
