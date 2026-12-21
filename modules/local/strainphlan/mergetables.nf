process STRAINPHLAN_MERGETABLES {
    label 'process_single'

    input:
    path strainsharing, stageAs: "sharing/*"
    path thresholds,    stageAs: "thresholds/*"

    output:
    path "strainsharing_merged.csv"  , emit: straintable
    path "thresholds_merged.csv"     , emit: thresholds
    path "ngd_merged.csv"            , emit: ngd
    path "versions.yml"              , emit: versions

    script:
    """
    #!/usr/bin/env Rscript
    suppressPackageStartupMessages(library(tidyverse))

    # Inputs are written by STRAINPHLAN_CALCULATETHRESHOLD with write.csv2 (";" separated, decimal comma).
    # Read every column as text and convert after merging, so sample IDs such as "001" stay as they are.
    read_csv2_chr <- function(f) {
        read_delim(f, delim = ";", col_types = cols(.default = col_character()),
                   na = c("", "NA"), progress = FALSE)
    }
    convert_types <- function(df, keep) {
        df %>% mutate(across(-all_of(keep), ~ parse_guess(.x, locale = locale(decimal_mark = ","))))
    }

    # Sharing tables, one per clade: sampleid_1, sampleid_2, dist_<clade>, sharing_<clade>
    sharing_long <- map_dfr(list.files("sharing", full.names = TRUE), function(f) {
        tab <- read_csv2_chr(f)
        tab %>%
            select(sampleid_1 = 1, sampleid_2 = 2, distance = 3, sharing = 4) %>%
            mutate(clade = str_remove(colnames(tab)[3], "^dist_"))
    })

    # Each tree lists a pair in its own order: sort the two IDs so a pair is one row in the merged tables
    sharing_long <- sharing_long %>%
        mutate(id_a = pmin(sampleid_1, sampleid_2), id_b = pmax(sampleid_1, sampleid_2)) %>%
        mutate(sampleid_1 = id_a, sampleid_2 = id_b) %>%
        select(-id_a, -id_b) %>%
        distinct(sampleid_1, sampleid_2, clade, .keep_all = TRUE)

    # Wide tables: one row per sample pair, one column per clade (NA when a pair is not in that clade's tree)
    merge_wide <- function(value_col, prefix) {
        sharing_long %>%
            select(sampleid_1, sampleid_2, clade, all_of(value_col)) %>%
            pivot_wider(names_from = clade, values_from = all_of(value_col), names_prefix = prefix) %>%
            arrange(sampleid_1, sampleid_2) %>%
            convert_types(keep = c("sampleid_1", "sampleid_2"))
    }
    write.csv2(merge_wide("sharing", "sharing_"), "strainsharing_merged.csv", row.names = FALSE)
    write.csv2(merge_wide("distance", "dist_"), "ngd_merged.csv", row.names = FALSE)

    # Threshold tables, one row per clade
    thresholds <- map_dfr(list.files("thresholds", full.names = TRUE), read_csv2_chr) %>%
        convert_types(keep = "SGB")
    write.csv2(thresholds, "thresholds_merged.csv", row.names = FALSE)

    writeLines(c(
        "\\"${task.process}\\":",
        paste0("    R: ", paste(R.Version()[c("major", "minor")], collapse = ".")),
        paste0("    tidyverse: ", packageVersion("tidyverse"))
    ), "versions.yml")
    """

    stub:
    """
    touch strainsharing_merged.csv
    touch thresholds_merged.csv
    touch ngd_merged.csv

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        R: stub
    END_VERSIONS
    """
}
