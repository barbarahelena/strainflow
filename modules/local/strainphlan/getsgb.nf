process STRAINPHLAN_GETSGB {
    label 'process_high'
    label 'metaphlan'
    label 'strainphlan_publish'
    label 'process_long'

    input:
    path(markers)
    path(database)

    output:
    path("clades/*.tsv")                   , emit: clades
    tuple val("${task.process}"), val('strainphlan'), eval('strainphlan --version -o . 2>&1 | grep -o "version [^ ]*" | head -n1 | cut -d " " -f2'), topic: versions

    script:
    """
    INDEX=\$(find -L $database/ -name "*.pkl")
    [ -z "\$INDEX" ] && echo "Pickle file not found in $database" 1>&2 && exit 1

    mkdir clades
    strainphlan \\
        -s $markers \\
        -d \$INDEX \\
        --mutation_rates \\
        -n ${task.cpus} \\
        --sample_with_n_markers 20 \\
        --marker_in_n_samples_perc 50 \\
        --sample_with_n_markers_after_filt 10 \\
		--print_clades_only \\
        -o clades
    """

    stub:
    """
    mkdir clades
    printf "Clade\\nt__SGB1\\n" > clades/clades.tsv
    """
}
