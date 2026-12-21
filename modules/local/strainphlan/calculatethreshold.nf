process STRAINPHLAN_CALCULATETHRESHOLD {
    tag "$clade"
    label 'process_single'

    input:
    tuple   val(clade), path(info), path(aln), path(dist)
    path    metadata
    path    straintable

    output:
    path "strainphlan_output/nGD_plots/${clade}_distance.pdf"      , emit: plot, optional: true
    path "strainphlan_output/${clade}/thresholds_${clade}.csv"     , emit: thresholds
    path "strainphlan_output/${clade}/sharing_${clade}.csv"        , emit: sharing
    path "versions.yml", topic: versions

    script:
    template 'calculatethreshold.R'

    stub:
    """
    mkdir -p strainphlan_output/nGD_plots strainphlan_output/${clade}
    touch strainphlan_output/${clade}/thresholds_${clade}.csv
    touch strainphlan_output/${clade}/sharing_${clade}.csv

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        R: "\$(R --version | head -n1 | cut -d ' ' -f3)"
        tidyverse: "\$(Rscript -e "cat(as.character(packageVersion('tidyverse')))")"
        stringr: "\$(Rscript -e "cat(as.character(packageVersion('stringr')))")"
        ggplot2: "\$(Rscript -e "cat(as.character(packageVersion('ggplot2')))")"
        cutpointr: "\$(Rscript -e "cat(as.character(packageVersion('cutpointr')))")"
        Biostrings: "\$(Rscript -e "cat(as.character(packageVersion('Biostrings')))")"
    END_VERSIONS
    """
}
