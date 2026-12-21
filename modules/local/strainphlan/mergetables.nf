process STRAINPHLAN_MERGETABLES {
    label 'process_single'

    input:
    path strainsharing, stageAs: "sharing/*"
    path thresholds,    stageAs: "thresholds/*"

    output:
    path "strainsharing_merged.csv"  , emit: straintable
    path "thresholds_merged.csv"     , emit: thresholds
    path "ngd_merged.csv"            , emit: ngd
    path "versions.yml", topic: versions

    script:
    template 'mergetables.R'

    stub:
    """
    touch strainsharing_merged.csv
    touch thresholds_merged.csv
    touch ngd_merged.csv

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        R: "\$(R --version | head -n1 | cut -d ' ' -f3)"
        tidyverse: "\$(Rscript -e "cat(as.character(packageVersion('tidyverse')))")"
    END_VERSIONS
    """
}
