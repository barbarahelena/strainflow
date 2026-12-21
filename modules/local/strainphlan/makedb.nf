process STRAINPHLAN_MAKEDB {
    label 'process_medium'
    label 'metaphlan'
    storeDir "db/${index}"

    input:
    val index

    output:
    path "metaphlan_db"         , emit: db

    script:
    def args = task.ext.args ?: ''

    """
    metaphlan \\
        --install \\
        --index ${index} \\
        --nproc $task.cpus \\
        --db_dir metaphlan_db \\
        $args
    """

    stub:
    """
    mkdir metaphlan_db
    touch metaphlan_db/${index}.pkl
    """
}
