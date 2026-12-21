process STRAINPHLAN_EXTRACTMARKERS {
    tag "$clade"
    label 'process_medium'
    label 'metaphlan'
    label 'strainphlan_publish'
    label 'error_retry'

    input:
    val(clade)
    path(database)

    output:
    tuple val(clade), path("db_markers/*.fna")  , emit: dbmarkers
    tuple val("${task.process}"), val('strainphlan'), eval('strainphlan --version -o . 2>&1 | grep -o "version [^ ]*" | head -n1 | cut -d " " -f2'), topic: versions

    script:
    """
    mkdir db_markers
    INDEX=\$(find -L $database/ -name "*.pkl")
    [ -z "\$INDEX" ] && echo "Pickle file not found in $database" 1>&2 && exit 1

    extract_markers.py \\
        -c $clade \\
        -o db_markers \\
        -d \$INDEX
    """

    stub:
    """
    mkdir db_markers
    touch db_markers/${clade}.fna
    """
}
